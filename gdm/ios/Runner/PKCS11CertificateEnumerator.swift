import Foundation

/// PKCS#11-based certificate enumerator using standard C_FindObjects functions
@available(iOS 16.0, *)
class PKCS11CertificateEnumerator {
    private let wrapper: PKCS11Wrapper
    
    init(wrapper: PKCS11Wrapper) {
        self.wrapper = wrapper
    }
    
    /// Find all certificates on the token using PKCS#11 C_FindObjects
    func findAllCertificates(pin: String) -> (certificates: [[String: Any]], debugLog: String) {
        var log = ""
        var certificates: [[String: Any]] = []
        
        log += "🔍 Starting PKCS#11 certificate enumeration...\n"
        
        // Get slot list
        var slotCount: CK_ULONG = 0
        var rv = C_GetSlotList(CK_TRUE, nil, &slotCount)
        
        guard rv == CKR_OK else {
            log += "❌ Failed to get slot count: \(String(format: "0x%08X", rv))\n"
            return ([], log)
        }
        
        log += "✅ Found \(slotCount) slot(s)\n"
        
        guard slotCount > 0 else {
            log += "❌ No slots with tokens present\n"
            return ([], log)
        }
        
        var slotList = [CK_SLOT_ID](repeating: 0, count: Int(slotCount))
        rv = C_GetSlotList(CK_TRUE, &slotList, &slotCount)
        
        guard rv == CKR_OK else {
            log += "❌ Failed to get slot list: \(String(format: "0x%08X", rv))\n"
            return ([], log)
        }
        
        // Use first slot
        let slotID = slotList[0]
        log += "🎯 Using slot ID: \(slotID)\n"
        
        // Open session
        var session: CK_SESSION_HANDLE = 0
        rv = C_OpenSession(slotID, CKF_SERIAL_SESSION | CKF_RW_SESSION, nil, nil, &session)
        
        guard rv == CKR_OK else {
            log += "❌ Failed to open session: \(String(format: "0x%08X", rv))\n"
            return ([], log)
        }
        
        log += "✅ Session opened: \(session)\n"
        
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
        
        // Find all certificate objects
        certificates = findCertificateObjects(session: session, log: &log)
        
        // Logout and close session
        C_Logout(session)
        C_CloseSession(session)
        
        log += "✅ Found \(certificates.count) certificate(s) using PKCS#11\n"
        
        return (certificates, log)
    }
    
    /// Find certificate objects using C_FindObjects
    private func findCertificateObjects(session: CK_SESSION_HANDLE, log: inout String) -> [[String: Any]] {
        var certificates: [[String: Any]] = []
        
        // Template to find all certificate objects
        var certClass: CK_OBJECT_CLASS = CKO_CERTIFICATE
        var template = [
            CK_ATTRIBUTE(type: CKA_CLASS, pValue: &certClass, ulValueLen: CK_ULONG(MemoryLayout<CK_OBJECT_CLASS>.size))
        ]
        
        log += "🔍 Searching for certificate objects...\n"
        
        // Initialize find operation
        var rv = C_FindObjectsInit(session, &template, CK_ULONG(template.count))
        
        guard rv == CKR_OK else {
            log += "❌ C_FindObjectsInit failed: \(String(format: "0x%08X", rv))\n"
            return certificates
        }
        
        log += "✅ Find operation initialized\n"
        
        // Find all matching objects
        var objectHandles = [CK_OBJECT_HANDLE](repeating: 0, count: 100)
        var objectCount: CK_ULONG = 0
        
        rv = C_FindObjects(session, &objectHandles, CK_ULONG(objectHandles.count), &objectCount)
        
        guard rv == CKR_OK else {
            log += "❌ C_FindObjects failed: \(String(format: "0x%08X", rv))\n"
            C_FindObjectsFinal(session)
            return certificates
        }
        
        log += "✅ Found \(objectCount) certificate object(s)\n"
        
        // Get attributes for each certificate
        for i in 0..<Int(objectCount) {
            let handle = objectHandles[i]
            log += "📜 Processing certificate object handle: \(handle)\n"
            
            if let certData = getCertificateValue(session: session, handle: handle, log: &log) {
                let certInfo: [String: Any] = [
                    "certValue": certData.base64EncodedString(),
                    "id": String(format: "%04X", handle),
                    "label": getCertificateLabel(session: session, handle: handle) ?? "Certificate \(i+1)",
                    "size": certData.count
                ]
                certificates.append(certInfo)
                log += "✅ Certificate \(i+1): \(certData.count) bytes\n"
            } else {
                log += "⚠️ Failed to read certificate \(i+1)\n"
            }
        }
        
        // Finalize find operation
        C_FindObjectsFinal(session)
        
        return certificates
    }
    
    /// Get certificate value using C_GetAttributeValue
    private func getCertificateValue(session: CK_SESSION_HANDLE, handle: CK_OBJECT_HANDLE, log: inout String) -> Data? {
        // First call to get the size
        var template = [
            CK_ATTRIBUTE(type: CKA_VALUE, pValue: nil, ulValueLen: 0)
        ]
        
        var rv = C_GetAttributeValue(session, handle, &template, CK_ULONG(template.count))
        
        guard rv == CKR_OK || rv == CKR_BUFFER_TOO_SMALL else {
            log += "❌ Failed to get certificate size: \(String(format: "0x%08X", rv))\n"
            return nil
        }
        
        let certSize = Int(template[0].ulValueLen)
        log += "📏 Certificate size: \(certSize) bytes\n"
        
        guard certSize > 0 else {
            log += "⚠️ Certificate has zero size\n"
            return nil
        }
        
        // Allocate buffer and get the actual value
        var certBuffer = [CK_BYTE](repeating: 0, count: certSize)
        template[0].pValue = UnsafeMutableRawPointer(&certBuffer)
        template[0].ulValueLen = CK_ULONG(certSize)
        
        rv = C_GetAttributeValue(session, handle, &template, CK_ULONG(template.count))
        
        guard rv == CKR_OK else {
            log += "❌ Failed to get certificate value: \(String(format: "0x%08X", rv))\n"
            return nil
        }
        
        return Data(certBuffer)
    }
    
    /// Get certificate label using C_GetAttributeValue
    private func getCertificateLabel(session: CK_SESSION_HANDLE, handle: CK_OBJECT_HANDLE) -> String? {
        // First call to get the size
        var template = [
            CK_ATTRIBUTE(type: CKA_LABEL, pValue: nil, ulValueLen: 0)
        ]
        
        var rv = C_GetAttributeValue(session, handle, &template, CK_ULONG(template.count))
        
        guard (rv == CKR_OK || rv == CKR_BUFFER_TOO_SMALL) && template[0].ulValueLen > 0 else {
            return nil
        }
        
        let labelSize = Int(template[0].ulValueLen)
        var labelBuffer = [CK_BYTE](repeating: 0, count: labelSize)
        template[0].pValue = UnsafeMutableRawPointer(&labelBuffer)
        template[0].ulValueLen = CK_ULONG(labelSize)
        
        rv = C_GetAttributeValue(session, handle, &template, CK_ULONG(template.count))
        
        guard rv == CKR_OK else {
            return nil
        }
        
        return String(bytes: labelBuffer, encoding: .utf8)
    }
    
    /// Get all certificate attributes for debugging
    func getCertificateAttributes(session: CK_SESSION_HANDLE, handle: CK_OBJECT_HANDLE) -> [String: Any] {
        var attributes: [String: Any] = [:]
        
        // Common certificate attributes to query
        let attributeTypes: [CK_ULONG] = [
            CKA_CLASS,
            CKA_TOKEN,
            CKA_PRIVATE,
            CKA_LABEL,
            CKA_ID,
            CKA_CERTIFICATE_TYPE,
            CKA_SUBJECT,
            CKA_ISSUER,
            CKA_SERIAL_NUMBER,
            CKA_VALUE
        ]
        
        for attrType in attributeTypes {
            var template = [CK_ATTRIBUTE(type: attrType, pValue: nil, ulValueLen: 0)]
            
            var rv = C_GetAttributeValue(session, handle, &template, 1)
            
            if rv == CKR_OK || rv == CKR_BUFFER_TOO_SMALL {
                let size = Int(template[0].ulValueLen)
                if size > 0 && size < 10000 { // Reasonable size limit
                    var buffer = [CK_BYTE](repeating: 0, count: size)
                    template[0].pValue = UnsafeMutableRawPointer(&buffer)
                    template[0].ulValueLen = CK_ULONG(size)
                    
                    rv = C_GetAttributeValue(session, handle, &template, 1)
                    
                    if rv == CKR_OK {
                        let attrName = attributeTypeName(attrType)
                        attributes[attrName] = Data(buffer)
                    }
                }
            }
        }
        
        return attributes
    }
    
    /// Get human-readable attribute type name
    private func attributeTypeName(_ type: CK_ULONG) -> String {
        switch type {
        case CKA_CLASS: return "CLASS"
        case CKA_TOKEN: return "TOKEN"
        case CKA_PRIVATE: return "PRIVATE"
        case CKA_LABEL: return "LABEL"
        case CKA_ID: return "ID"
        case CKA_CERTIFICATE_TYPE: return "CERT_TYPE"
        case CKA_SUBJECT: return "SUBJECT"
        case CKA_ISSUER: return "ISSUER"
        case CKA_SERIAL_NUMBER: return "SERIAL"
        case CKA_VALUE: return "VALUE"
        default: return String(format: "0x%08X", type)
        }
    }
}
