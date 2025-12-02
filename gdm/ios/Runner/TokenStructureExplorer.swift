//
//  TokenStructureExplorer.swift
//  Runner
//
//  Token structure enumeration using PKCS#11
//

import Foundation
import CryptoTokenKit

/// Token structure explorer using PKCS#11
@available(iOS 16.0, *)
class TokenStructureExplorer {
    
    private static var debugLogs: [String] = []
    
    private static func addLog(_ message: String) {
        print(message)
        debugLogs.append(message)
    }
    
    static func getDebugLogs() -> [String] {
        return debugLogs
    }
    
    static func clearDebugLogs() {
        debugLogs.removeAll()
    }
    
    /// Explore token structure
    static func exploreToken(card: TKSmartCard, pin: String, completion: @escaping (Result<[String: Any], Error>) -> Void) {
        clearDebugLogs()
        
        addLog("🔍 Exploring token structure...")
        addLog("🔑 PIN length: \(pin.count)")
        
        var structure: [String: Any] = [:]
        
        // Initialize PKCS#11
        let wrapper = PKCS11Wrapper.shared
        
        guard case .success = wrapper.initialize() else {
            addLog("❌ Failed to initialize PKCS#11")
            // Fall back to APDU exploration
            exploreViaAPDU(card: card, pin: pin, completion: completion)
            return
        }
        
        // Get slot information
        addLog("📊 Getting slot information...")
        var slotCount: CK_ULONG = 0
        var rv = C_GetSlotList(1, nil, &slotCount)
        
        if rv == CKR_OK && slotCount > 0 {
            addLog("✅ Found \(slotCount) slot(s)")
            var slots = [CK_SLOT_ID](repeating: 0, count: Int(slotCount))
            rv = C_GetSlotList(1, &slots, &slotCount)
            
            if rv == CKR_OK {
                structure["slotCount"] = Int(slotCount)
                structure["slots"] = slots.map { Int($0) }
                
                // Get info for first slot
                let slotId = slots[0]
                var slotInfo = CK_SLOT_INFO()
                rv = C_GetSlotInfo(slotId, &slotInfo)
                
                if rv == CKR_OK {
                    let slotDesc = String(cString: [CK_BYTE](UnsafeBufferPointer(start: &slotInfo.slotDescription.0, count: 64)) + [0])
                    let manufacturer = String(cString: [CK_BYTE](UnsafeBufferPointer(start: &slotInfo.manufacturerID.0, count: 32)) + [0])
                    
                    addLog("📍 Slot: \(slotDesc.trimmingCharacters(in: .whitespaces))")
                    addLog("🏭 Manufacturer: \(manufacturer.trimmingCharacters(in: .whitespaces))")
                    
                    structure["slotDescription"] = slotDesc.trimmingCharacters(in: .whitespaces)
                    structure["manufacturer"] = manufacturer.trimmingCharacters(in: .whitespaces)
                }
                
                // Get token info
                var tokenInfo = CK_TOKEN_INFO()
                rv = C_GetTokenInfo(slotId, &tokenInfo)
                
                if rv == CKR_OK {
                    let label = String(cString: [CK_BYTE](UnsafeBufferPointer(start: &tokenInfo.label.0, count: 32)) + [0])
                    let model = String(cString: [CK_BYTE](UnsafeBufferPointer(start: &tokenInfo.model.0, count: 16)) + [0])
                    let serial = String(cString: [CK_BYTE](UnsafeBufferPointer(start: &tokenInfo.serialNumber.0, count: 16)) + [0])
                    
                    addLog("🏷️  Label: \(label.trimmingCharacters(in: .whitespaces))")
                    addLog("📦 Model: \(model.trimmingCharacters(in: .whitespaces))")
                    addLog("🔢 Serial: \(serial.trimmingCharacters(in: .whitespaces))")
                    
                    structure["tokenLabel"] = label.trimmingCharacters(in: .whitespaces)
                    structure["tokenModel"] = model.trimmingCharacters(in: .whitespaces)
                    structure["tokenSerial"] = serial.trimmingCharacters(in: .whitespaces)
                }
                
                // Try to open session and enumerate objects
                if case .success(let sessionHandle) = wrapper.openSession(slotId: slotId, readWrite: false) {
                    addLog("✅ Session opened: \(sessionHandle)")
                    
                    // Try to login
                    if case .success = wrapper.login(sessionHandle: sessionHandle, pin: pin) {
                        addLog("✅ Logged in successfully")
                        
                        // Enumerate all objects
                        let objects = enumerateObjects(sessionHandle: sessionHandle)
                        structure["objects"] = objects
                        structure["objectCount"] = objects.count
                        
                        _ = wrapper.logout(sessionHandle: sessionHandle)
                    } else {
                        addLog("⚠️ Login failed, trying without login...")
                        let objects = enumerateObjects(sessionHandle: sessionHandle)
                        structure["objects"] = objects
                        structure["objectCount"] = objects.count
                    }
                    
                    _ = wrapper.closeSession(sessionHandle: sessionHandle)
                } else {
                    addLog("⚠️ Failed to open PKCS#11 session")
                }
            }
        }
        
        // Also explore via APDU
        exploreViaAPDU(card: card, pin: pin) { result in
            switch result {
            case .success(let apduStructure):
                structure["apduExploration"] = apduStructure
            case .failure:
                addLog("⚠️ APDU exploration failed")
            }
            
            structure["debugLogs"] = debugLogs
            completion(.success(structure))
        }
    }
    
    /// Enumerate all objects in the token
    private static func enumerateObjects(sessionHandle: CK_SESSION_HANDLE) -> [[String: Any]] {
        addLog("📋 Enumerating all objects...")
        
        var objects: [[String: Any]] = []
        
        // Find all objects (no filter)
        var rv = C_FindObjectsInit(sessionHandle, nil, 0)
        
        guard rv == CKR_OK else {
            addLog("❌ C_FindObjectsInit failed: 0x\(String(format: "%08X", rv))")
            return objects
        }
        
        addLog("✅ Object search initialized")
        
        var objectHandle: CK_OBJECT_HANDLE = 0
        var objectCount: CK_ULONG = 0
        var foundCount = 0
        
        repeat {
            rv = C_FindObjects(sessionHandle, &objectHandle, 1, &objectCount)
            
            if rv == CKR_OK && objectCount > 0 {
                foundCount += 1
                addLog("📦 Object \(foundCount): Handle=\(objectHandle)")
                
                if let objectInfo = getObjectInfo(sessionHandle: sessionHandle, objectHandle: objectHandle) {
                    objects.append(objectInfo)
                }
            }
        } while rv == CKR_OK && objectCount > 0 && foundCount < 100 // Safety limit
        
        _ = C_FindObjectsFinal(sessionHandle)
        
        addLog("✅ Found \(objects.count) objects")
        
        return objects
    }
    
    /// Get detailed information about an object
    private static func getObjectInfo(sessionHandle: CK_SESSION_HANDLE, objectHandle: CK_OBJECT_HANDLE) -> [String: Any]? {
        var info: [String: Any] = ["handle": Int(objectHandle)]
        
        // Get object class
        var objClass: CK_ULONG = 0
        var template = [
            CK_ATTRIBUTE(type: CKA_CLASS, pValue: &objClass, ulValueLen: CK_ULONG(MemoryLayout<CK_ULONG>.size))
        ]
        
        var rv = C_GetAttributeValue(sessionHandle, objectHandle, &template, 1)
        
        if rv == CKR_OK {
            let className = getClassName(objClass)
            info["class"] = className
            info["classCode"] = Int(objClass)
            addLog("  📂 Class: \(className)")
            
            // Get additional attributes based on class
            switch objClass {
            case CKO_CERTIFICATE:
                if let certInfo = getCertificateInfo(sessionHandle: sessionHandle, objectHandle: objectHandle) {
                    info.merge(certInfo) { (_, new) in new }
                }
            case CKO_PRIVATE_KEY:
                if let keyInfo = getKeyInfo(sessionHandle: sessionHandle, objectHandle: objectHandle) {
                    info.merge(keyInfo) { (_, new) in new }
                }
            default:
                break
            }
        }
        
        return info
    }
    
    /// Get certificate-specific information
    private static func getCertificateInfo(sessionHandle: CK_SESSION_HANDLE, objectHandle: CK_OBJECT_HANDLE) -> [String: Any]? {
        var info: [String: Any] = [:]
        
        // Get label, ID, and value size
        var template = [
            CK_ATTRIBUTE(type: CKA_LABEL, pValue: nil, ulValueLen: 0),
            CK_ATTRIBUTE(type: CKA_ID, pValue: nil, ulValueLen: 0),
            CK_ATTRIBUTE(type: CKA_VALUE, pValue: nil, ulValueLen: 0)
        ]
        
        var rv = C_GetAttributeValue(sessionHandle, objectHandle, &template, CK_ULONG(template.count))
        
        guard rv == CKR_OK else { return info }
        
        // Get label
        if template[0].ulValueLen > 0 {
            var labelBuffer = [CK_BYTE](repeating: 0, count: Int(template[0].ulValueLen))
            labelBuffer.withUnsafeMutableBytes { labelPtr in
                template[0].pValue = labelPtr.baseAddress
                rv = C_GetAttributeValue(sessionHandle, objectHandle, &template, 1)
            }
            if rv == CKR_OK {
                let label = String(bytes: labelBuffer, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                info["label"] = label
                addLog("    🏷️  Label: \(label)")
            }
        }
        
        // Get ID
        if template[1].ulValueLen > 0 {
            var idBuffer = [CK_BYTE](repeating: 0, count: Int(template[1].ulValueLen))
            idBuffer.withUnsafeMutableBytes { idPtr in
                template[1].pValue = idPtr.baseAddress
                rv = C_GetAttributeValue(sessionHandle, objectHandle, &template[1], 1)
            }
            if rv == CKR_OK {
                let id = Data(idBuffer).map { String(format: "%02X", $0) }.joined()
                info["id"] = id
                addLog("    🆔 ID: \(id)")
            }
        }
        
        // Get value size
        info["size"] = Int(template[2].ulValueLen)
        addLog("    📏 Size: \(template[2].ulValueLen) bytes")
        
        return info
    }
    
    /// Get key-specific information
    private static func getKeyInfo(sessionHandle: CK_SESSION_HANDLE, objectHandle: CK_OBJECT_HANDLE) -> [String: Any]? {
        var info: [String: Any] = [:]
        
        // Get key type and label
        var keyType: CK_ULONG = 0
        var template = [
            CK_ATTRIBUTE(type: CKA_KEY_TYPE, pValue: &keyType, ulValueLen: CK_ULONG(MemoryLayout<CK_ULONG>.size)),
            CK_ATTRIBUTE(type: CKA_LABEL, pValue: nil, ulValueLen: 0)
        ]
        
        var rv = C_GetAttributeValue(sessionHandle, objectHandle, &template, CK_ULONG(template.count))
        
        if rv == CKR_OK {
            let keyTypeName = getKeyTypeName(keyType)
            info["keyType"] = keyTypeName
            addLog("    🔑 Key Type: \(keyTypeName)")
            
            // Get label
            if template[1].ulValueLen > 0 {
                var labelBuffer = [CK_BYTE](repeating: 0, count: Int(template[1].ulValueLen))
                labelBuffer.withUnsafeMutableBytes { labelPtr in
                    template[1].pValue = labelPtr.baseAddress
                    rv = C_GetAttributeValue(sessionHandle, objectHandle, &template[1], 1)
                }
                if rv == CKR_OK {
                    let label = String(bytes: labelBuffer, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    info["label"] = label
                    addLog("    🏷️  Label: \(label)")
                }
            }
        }
        
        return info
    }
    
    /// Explore token structure via APDU
    private static func exploreViaAPDU(card: TKSmartCard, pin: String, completion: @escaping (Result<[String: Any], Error>) -> Void) {
        addLog("🔍 Exploring via APDU...")
        
        card.beginSession { success, error in
            guard success else {
                completion(.failure(error ?? NSError(domain: "APDU", code: -1)))
                return
            }
            
            var structure: [String: Any] = [:]
            var files: [[String: Any]] = []
            
            // Try common file IDs
            let fileIds: [String] = [
                "3F00", // MF
                "6F00", // Certificate DF
                "6F08", "6F09", "6F0A", "6F0B", "6F0C", "6F0D", "6F0E", "6F0F",
                "6F10", "6F11", "6F12", "6F13", "6F14", "6F15", "6F16", "6F17",
                "6F18", "6F19", "6F1A", "6F1B", "6F1C", "6F1D", "6F1E", "6F1F",
                "6F20", "6F21", "6F22", "6F23", "6F24", "6F25"
            ]
            
            let group = DispatchGroup()
            
            for fileId in fileIds {
                group.enter()
                
                checkFile(card: card, fileId: fileId) { fileInfo in
                    if let fileInfo = fileInfo {
                        files.append(fileInfo)
                    }
                    group.leave()
                }
            }
            
            group.notify(queue: .main) {
                card.endSession()
                structure["files"] = files
                structure["fileCount"] = files.count
                addLog("✅ APDU exploration complete: Found \(files.count) files")
                completion(.success(structure))
            }
        }
    }
    
    /// Check if a file exists and get its info
    private static func checkFile(card: TKSmartCard, fileId: String, completion: @escaping ([String: Any]?) -> Void) {
        // Select MF first
        let selectMF = Data([0x00, 0xA4, 0x00, 0x0C, 0x02, 0x3F, 0x00])
        
        card.transmit(selectMF) { _, _ in
            // Try to select the file
            let fileIdBytes = fileId.hexToBytes()
            let p1: UInt8 = fileId == "6F00" ? 0x01 : 0x02 // DF or EF
            let selectFile = Data([0x00, 0xA4, p1, 0x0C, 0x02] + fileIdBytes)
            
            card.transmit(selectFile) { response, _ in
                guard let response = response, response.count >= 2 else {
                    completion(nil)
                    return
                }
                
                let sw1 = response[response.count - 2]
                let sw2 = response[response.count - 1]
                
                if sw1 == 0x90 && sw2 == 0x00 {
                    addLog("✅ File \(fileId) exists")
                    completion([
                        "fileId": fileId,
                        "exists": true,
                        "type": fileId == "6F00" ? "DF" : "EF"
                    ])
                } else {
                    completion(nil)
                }
            }
        }
    }
    
    // Helper functions
    private static func getClassName(_ classCode: CK_ULONG) -> String {
        switch classCode {
        case CKO_CERTIFICATE: return "Certificate"
        case CKO_PRIVATE_KEY: return "Private Key"
        case 0x00000002: return "Public Key"
        case 0x00000004: return "Secret Key"
        case 0x00000005: return "HW Feature"
        case 0x00000006: return "Domain Parameters"
        case 0x00000007: return "Mechanism"
        default: return "Unknown (0x\(String(format: "%08X", classCode)))"
        }
    }
    
    private static func getKeyTypeName(_ keyType: CK_ULONG) -> String {
        switch keyType {
        case CKK_RSA: return "RSA"
        case CKK_EC: return "ECC"
        case 0x00000001: return "DSA"
        case 0x00000002: return "DH"
        default: return "Unknown (0x\(String(format: "%08X", keyType)))"
        }
    }
}
