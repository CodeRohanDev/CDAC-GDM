//
//  PKCS11NativeTest.swift
//  Runner
//
//  Test suite for native PKCS#11 implementation
//

import Foundation

/// Test suite for PKCS#11 native library integration
@available(iOS 16.0, *)
class PKCS11NativeTest {
    
    // MARK: - Basic Tests
    
    /// Test 1: Initialize and get library info
    static func testInitialization() {
        print("\n🧪 Test 1: Initialization")
        print("========================")
        
        let wrapper = PKCS11Wrapper.shared
        
        // Initialize
        guard case .success = wrapper.initialize() else {
            print("❌ Initialization failed")
            return
        }
        print("✅ Library initialized")
        
        // Get info
        if case .success(let info) = wrapper.getInfo() {
            print("✅ Library Info:")
            print("   Cryptoki Version: \(info.cryptokiVersion)")
            print("   Manufacturer: \(info.manufacturerID)")
            print("   Description: \(info.libraryDescription)")
            print("   Library Version: \(info.libraryVersion)")
        }
        
        // Finalize
        _ = wrapper.finalize()
        print("✅ Library finalized")
    }
    
    /// Test 2: Get slot list
    static func testSlotList() {
        print("\n🧪 Test 2: Slot List")
        print("===================")
        
        let wrapper = PKCS11Wrapper.shared
        
        guard case .success = wrapper.initialize() else {
            print("❌ Initialization failed")
            return
        }
        
        // Get slots
        if case .success(let slots) = wrapper.getSlotList(tokenPresent: true) {
            print("✅ Found \(slots.count) slot(s)")
            
            for (index, slotId) in slots.enumerated() {
                print("\n[\(index + 1)] Slot ID: \(slotId)")
                
                // Get slot info
                if case .success(let slotInfo) = wrapper.getSlotInfo(slotId: slotId) {
                    print("   Description: \(slotInfo.slotDescription)")
                    print("   Manufacturer: \(slotInfo.manufacturerID)")
                    print("   Hardware: v\(slotInfo.hardwareVersion)")
                    print("   Firmware: v\(slotInfo.firmwareVersion)")
                }
                
                // Get token info
                if case .success(let tokenInfo) = wrapper.getTokenInfo(slotId: slotId) {
                    print("   Token Label: \(tokenInfo.label)")
                    print("   Token Model: \(tokenInfo.model)")
                    print("   Serial Number: \(tokenInfo.serialNumber)")
                    print("   PIN Length: \(tokenInfo.minPinLen)-\(tokenInfo.maxPinLen)")
                }
            }
        } else {
            print("❌ Failed to get slot list")
        }
        
        _ = wrapper.finalize()
    }
    
    /// Test 3: Open and close session
    static func testSession() {
        print("\n🧪 Test 3: Session Management")
        print("=============================")
        
        let wrapper = PKCS11Wrapper.shared
        
        guard case .success = wrapper.initialize() else {
            print("❌ Initialization failed")
            return
        }
        
        guard case .success(let slots) = wrapper.getSlotList(tokenPresent: true),
              let slotId = slots.first else {
            print("❌ No slots available")
            _ = wrapper.finalize()
            return
        }
        
        // Open session
        guard case .success(let sessionHandle) = wrapper.openSession(slotId: slotId) else {
            print("❌ Failed to open session")
            _ = wrapper.finalize()
            return
        }
        print("✅ Session opened: \(sessionHandle)")
        
        // Get session info
        if case .success(let sessionInfo) = wrapper.getSessionInfo(sessionHandle: sessionHandle) {
            print("✅ Session Info:")
            print("   Slot ID: \(sessionInfo.slotID)")
            print("   State: \(sessionInfo.state)")
            print("   Flags: 0x\(String(format: "%08X", sessionInfo.flags))")
        }
        
        // Close session
        if case .success = wrapper.closeSession(sessionHandle: sessionHandle) {
            print("✅ Session closed")
        }
        
        _ = wrapper.finalize()
    }
    
    /// Test 4: Login and logout
    static func testAuthentication(pin: String) {
        print("\n🧪 Test 4: Authentication")
        print("=========================")
        
        let wrapper = PKCS11Wrapper.shared
        
        guard case .success = wrapper.initialize() else {
            print("❌ Initialization failed")
            return
        }
        
        guard case .success(let slots) = wrapper.getSlotList(tokenPresent: true),
              let slotId = slots.first else {
            print("❌ No slots available")
            _ = wrapper.finalize()
            return
        }
        
        guard case .success(let sessionHandle) = wrapper.openSession(slotId: slotId) else {
            print("❌ Failed to open session")
            _ = wrapper.finalize()
            return
        }
        
        // Login
        if case .success = wrapper.login(sessionHandle: sessionHandle, pin: pin) {
            print("✅ Login successful")
            
            // Logout
            if case .success = wrapper.logout(sessionHandle: sessionHandle) {
                print("✅ Logout successful")
            }
        } else {
            print("❌ Login failed")
        }
        
        _ = wrapper.closeSession(sessionHandle: sessionHandle)
        _ = wrapper.finalize()
    }
    
    /// Test 5: Find certificates
    static func testFindCertificates(pin: String) {
        print("\n🧪 Test 5: Find Certificates")
        print("============================")
        
        let wrapper = PKCS11Wrapper.shared
        let objectManager = PKCS11ObjectManager()
        
        guard case .success = wrapper.initialize() else {
            print("❌ Initialization failed")
            return
        }
        
        guard case .success(let slots) = wrapper.getSlotList(tokenPresent: true),
              let slotId = slots.first else {
            print("❌ No slots available")
            _ = wrapper.finalize()
            return
        }
        
        guard case .success(let sessionHandle) = wrapper.openSession(slotId: slotId) else {
            print("❌ Failed to open session")
            _ = wrapper.finalize()
            return
        }
        
        // Login
        guard case .success = wrapper.login(sessionHandle: sessionHandle, pin: pin) else {
            print("❌ Login failed")
            _ = wrapper.closeSession(sessionHandle: sessionHandle)
            _ = wrapper.finalize()
            return
        }
        
        // Find certificates
        if case .success(let certificates) = objectManager.findCertificates(sessionHandle: sessionHandle) {
            print("✅ Found \(certificates.count) certificate(s)")
            
            for (index, cert) in certificates.enumerated() {
                print("\n[\(index + 1)] \(cert.label)")
                print("   ID: \(cert.id.map { String(format: "%02X", $0) }.joined())")
                print("   Subject: \(cert.subjectString)")
                print("   Issuer: \(cert.issuerString)")
                print("   Serial: \(cert.serialNumberString)")
                print("   DER Size: \(cert.derData.count) bytes")
            }
        } else {
            print("❌ Failed to find certificates")
        }
        
        _ = wrapper.logout(sessionHandle: sessionHandle)
        _ = wrapper.closeSession(sessionHandle: sessionHandle)
        _ = wrapper.finalize()
    }
    
    /// Test 6: Find private keys
    static func testFindPrivateKeys(pin: String) {
        print("\n🧪 Test 6: Find Private Keys")
        print("============================")
        
        let wrapper = PKCS11Wrapper.shared
        let objectManager = PKCS11ObjectManager()
        
        guard case .success = wrapper.initialize() else {
            print("❌ Initialization failed")
            return
        }
        
        guard case .success(let slots) = wrapper.getSlotList(tokenPresent: true),
              let slotId = slots.first else {
            print("❌ No slots available")
            _ = wrapper.finalize()
            return
        }
        
        guard case .success(let sessionHandle) = wrapper.openSession(slotId: slotId) else {
            print("❌ Failed to open session")
            _ = wrapper.finalize()
            return
        }
        
        // Login
        guard case .success = wrapper.login(sessionHandle: sessionHandle, pin: pin) else {
            print("❌ Login failed")
            _ = wrapper.closeSession(sessionHandle: sessionHandle)
            _ = wrapper.finalize()
            return
        }
        
        // Find private keys
        if case .success(let keys) = objectManager.findPrivateKeys(sessionHandle: sessionHandle) {
            print("✅ Found \(keys.count) private key(s)")
            
            for (index, key) in keys.enumerated() {
                print("\n[\(index + 1)] \(key.label)")
                print("   ID: \(key.id.map { String(format: "%02X", $0) }.joined())")
                print("   Type: \(key.keyType.description)")
            }
        } else {
            print("❌ Failed to find private keys")
        }
        
        _ = wrapper.logout(sessionHandle: sessionHandle)
        _ = wrapper.closeSession(sessionHandle: sessionHandle)
        _ = wrapper.finalize()
    }
    
    /// Test 7: High-level service
    static func testService(pin: String) {
        print("\n🧪 Test 7: High-Level Service")
        print("=============================")
        
        let service = PKCS11Service.shared
        
        // Connect
        guard case .success(let tokenInfo) = service.connect(pin: pin) else {
            print("❌ Connection failed")
            return
        }
        
        print("✅ Connected to: \(tokenInfo.label)")
        print("   Model: \(tokenInfo.model)")
        print("   Serial: \(tokenInfo.serialNumber)")
        
        // List certificates
        if case .success(let certificates) = service.listCertificates() {
            print("\n✅ Certificates:")
            for cert in certificates {
                print("   - \(cert.label)")
            }
        }
        
        // List private keys
        if case .success(let keys) = service.listPrivateKeys() {
            print("\n✅ Private Keys:")
            for key in keys {
                print("   - \(key.label) (\(key.keyType.description))")
            }
        }
        
        // Disconnect
        service.disconnect()
        print("\n✅ Disconnected")
    }
    
    /// Test 8: Sign data
    static func testSigning(pin: String, keyId: Data) {
        print("\n🧪 Test 8: Signing Operation")
        print("============================")
        
        let service = PKCS11Service.shared
        
        guard case .success = service.connect(pin: pin) else {
            print("❌ Connection failed")
            return
        }
        
        let testData = "Hello, PKCS#11!".data(using: .utf8)!
        print("Data to sign: \"\(String(data: testData, encoding: .utf8)!)\"")
        
        if case .success(let signature) = service.signWithHash(data: testData, keyId: keyId) {
            print("✅ Signature created:")
            print("   Length: \(signature.count) bytes")
            print("   Base64: \(signature.base64EncodedString())")
            print("   Hex (first 32 bytes): \(signature.prefix(32).map { String(format: "%02x", $0) }.joined())")
        } else {
            print("❌ Signing failed")
        }
        
        service.disconnect()
    }
    
    // MARK: - Run All Tests
    
    static func runAllTests(pin: String? = nil) {
        print("🚀 PKCS#11 Native Library Test Suite")
        print("=====================================\n")
        
        testInitialization()
        testSlotList()
        testSession()
        
        if let pin = pin {
            testAuthentication(pin: pin)
            testFindCertificates(pin: pin)
            testFindPrivateKeys(pin: pin)
            testService(pin: pin)
        } else {
            print("\n⚠️ Skipping authentication tests (no PIN provided)")
        }
        
        print("\n🎉 Test Suite Complete!")
        print("=======================")
    }
}

// MARK: - Usage

/*
 
 // Run all tests without PIN (basic tests only)
 PKCS11NativeTest.runAllTests()
 
 // Run all tests with PIN (includes authentication tests)
 PKCS11NativeTest.runAllTests(pin: "123456")
 
 // Run individual tests
 PKCS11NativeTest.testInitialization()
 PKCS11NativeTest.testSlotList()
 PKCS11NativeTest.testSession()
 PKCS11NativeTest.testAuthentication(pin: "123456")
 PKCS11NativeTest.testFindCertificates(pin: "123456")
 PKCS11NativeTest.testFindPrivateKeys(pin: "123456")
 PKCS11NativeTest.testService(pin: "123456")
 
 // Test signing
 let keyId = Data([0x01]) // Your key ID
 PKCS11NativeTest.testSigning(pin: "123456", keyId: keyId)
 
 */
