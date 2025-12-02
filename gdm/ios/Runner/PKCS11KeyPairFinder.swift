import Foundation

/// PKCS#11-based key pair finder - finds certificates and their corresponding private keys
@available(iOS 16.0, *)
class PKCS11KeyPairFinder {
    private let wrapper: PKCS11Wrapper
    
    init(wrapper: PKCS11Wrapper) {
        self.wrapper = wrapper
    }
    
    /// Find all certificate-key pairs on the token
    func findKeyPairs(pin: String) -> (keyPairs: [[String: Any]], debugLog: String) {
        var log = ""
        var keyPairs: [[String: Any]] = []
        
        log += "🔍 Starting PKCS#11 key pair enumeration...\n"
        
        // Finalize first to ensure clean state
        log += "🔄 Finalizing any previous PKCS#11 session...\n"
        _ = C_Finalize(nil)
        
        // Initialize PKCS#11 library fresh
        log += "🔄 Initializing PKCS#11 library...\n"
        var rv = C_Initialize(nil)
        if rv != CKR_OK {
            log += "❌ Failed to initialize PKCS#11: \(String(format: "0x%08X", rv))\n"
            return ([], log)
        }
        log += "✅ PKCS#11 initialized successfully\n"
        
        // Try C_GetSlotList one more time with a pre-allocated buffer
        log += "🔍 Trying C_GetSlotList with pre-allocated buffer...\n"
        var slotList = [CK_SLOT_ID](repeating: 0, count: 10)
        var slotCount: CK_ULONG = 10
        rv = C_GetSlotList(CK_TRUE, &slotList, &slotCount)
        
        log += "  C_GetSlotList returned: \(String(format: "0x%08X", rv)), count=\(slotCount)\n"
        
        if rv == CKR_OK && slotCount > 0 {
            log += "✅ Got \(slotCount) slot(s) from C_GetSlotList\n"
            for i in 0..<Int(slotCount) {
                log += "  Slot[\(i)] = \(slotList[i])\n"
            }
        } else {
            // WORKAROUND: Try slot IDs directly
            log += "⚠️ C_GetSlotList failed, trying slot IDs 1-10 directly...\n"
            slotList = []
            
            // Try slot IDs from 1 to 10 (skip 0 since it was invalid)
            for testSlotID in 1..<11 {
                let slotID = CK_SLOT_ID(testSlotID)
                var tokenInfo = CK_TOKEN_INFO()
                let tokenRv = C_GetTokenInfo(slotID, &tokenInfo)
                
                if tokenRv == CKR_OK {
                    let tokenLabel = withUnsafeBytes(of: tokenInfo.label) { ptr in
                        String(bytes: ptr, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "Unknown"
                    }
                    log += "✅ Found valid slot \(slotID) with token: \(tokenLabel)\n"
                    slotList.append(slotID)
                } else if tokenRv == CKR_TOKEN_NOT_PRESENT {
                    log += "  Slot \(slotID): No token\n"
                } else if tokenRv == CKR_SLOT_ID_INVALID {
                    log += "  Slot \(slotID): Invalid\n"
                } else {
                    log += "  Slot \(slotID): Error \(String(format: "0x%08X", tokenRv))\n"
                }
            }
            
            slotCount = CK_ULONG(slotList.count)
        }
        
        guard slotCount > 0 && !slotList.isEmpty else {
            log += "❌ No valid slots found with tokens\n"
            C_Finalize(nil)
            return ([], log)
        }
        
        log += "📋 Using \(slotCount) slot(s)\n"
        let actualSlotCount = Int(slotCount)
        
        // Try each slot until we find one that works
        var session: CK_SESSION_HANDLE = 0
        var successfulSlotID: CK_SLOT_ID = 0
        var sessionOpened = false
        
        for i in 0..<actualSlotCount {
            let slotID = slotList[i]
            log += "🎯 Trying slot ID: \(slotID)\n"
            
            // Try to open session
            rv = C_OpenSession(slotID, CKF_SERIAL_SESSION | CKF_RW_SESSION, nil, nil, &session)
            
            if rv == CKR_OK {
                log += "✅ Session opened successfully: \(session)\n"
                successfulSlotID = slotID
                sessionOpened = true
                break
            } else {
                log += "⚠️ Failed to open session on slot \(slotID): \(String(format: "0x%08X", rv))\n"
                if rv == CKR_SLOT_ID_INVALID {
                    log += "  (CKR_SLOT_ID_INVALID - slot ID is invalid)\n"
                } else if rv == CKR_TOKEN_NOT_PRESENT {
                    log += "  (CKR_TOKEN_NOT_PRESENT - no token in slot)\n"
                } else if rv == CKR_TOKEN_NOT_RECOGNIZED {
                    log += "  (CKR_TOKEN_NOT_RECOGNIZED - token not recognized)\n"
                }
            }
        }
        
        guard sessionOpened else {
            log += "❌ Failed to open session on any slot\n"
            return ([], log)
        }
        
        // Login with PIN
        let pinData = pin.data(using: .utf8)!
        rv = pinData.withUnsafeBytes { (pinPtr: UnsafeRawBufferPointer) -> CK_RV in
            if let baseAddress = pinPtr.baseAddress {
                let ptr = baseAddress.assumingMemoryBound(to: CK_BYTE.self)
                return C_Login(session, CKU_USER, UnsafeMutablePointer(mutating: ptr), CK_ULONG(pinData.count))
            }
            return CKR_GENERAL_ERROR
        }
        
        guard rv == CKR_OK else {
            log += "❌ Failed to login: \(String(format: "0x%08X", rv))\n"
            C_CloseSession(session)
            return ([], log)
        }
        
        log += "✅ Logged in successfully\n"
        
        // Find all certificates
        let certificates = findCertificates(session: session, log: &log)
        log += "📜 Found \(certificates.count) certificate(s)\n"
        
        // For each certificate, find its corresponding private key
        for cert in certificates {
            if let certId = cert["id"] as? Data {
                log += "🔑 Looking for private key with ID: \(certId.map { String(format: "%02X", $0) }.joined())\n"
                
                if let privateKey = findPrivateKey(session: session, certId: certId, log: &log) {
                    var keyPair = cert
                    keyPair["privateKeyHandle"] = privateKey["handle"]
                    keyPair["privateKeyId"] = privateKey["id"]
                    keyPair["keyType"] = privateKey["keyType"]
                    keyPair["keySize"] = privateKey["keySize"]
                    keyPair["canSign"] = privateKey["canSign"]
                    keyPairs.append(keyPair)
                    log += "✅ Found matching private key (handle: \(privateKey["handle"] ?? "unknown"))\n"
                } else {
                    log += "⚠️ No matching private key found for certificate\n"
                    // Still add the certificate without private key info
                    keyPairs.append(cert)
                }
            }
        }
        
        // Logout and close session
        C_Logout(session)
        C_CloseSession(session)
        
        // Finalize PKCS#11 to clean up
        log += "🔄 Finalizing PKCS#11...\n"
        C_Finalize(nil)
        
        log += "✅ Found \(keyPairs.count) certificate-key pair(s)\n"
        
        return (keyPairs, log)
    }
    
    /// Find all certificates
    private func findCertificates(session: CK_SESSION_HANDLE, log: inout String) -> [[String: Any]] {
        var certificates: [[String: Any]] = []
        
        log += "🔍 Searching for certificate objects...\n"
        log += "  Session handle: \(session)\n"
        
        // Strategy 1: Try with CKO_CERTIFICATE class
        var certClass: CK_OBJECT_CLASS = CKO_CERTIFICATE
        var template = [
            CK_ATTRIBUTE(type: CKA_CLASS, pValue: &certClass, ulValueLen: CK_ULONG(MemoryLayout<CK_OBJECT_CLASS>.size))
        ]
        
        log += "  Template: CKA_CLASS = CKO_CERTIFICATE (\(certClass))\n"
        
        var rv = C_FindObjectsInit(session, &template, CK_ULONG(template.count))
        if rv != CKR_OK {
            log += "❌ C_FindObjectsInit failed: \(String(format: "0x%08X", rv))\n"
            
            // Strategy 2: Try without any template (find all objects)
            log += "🔄 Trying to find all objects (no template)...\n"
            rv = C_FindObjectsInit(session, nil, 0)
            if rv != CKR_OK {
                log += "❌ C_FindObjectsInit (no template) also failed: \(String(format: "0x%08X", rv))\n"
                return certificates
            }
        }
        
        var objectHandles = [CK_OBJECT_HANDLE](repeating: 0, count: 100)
        var objectCount: CK_ULONG = 0
        
        rv = C_FindObjects(session, &objectHandles, CK_ULONG(objectHandles.count), &objectCount)
        guard rv == CKR_OK else {
            log += "❌ C_FindObjects failed: \(String(format: "0x%08X", rv))\n"
            C_FindObjectsFinal(session)
            return certificates
        }
        
        log += "✅ Found \(objectCount) object(s)\n"
        
        // If we found objects, check each one
        if objectCount > 0 {
            for i in 0..<Int(objectCount) {
                let handle = objectHandles[i]
                log += "  📦 Checking object handle: \(handle)\n"
                
                // Check if it's a certificate
                var objClass: CK_OBJECT_CLASS = 0
                var classTemplate = [
                    CK_ATTRIBUTE(type: CKA_CLASS, pValue: &objClass, ulValueLen: CK_ULONG(MemoryLayout<CK_OBJECT_CLASS>.size))
                ]
                
                let classRv = C_GetAttributeValue(session, handle, &classTemplate, 1)
                if classRv == CKR_OK {
                    log += "    Class: \(objClass) (CKO_CERTIFICATE=\(CKO_CERTIFICATE))\n"
                    
                    if objClass == CKO_CERTIFICATE {
                        if let certInfo = getCertificateInfo(session: session, handle: handle, log: &log) {
                            certificates.append(certInfo)
                        }
                    } else {
                        log += "    ⚠️ Not a certificate (class=\(objClass))\n"
                    }
                } else {
                    log += "    ⚠️ Failed to get object class: \(String(format: "0x%08X", classRv))\n"
                }
            }
        } else {
            log += "⚠️ No objects found on token!\n"
            log += "  This could mean:\n"
            log += "  1. Token is empty\n"
            log += "  2. PIN is incorrect\n"
            log += "  3. PKCS#11 library issue\n"
        }
        
        C_FindObjectsFinal(session)
        return certificates
    }
    
    /// Get certificate information including CKA_ID
    private func getCertificateInfo(session: CK_SESSION_HANDLE, handle: CK_OBJECT_HANDLE, log: inout String) -> [String: Any]? {
        // Get sizes first
        var template = [
            CK_ATTRIBUTE(type: CKA_ID, pValue: nil, ulValueLen: 0),
            CK_ATTRIBUTE(type: CKA_LABEL, pValue: nil, ulValueLen: 0),
            CK_ATTRIBUTE(type: CKA_VALUE, pValue: nil, ulValueLen: 0)
        ]
        
        var rv = C_GetAttributeValue(session, handle, &template, CK_ULONG(template.count))
        guard rv == CKR_OK || rv == CKR_BUFFER_TOO_SMALL else {
            log += "⚠️ Failed to get certificate attribute sizes: \(String(format: "0x%08X", rv))\n"
            return nil
        }
        
        // Allocate buffers
        let idSize = Int(template[0].ulValueLen)
        let labelSize = Int(template[1].ulValueLen)
        let valueSize = Int(template[2].ulValueLen)
        
        var idBuffer = [CK_BYTE](repeating: 0, count: max(idSize, 1))
        var labelBuffer = [CK_BYTE](repeating: 0, count: max(labelSize, 1))
        var valueBuffer = [CK_BYTE](repeating: 0, count: max(valueSize, 1))
        
        template[0].pValue = UnsafeMutableRawPointer(&idBuffer)
        template[0].ulValueLen = CK_ULONG(idSize)
        template[1].pValue = UnsafeMutableRawPointer(&labelBuffer)
        template[1].ulValueLen = CK_ULONG(labelSize)
        template[2].pValue = UnsafeMutableRawPointer(&valueBuffer)
        template[2].ulValueLen = CK_ULONG(valueSize)
        
        rv = C_GetAttributeValue(session, handle, &template, CK_ULONG(template.count))
        guard rv == CKR_OK else {
            log += "⚠️ Failed to get certificate attributes: \(String(format: "0x%08X", rv))\n"
            return nil
        }
        
        let id = Data(idBuffer.prefix(idSize))
        let label = String(bytes: labelBuffer.prefix(labelSize), encoding: .utf8) ?? "Unknown"
        let certValue = Data(valueBuffer.prefix(valueSize)).base64EncodedString()
        
        log += "  📇 Certificate: \(label)\n"
        log += "  🆔 ID: \(id.map { String(format: "%02X", $0) }.joined())\n"
        log += "  📄 Size: \(valueSize) bytes\n"
        
        return [
            "id": id,
            "label": label,
            "certValue": certValue,
            "size": valueSize,
            "handle": handle
        ]
    }
    
    /// Find private key with matching CKA_ID
    private func findPrivateKey(session: CK_SESSION_HANDLE, certId: Data, log: inout String) -> [String: Any]? {
        // Template to find private key with matching ID
        var keyClass: CK_OBJECT_CLASS = CKO_PRIVATE_KEY
        var idBytes = [CK_BYTE](certId)
        
        var template = [
            CK_ATTRIBUTE(type: CKA_CLASS, pValue: &keyClass, ulValueLen: CK_ULONG(MemoryLayout<CK_OBJECT_CLASS>.size)),
            CK_ATTRIBUTE(type: CKA_ID, pValue: &idBytes, ulValueLen: CK_ULONG(idBytes.count))
        ]
        
        var rv = C_FindObjectsInit(session, &template, CK_ULONG(template.count))
        guard rv == CKR_OK else {
            log += "❌ C_FindObjectsInit (private key) failed: \(String(format: "0x%08X", rv))\n"
            return nil
        }
        
        var objectHandle: CK_OBJECT_HANDLE = 0
        var objectCount: CK_ULONG = 0
        
        rv = C_FindObjects(session, &objectHandle, 1, &objectCount)
        C_FindObjectsFinal(session)
        
        guard rv == CKR_OK && objectCount > 0 else {
            log += "⚠️ No private key found with matching ID\n"
            return nil
        }
        
        log += "✅ Found private key handle: \(objectHandle)\n"
        
        // Get private key attributes
        return getPrivateKeyInfo(session: session, handle: objectHandle, log: &log)
    }
    
    /// Get private key information
    private func getPrivateKeyInfo(session: CK_SESSION_HANDLE, handle: CK_OBJECT_HANDLE, log: inout String) -> [String: Any]? {
        // Get key attributes
        var template = [
            CK_ATTRIBUTE(type: CKA_KEY_TYPE, pValue: nil, ulValueLen: 0),
            CK_ATTRIBUTE(type: CKA_LABEL, pValue: nil, ulValueLen: 0),
            CK_ATTRIBUTE(type: CKA_ID, pValue: nil, ulValueLen: 0)
        ]
        
        var rv = C_GetAttributeValue(session, handle, &template, CK_ULONG(template.count))
        guard rv == CKR_OK || rv == CKR_BUFFER_TOO_SMALL else {
            log += "⚠️ Failed to get private key attribute sizes\n"
            return nil
        }
        
        // Allocate buffers
        var keyType: CK_ULONG = 0
        let labelSize = Int(template[1].ulValueLen)
        let idSize = Int(template[2].ulValueLen)
        
        var labelBuffer = [CK_BYTE](repeating: 0, count: max(labelSize, 1))
        var idBuffer = [CK_BYTE](repeating: 0, count: max(idSize, 1))
        
        template[0].pValue = UnsafeMutableRawPointer(&keyType)
        template[0].ulValueLen = CK_ULONG(MemoryLayout<CK_ULONG>.size)
        template[1].pValue = UnsafeMutableRawPointer(&labelBuffer)
        template[1].ulValueLen = CK_ULONG(labelSize)
        template[2].pValue = UnsafeMutableRawPointer(&idBuffer)
        template[2].ulValueLen = CK_ULONG(idSize)
        
        rv = C_GetAttributeValue(session, handle, &template, CK_ULONG(template.count))
        guard rv == CKR_OK else {
            log += "⚠️ Failed to get private key attributes\n"
            return nil
        }
        
        let label = String(bytes: labelBuffer.prefix(labelSize), encoding: .utf8) ?? "Unknown"
        let id = Data(idBuffer.prefix(idSize))
        
        let keyTypeName: String
        let keySize: Int
        
        switch keyType {
        case CKK_RSA:
            keyTypeName = "RSA"
            keySize = getKeySize(session: session, handle: handle, isRSA: true)
        case CKK_EC:
            keyTypeName = "ECC"
            keySize = getKeySize(session: session, handle: handle, isRSA: false)
        default:
            keyTypeName = "Unknown"
            keySize = 0
        }
        
        log += "  🔑 Key Type: \(keyTypeName)\n"
        log += "  📏 Key Size: \(keySize) bits\n"
        log += "  🏷️ Label: \(label)\n"
        
        return [
            "handle": handle,
            "id": id,
            "label": label,
            "keyType": keyTypeName,
            "keySize": keySize,
            "canSign": true
        ]
    }
    
    /// Get key size (modulus length for RSA, curve size for ECC)
    private func getKeySize(session: CK_SESSION_HANDLE, handle: CK_OBJECT_HANDLE, isRSA: Bool) -> Int {
        if isRSA {
            // For RSA, get CKA_MODULUS_BITS
            var modulusBits: CK_ULONG = 0
            var template = [
                CK_ATTRIBUTE(type: CKA_MODULUS_BITS, pValue: &modulusBits, ulValueLen: CK_ULONG(MemoryLayout<CK_ULONG>.size))
            ]
            
            let rv = C_GetAttributeValue(session, handle, &template, 1)
            if rv == CKR_OK {
                return Int(modulusBits)
            }
        } else {
            // For ECC, try to get EC_PARAMS to determine curve
            var template = [
                CK_ATTRIBUTE(type: CKA_EC_PARAMS, pValue: nil, ulValueLen: 0)
            ]
            
            var rv = C_GetAttributeValue(session, handle, &template, 1)
            if rv == CKR_OK || rv == CKR_BUFFER_TOO_SMALL {
                let paramsSize = Int(template[0].ulValueLen)
                var paramsBuffer = [CK_BYTE](repeating: 0, count: paramsSize)
                template[0].pValue = UnsafeMutableRawPointer(&paramsBuffer)
                template[0].ulValueLen = CK_ULONG(paramsSize)
                
                rv = C_GetAttributeValue(session, handle, &template, 1)
                if rv == CKR_OK {
                    // Parse EC params to determine curve size
                    // Common curves: P-256 (32 bytes), P-384 (48 bytes), P-521 (66 bytes)
                    // This is a simplified check
                    if paramsSize <= 10 {
                        return 256 // P-256
                    } else if paramsSize <= 15 {
                        return 384 // P-384
                    } else {
                        return 521 // P-521
                    }
                }
            }
        }
        
        return 0
    }
}
