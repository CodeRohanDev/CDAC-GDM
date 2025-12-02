//
//  PKCS11CertificateFinder.swift
//  Runner
//
//  Certificate discovery using PKCS#11 library with CryptoTokenKit
//

import Foundation
import CryptoTokenKit

/// Certificate finder using PKCS#11 library functions
@available(iOS 16.0, *)
class PKCS11CertificateFinder {
    
    // Shared log buffer for debugging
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
    
    /// Find certificates on a smart card using PKCS#11
    static func findCertificates(card: TKSmartCard, pin: String, completion: @escaping (Result<[[String: Any]], Error>) -> Void) {
        clearDebugLogs()
        
        addLog("🔍 Finding certificates using PKCS#11...")
        addLog("🔑 PIN length: \(pin.count)")
        
        // IMPORTANT: Begin card session BEFORE using PKCS#11
        addLog("🔌 Starting card session...")
        card.beginSession { success, error in
            guard success else {
                addLog("❌ Failed to start card session: \(error?.localizedDescription ?? "unknown")")
                completion(.failure(error ?? NSError(domain: "PKCS11", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to start card session"])))
                return
            }
            
            addLog("✅ Card session started")
            
            // Run PKCS#11 operations on background thread to avoid blocking
            DispatchQueue.global(qos: .userInitiated).async {
                addLog("🔄 Running PKCS#11 on background thread...")
                
                // Use PKCS11KeyPairFinder directly - it handles initialization and session management
                let wrapper = PKCS11Wrapper.shared
                let keyPairFinder = PKCS11KeyPairFinder(wrapper: wrapper)
                
                addLog("📋 Using PKCS#11 key pair finder...")
                let (keyPairs, keyPairLog) = keyPairFinder.findKeyPairs(pin: pin)
            
                // Add key pair logs
                for logLine in keyPairLog.components(separatedBy: "\n") {
                    if !logLine.isEmpty {
                        addLog(logLine)
                    }
                }
                
                // End card session
                card.endSession()
                addLog("🔌 Card session ended")
                
                if !keyPairs.isEmpty {
                    addLog("✅ Found \(keyPairs.count) certificate-key pair(s)")
                    
                    // Log details about each pair
                    for (index, pair) in keyPairs.enumerated() {
                        let label = pair["label"] as? String ?? "Unknown"
                        let keyType = pair["keyType"] as? String ?? "Unknown"
                        let keySize = pair["keySize"] as? Int ?? 0
                        let hasPrivateKey = pair["privateKeyHandle"] != nil
                        
                        addLog("  📜 Pair \(index + 1): \(label)")
                        addLog("    🔑 Key Type: \(keyType) (\(keySize) bits)")
                        addLog("    🔐 Private Key: \(hasPrivateKey ? "✅ Found" : "❌ Not found")")
                    }
                    
                    completion(.success(keyPairs))
                } else {
                    addLog("❌ Failed to find any certificates")
                    addLog("⚠️ Check that:")
                    addLog("  1. Token is properly inserted")
                    addLog("  2. PIN is correct")
                    addLog("  3. Token contains certificates")
                    
                    completion(.failure(NSError(
                        domain: "PKCS11",
                        code: -1,
                        userInfo: [NSLocalizedDescriptionKey: "No certificates found"]
                    )))
                }
            }
        }
    }
    
    /// Fallback: Find certificates using APDU commands (kept for reference, not used with PKCS#11)
    private static func findCertificatesViaAPDU(card: TKSmartCard, pin: String, completion: @escaping (Result<[[String: Any]], Error>) -> Void) {
        
        addLog("🔄 Falling back to APDU-based certificate reading...")
        addLog("🔑 PIN for APDU: \(pin)")
        
        card.beginSession { success, error in
            guard success else {
                addLog("❌ Failed to start card session: \(error?.localizedDescription ?? "unknown")")
                completion(.failure(error ?? NSError(domain: "APDU", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to start card session"])))
                return
            }
            
            addLog("✅ Card session started")
            
            // First, verify PIN using APDU
            verifyPinViaAPDU(card: card, pin: pin) { pinVerified in
                if !pinVerified {
                    addLog("⚠️ PIN verification via APDU failed, but continuing anyway...")
                }
                
                var certificates: [[String: Any]] = []
                let group = DispatchGroup()
                
                // Certificate file IDs - based on token structure exploration
                // Your token has: 6F08, 6F09, 6F10, 6F13, 6F14, 6F15, 6F17, 6F20, 6F21, 6F22, 6F24, 6F25
                let certFileIds: [(id: String, label: String, useDF: Bool)] = [
                    // Under DF 6F00
                    ("6F08", "Certificate 6F08 (DF)", true),
                    ("6F09", "Certificate 6F09 (DF)", true),
                    ("6F10", "Certificate 6F10 (DF)", true),
                    ("6F13", "Certificate 6F13 (DF)", true),
                    ("6F14", "Certificate 6F14 (DF)", true),
                    ("6F15", "Certificate 6F15 (DF)", true),
                    ("6F17", "Certificate 6F17 (DF)", true),
                    ("6F20", "Certificate 6F20 (DF)", true),
                    ("6F21", "Certificate 6F21 (DF)", true),
                    ("6F22", "Certificate 6F22 (DF)", true),
                    ("6F24", "Certificate 6F24 (DF)", true),
                    ("6F25", "Certificate 6F25 (DF)", true),
                    // Directly under MF (no DF) - as fallback
                    ("6F08", "Certificate 6F08 (Direct)", false),
                    ("6F09", "Certificate 6F09 (Direct)", false),
                    ("6F10", "Certificate 6F10 (Direct)", false),
                    ("6F13", "Certificate 6F13 (Direct)", false),
                    ("6F14", "Certificate 6F14 (Direct)", false),
                    ("6F15", "Certificate 6F15 (Direct)", false),
                    ("6F17", "Certificate 6F17 (Direct)", false),
                    ("6F20", "Certificate 6F20 (Direct)", false),
                    ("6F21", "Certificate 6F21 (Direct)", false),
                    ("6F22", "Certificate 6F22 (Direct)", false),
                    ("6F24", "Certificate 6F24 (Direct)", false),
                    ("6F25", "Certificate 6F25 (Direct)", false)
                ]
                
                addLog("🔍 Trying to read \(certFileIds.count) certificate locations...")
                
                for certFile in certFileIds {
                    group.enter()
                    
                    readCertificateFile(card: card, fileId: certFile.id, label: certFile.label, useDF: certFile.useDF) { result in
                        if case .success(let certData) = result {
                            addLog("✅ Successfully read certificate: \(certFile.label)")
                            // Check if we already have this certificate (avoid duplicates)
                            let isDuplicate = certificates.contains { existing in
                                guard let existingValue = existing["certValue"] as? String,
                                      let newValue = certData["certValue"] as? String else {
                                    return false
                                }
                                return existingValue == newValue
                            }
                            if !isDuplicate {
                                certificates.append(certData)
                            } else {
                                addLog("⚠️ Skipping duplicate certificate: \(certFile.label)")
                            }
                        } else {
                            addLog("⚠️ Failed to read certificate: \(certFile.label)")
                        }
                        group.leave()
                    }
                }
                
                group.notify(queue: .main) {
                    card.endSession()
                    addLog("✅ APDU search complete: Found \(certificates.count) certificate(s)")
                    completion(.success(certificates))
                }
            }
        }
    }
    
    /// Verify PIN using APDU command
    private static func verifyPinViaAPDU(card: TKSmartCard, pin: String, completion: @escaping (Bool) -> Void) {
        addLog("🔐 Verifying PIN via APDU...")
        
        // Convert PIN to bytes (ASCII)
        guard let pinData = pin.data(using: .ascii) else {
            addLog("❌ Failed to convert PIN to data")
            completion(false)
            return
        }
        
        // Try different PIN reference numbers
        // P2=00 is usually the user PIN, but some tokens use P2=01 or P2=80
        let pinReferences: [UInt8] = [0x00, 0x01, 0x80, 0x81]
        
        tryVerifyWithReference(card: card, pinData: pinData, references: pinReferences, index: 0, completion: completion)
    }
    
    private static func tryVerifyWithReference(card: TKSmartCard, pinData: Data, references: [UInt8], index: Int, completion: @escaping (Bool) -> Void) {
        guard index < references.count else {
            addLog("❌ All PIN reference attempts failed")
            completion(false)
            return
        }
        
        let pinRef = references[index]
        
        // VERIFY command: 00 20 00 [PIN_REF] [length] [PIN]
        var verifyCommand = Data([0x00, 0x20, 0x00, pinRef, UInt8(pinData.count)])
        verifyCommand.append(pinData)
        
        addLog("📤 Trying VERIFY with P2=\(String(format: "%02X", pinRef)): \(verifyCommand.map { String(format: "%02X", $0) }.joined(separator: " "))")
        
        card.transmit(verifyCommand) { response, error in
            guard let response = response, response.count >= 2 else {
                addLog("❌ VERIFY failed: \(error?.localizedDescription ?? "unknown")")
                // Try next reference
                tryVerifyWithReference(card: card, pinData: pinData, references: references, index: index + 1, completion: completion)
                return
            }
            
            let sw1 = response[response.count - 2]
            let sw2 = response[response.count - 1]
            
            addLog("📥 VERIFY response: \(response.map { String(format: "%02X", $0) }.joined(separator: " "))")
            
            if sw1 == 0x90 && sw2 == 0x00 {
                addLog("✅ PIN verified successfully with P2=\(String(format: "%02X", pinRef))")
                completion(true)
            } else if sw1 == 0x63 {
                // 63 CX means wrong PIN with X retries left
                addLog("❌ Wrong PIN: \(sw2 & 0x0F) retries left")
                completion(false)
            } else if sw1 == 0x6A && sw2 == 0x88 {
                // Referenced data not found - try next reference
                addLog("⚠️ PIN reference \(String(format: "%02X", pinRef)) not found, trying next...")
                tryVerifyWithReference(card: card, pinData: pinData, references: references, index: index + 1, completion: completion)
            } else {
                addLog("❌ PIN verification failed: SW=\(String(format: "%02X%02X", sw1, sw2))")
                // Try next reference
                tryVerifyWithReference(card: card, pinData: pinData, references: references, index: index + 1, completion: completion)
            }
        }
    }
    
    /// Read a certificate file using APDU
    private static func readCertificateFile(card: TKSmartCard, fileId: String, label: String, useDF: Bool, completion: @escaping (Result<[String: Any], Error>) -> Void) {
        
        addLog("📂 Reading certificate file: \(fileId) (\(label)) [DF: \(useDF)]")
        
        // Step 1: Select MF (Master File)
        let selectMF = Data([0x00, 0xA4, 0x00, 0x0C, 0x02, 0x3F, 0x00])
        
        card.transmit(selectMF) { response, error in
            guard let response = response, response.count >= 2 else {
                addLog("❌ Failed to select MF for \(fileId)")
                completion(.failure(NSError(domain: "APDU", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to select MF"])))
                return
            }
            
            let sw1 = response[response.count - 2]
            let sw2 = response[response.count - 1]
            
            guard sw1 == 0x90 && sw2 == 0x00 else {
                addLog("❌ MF selection failed: SW=\(String(format: "%02X%02X", sw1, sw2))")
                completion(.failure(NSError(domain: "APDU", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to select MF"])))
                return
            }
            
            // Step 2: Select Certificate DF (if needed)
            if useDF {
                let selectDF = Data([0x00, 0xA4, 0x01, 0x0C, 0x02, 0x6F, 0x00])
                
                addLog("📤 Selecting Certificate DF (6F00)...")
                
                card.transmit(selectDF) { responseDf, error in
                    guard let responseDf = responseDf, responseDf.count >= 2 else {
                        addLog("❌ Failed to select DF")
                        completion(.failure(NSError(domain: "APDU", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to select DF"])))
                        return
                    }
                    
                    let swDf1 = responseDf[responseDf.count - 2]
                    let swDf2 = responseDf[responseDf.count - 1]
                    
                    guard swDf1 == 0x90 && swDf2 == 0x00 else {
                        addLog("❌ DF selection failed: SW=\(String(format: "%02X%02X", swDf1, swDf2))")
                        completion(.failure(NSError(domain: "APDU", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to select DF"])))
                        return
                    }
                    
                    addLog("✅ Certificate DF selected")
                    
                    // Now select and read the certificate file
                    selectAndReadCertFile(card: card, fileId: fileId, label: label, completion: completion)
                }
            } else {
                // Read directly under MF (no DF)
                selectAndReadCertFile(card: card, fileId: fileId, label: label, completion: completion)
            }
        }
    }
    
    /// Select and read certificate file (helper function)
    private static func selectAndReadCertFile(card: TKSmartCard, fileId: String, label: String, completion: @escaping (Result<[String: Any], Error>) -> Void) {
        
        // Select certificate file (EF under current directory)
        let fileIdBytes = fileId.hexToBytes()
        let selectFile = Data([0x00, 0xA4, 0x02, 0x0C, 0x02] + fileIdBytes)
        
        addLog("📤 Selecting certificate file \(fileId)...")
        
        card.transmit(selectFile) { response2, error in
                guard let response2 = response2, response2.count >= 2 else {
                    addLog("❌ No response for file \(fileId)")
                    completion(.failure(NSError(domain: "APDU", code: -2, userInfo: [NSLocalizedDescriptionKey: "Certificate file not found"])))
                    return
                }
                
                let sw1_2 = response2[response2.count - 2]
                let sw2_2 = response2[response2.count - 1]
                
                guard sw1_2 == 0x90 && sw2_2 == 0x00 else {
                    addLog("⚠️ File \(fileId) not found: SW=\(String(format: "%02X%02X", sw1_2, sw2_2))")
                    completion(.failure(NSError(domain: "APDU", code: -2, userInfo: [NSLocalizedDescriptionKey: "Certificate file not found"])))
                    return
                }
                
                addLog("✅ File \(fileId) selected")
                
                // Read certificate data in chunks (max 256 bytes per read)
                addLog("📤 Reading binary data from \(fileId)...")
                
                readCertificateData(card: card, fileId: fileId, offset: 0, accumulatedData: Data()) { result in
                    switch result {
                    case .success(let certData):
                        addLog("✅ Read \(certData.count) bytes total from \(fileId)")
                        
                        let certValue = certData.base64EncodedString()
                        
                        completion(.success([
                            "id": fileId,
                            "label": label,
                            "certValue": certValue,
                            "fileId": fileId,
                            "size": certData.count
                        ]))
                    case .failure(let error):
                        completion(.failure(error))
                    }
                }
            }
    }
    
    /// Read certificate data in chunks (recursive)
    private static func readCertificateData(card: TKSmartCard, fileId: String, offset: Int, accumulatedData: Data, completion: @escaping (Result<Data, Error>) -> Void) {
        
        // Calculate offset bytes
        let offsetHigh = UInt8((offset >> 8) & 0xFF)
        let offsetLow = UInt8(offset & 0xFF)
        
        // Read up to 256 bytes
        let readBinary = Data([0x00, 0xB0, offsetHigh, offsetLow, 0x00])
        
        card.transmit(readBinary) { response, error in
            guard let response = response, response.count >= 2 else {
                addLog("❌ Failed to read at offset \(offset)")
                completion(.failure(NSError(domain: "APDU", code: -3, userInfo: [NSLocalizedDescriptionKey: "Failed to read certificate"])))
                return
            }
            
            let sw1 = response[response.count - 2]
            let sw2 = response[response.count - 1]
            
            // Check for end of file or success
            if sw1 == 0x90 && sw2 == 0x00 {
                // Success - more data available
                let chunk = response.prefix(response.count - 2)
                var newData = accumulatedData
                newData.append(chunk)
                
                if chunk.count < 256 {
                    // Last chunk (less than 256 bytes)
                    addLog("📥 Read final chunk: \(chunk.count) bytes at offset \(offset)")
                    completion(.success(newData))
                } else {
                    // More data to read
                    addLog("📥 Read chunk: \(chunk.count) bytes at offset \(offset)")
                    readCertificateData(card: card, fileId: fileId, offset: offset + chunk.count, accumulatedData: newData, completion: completion)
                }
            } else if sw1 == 0x62 && sw2 == 0x82 {
                // End of file reached
                addLog("📥 End of file reached at offset \(offset)")
                completion(.success(accumulatedData))
            } else if sw1 == 0x6B && sw2 == 0x00 {
                // Wrong parameters (offset beyond file)
                addLog("📥 Reached end of file (wrong parameters)")
                completion(.success(accumulatedData))
            } else {
                addLog("❌ Read failed at offset \(offset): SW=\(String(format: "%02X%02X", sw1, sw2))")
                // Return what we have so far
                if !accumulatedData.isEmpty {
                    completion(.success(accumulatedData))
                } else {
                    completion(.failure(NSError(domain: "APDU", code: -3, userInfo: [NSLocalizedDescriptionKey: "Failed to read certificate"])))
                }
            }
        }
    }
}

// Helper extension
extension String {
    func hexToBytes() -> [UInt8] {
        var bytes: [UInt8] = []
        var index = startIndex
        while index < endIndex {
            let nextIndex = self.index(index, offsetBy: 2, limitedBy: endIndex) ?? endIndex
            if let byte = UInt8(self[index..<nextIndex], radix: 16) {
                bytes.append(byte)
            }
            index = nextIndex
        }
        return bytes
    }
}
