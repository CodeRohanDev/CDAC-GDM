//
//  PKCS11ObjectManager.swift
//  Runner
//
//  Object discovery and management for PKCS#11
//

import Foundation

/// Manager for PKCS#11 object operations (certificates, keys, etc.)
@available(iOS 16.0, *)
class PKCS11ObjectManager {
    
    private let wrapper = PKCS11Wrapper.shared
    
    // MARK: - Certificate Discovery
    
    /// Find all certificates on the token
    func findCertificates(sessionHandle: CK_SESSION_HANDLE) -> Result<[CertificateObject], PKCS11Error> {
        print("🔍 Finding certificates...")
        
        // Create search template for certificates
        var certClass: CK_ULONG = CKO_CERTIFICATE
        var certType: CK_ULONG = CKC_X_509
        
        var template = [
            CK_ATTRIBUTE(type: CKA_CLASS, pValue: &certClass, ulValueLen: CK_ULONG(MemoryLayout<CK_ULONG>.size)),
            CK_ATTRIBUTE(type: CKA_CERTIFICATE_TYPE, pValue: &certType, ulValueLen: CK_ULONG(MemoryLayout<CK_ULONG>.size))
        ]
        
        // Initialize search
        var rv = C_FindObjectsInit(sessionHandle, &template, CK_ULONG(template.count))
        guard rv == CKR_OK else {
            print("❌ C_FindObjectsInit failed: 0x\(String(format: "%08X", rv))")
            return .failure(.generalError(code: rv))
        }
        
        var certificates: [CertificateObject] = []
        var objectHandle: CK_OBJECT_HANDLE = 0
        var objectCount: CK_ULONG = 0
        
        // Find all certificate objects
        repeat {
            rv = C_FindObjects(sessionHandle, &objectHandle, 1, &objectCount)
            guard rv == CKR_OK else {
                C_FindObjectsFinal(sessionHandle)
                print("❌ C_FindObjects failed: 0x\(String(format: "%08X", rv))")
                return .failure(.generalError(code: rv))
            }
            
            if objectCount > 0 {
                // Get certificate attributes
                if let cert = getCertificateAttributes(sessionHandle: sessionHandle, objectHandle: objectHandle) {
                    certificates.append(cert)
                }
            }
        } while objectCount > 0
        
        // Finalize search
        rv = C_FindObjectsFinal(sessionHandle)
        guard rv == CKR_OK else {
            print("❌ C_FindObjectsFinal failed: 0x\(String(format: "%08X", rv))")
            return .failure(.generalError(code: rv))
        }
        
        print("✅ Found \(certificates.count) certificate(s)")
        return .success(certificates)
    }
    
    /// Get certificate attributes
    private func getCertificateAttributes(sessionHandle: CK_SESSION_HANDLE, objectHandle: CK_OBJECT_HANDLE) -> CertificateObject? {
        // First, get the size of each attribute
        var template = [
            CK_ATTRIBUTE(type: CKA_LABEL, pValue: nil, ulValueLen: 0),
            CK_ATTRIBUTE(type: CKA_ID, pValue: nil, ulValueLen: 0),
            CK_ATTRIBUTE(type: CKA_VALUE, pValue: nil, ulValueLen: 0),
            CK_ATTRIBUTE(type: CKA_SUBJECT, pValue: nil, ulValueLen: 0),
            CK_ATTRIBUTE(type: CKA_ISSUER, pValue: nil, ulValueLen: 0),
            CK_ATTRIBUTE(type: CKA_SERIAL_NUMBER, pValue: nil, ulValueLen: 0)
        ]
        
        var rv = C_GetAttributeValue(sessionHandle, objectHandle, &template, CK_ULONG(template.count))
        guard rv == CKR_OK else {
            print("⚠️ Failed to get attribute sizes: 0x\(String(format: "%08X", rv))")
            return nil
        }
        
        // Allocate buffers and get actual values
        var labelBuffer = [CK_BYTE](repeating: 0, count: Int(template[0].ulValueLen))
        var idBuffer = [CK_BYTE](repeating: 0, count: Int(template[1].ulValueLen))
        var valueBuffer = [CK_BYTE](repeating: 0, count: Int(template[2].ulValueLen))
        var subjectBuffer = [CK_BYTE](repeating: 0, count: Int(template[3].ulValueLen))
        var issuerBuffer = [CK_BYTE](repeating: 0, count: Int(template[4].ulValueLen))
        var serialBuffer = [CK_BYTE](repeating: 0, count: Int(template[5].ulValueLen))
        
        labelBuffer.withUnsafeMutableBytes { labelPtr in
            idBuffer.withUnsafeMutableBytes { idPtr in
                valueBuffer.withUnsafeMutableBytes { valuePtr in
                    subjectBuffer.withUnsafeMutableBytes { subjectPtr in
                        issuerBuffer.withUnsafeMutableBytes { issuerPtr in
                            serialBuffer.withUnsafeMutableBytes { serialPtr in
                                template[0].pValue = labelPtr.baseAddress
                                template[1].pValue = idPtr.baseAddress
                                template[2].pValue = valuePtr.baseAddress
                                template[3].pValue = subjectPtr.baseAddress
                                template[4].pValue = issuerPtr.baseAddress
                                template[5].pValue = serialPtr.baseAddress
                                
                                rv = C_GetAttributeValue(sessionHandle, objectHandle, &template, CK_ULONG(template.count))
                            }
                        }
                    }
                }
            }
        }
        
        guard rv == CKR_OK else {
            print("⚠️ Failed to get attribute values: 0x\(String(format: "%08X", rv))")
            return nil
        }
        
        // Convert to Swift types
        let label = String(bytes: labelBuffer, encoding: .utf8) ?? "Unknown"
        let id = Data(idBuffer)
        let derData = Data(valueBuffer)
        let subject = Data(subjectBuffer)
        let issuer = Data(issuerBuffer)
        let serialNumber = Data(serialBuffer)
        
        return CertificateObject(
            handle: objectHandle,
            label: label,
            id: id,
            derData: derData,
            subject: subject,
            issuer: issuer,
            serialNumber: serialNumber
        )
    }
    
    // MARK: - Private Key Discovery
    
    /// Find all private keys on the token
    func findPrivateKeys(sessionHandle: CK_SESSION_HANDLE) -> Result<[PrivateKeyObject], PKCS11Error> {
        print("🔍 Finding private keys...")
        
        // Create search template for private keys
        var keyClass: CK_ULONG = CKO_PRIVATE_KEY
        
        var template = [
            CK_ATTRIBUTE(type: CKA_CLASS, pValue: &keyClass, ulValueLen: CK_ULONG(MemoryLayout<CK_ULONG>.size))
        ]
        
        // Initialize search
        var rv = C_FindObjectsInit(sessionHandle, &template, CK_ULONG(template.count))
        guard rv == CKR_OK else {
            print("❌ C_FindObjectsInit failed: 0x\(String(format: "%08X", rv))")
            return .failure(.generalError(code: rv))
        }
        
        var privateKeys: [PrivateKeyObject] = []
        var objectHandle: CK_OBJECT_HANDLE = 0
        var objectCount: CK_ULONG = 0
        
        // Find all private key objects
        repeat {
            rv = C_FindObjects(sessionHandle, &objectHandle, 1, &objectCount)
            guard rv == CKR_OK else {
                C_FindObjectsFinal(sessionHandle)
                print("❌ C_FindObjects failed: 0x\(String(format: "%08X", rv))")
                return .failure(.generalError(code: rv))
            }
            
            if objectCount > 0 {
                // Get private key attributes
                if let key = getPrivateKeyAttributes(sessionHandle: sessionHandle, objectHandle: objectHandle) {
                    privateKeys.append(key)
                }
            }
        } while objectCount > 0
        
        // Finalize search
        rv = C_FindObjectsFinal(sessionHandle)
        guard rv == CKR_OK else {
            print("❌ C_FindObjectsFinal failed: 0x\(String(format: "%08X", rv))")
            return .failure(.generalError(code: rv))
        }
        
        print("✅ Found \(privateKeys.count) private key(s)")
        return .success(privateKeys)
    }
    
    /// Get private key attributes
    private func getPrivateKeyAttributes(sessionHandle: CK_SESSION_HANDLE, objectHandle: CK_OBJECT_HANDLE) -> PrivateKeyObject? {
        // First, get the size of each attribute
        var template = [
            CK_ATTRIBUTE(type: CKA_LABEL, pValue: nil, ulValueLen: 0),
            CK_ATTRIBUTE(type: CKA_ID, pValue: nil, ulValueLen: 0),
            CK_ATTRIBUTE(type: CKA_KEY_TYPE, pValue: nil, ulValueLen: 0)
        ]
        
        var rv = C_GetAttributeValue(sessionHandle, objectHandle, &template, CK_ULONG(template.count))
        guard rv == CKR_OK else {
            print("⚠️ Failed to get attribute sizes: 0x\(String(format: "%08X", rv))")
            return nil
        }
        
        // Allocate buffers and get actual values
        var labelBuffer = [CK_BYTE](repeating: 0, count: Int(template[0].ulValueLen))
        var idBuffer = [CK_BYTE](repeating: 0, count: Int(template[1].ulValueLen))
        var keyType: CK_ULONG = 0
        
        labelBuffer.withUnsafeMutableBytes { labelPtr in
            idBuffer.withUnsafeMutableBytes { idPtr in
                withUnsafeMutablePointer(to: &keyType) { keyTypePtr in
                    template[0].pValue = labelPtr.baseAddress
                    template[1].pValue = idPtr.baseAddress
                    template[2].pValue = UnsafeMutableRawPointer(keyTypePtr)
                    template[2].ulValueLen = CK_ULONG(MemoryLayout<CK_ULONG>.size)
                    
                    rv = C_GetAttributeValue(sessionHandle, objectHandle, &template, CK_ULONG(template.count))
                }
            }
        }
        
        guard rv == CKR_OK else {
            print("⚠️ Failed to get attribute values: 0x\(String(format: "%08X", rv))")
            return nil
        }
        
        // Convert to Swift types
        let label = String(bytes: labelBuffer, encoding: .utf8) ?? "Unknown"
        let id = Data(idBuffer)
        let keyTypeEnum: KeyType = (keyType == CKK_RSA) ? .rsa : (keyType == CKK_EC) ? .ecc : .unknown
        
        return PrivateKeyObject(
            handle: objectHandle,
            label: label,
            id: id,
            keyType: keyTypeEnum
        )
    }
}

// MARK: - Data Models

struct CertificateObject {
    let handle: CK_OBJECT_HANDLE
    let label: String
    let id: Data
    let derData: Data
    let subject: Data
    let issuer: Data
    let serialNumber: Data
    
    /// Parse subject DN to readable string
    var subjectString: String {
        // Simple hex representation for now
        return subject.map { String(format: "%02X", $0) }.joined(separator: " ")
    }
    
    /// Parse issuer DN to readable string
    var issuerString: String {
        // Simple hex representation for now
        return issuer.map { String(format: "%02X", $0) }.joined(separator: " ")
    }
    
    /// Parse serial number to hex string
    var serialNumberString: String {
        return serialNumber.map { String(format: "%02X", $0) }.joined()
    }
}

struct PrivateKeyObject {
    let handle: CK_OBJECT_HANDLE
    let label: String
    let id: Data
    let keyType: KeyType
}

enum KeyType {
    case rsa
    case ecc
    case unknown
    
    var description: String {
        switch self {
        case .rsa: return "RSA"
        case .ecc: return "ECC"
        case .unknown: return "Unknown"
        }
    }
}
