//
//  PKCS11Service.swift
//  Runner
//
//  High-level service for PKCS#11 operations
//

import Foundation

/// High-level service for PKCS#11 token operations
@available(iOS 16.0, *)
class PKCS11Service {
    
    // MARK: - Singleton
    static let shared = PKCS11Service()
    
    private let wrapper = PKCS11Wrapper.shared
    private let objectManager = PKCS11ObjectManager()
    private let cryptoManager = PKCS11CryptoManager()
    
    private var currentSession: CK_SESSION_HANDLE?
    private var currentSlot: CK_SLOT_ID?
    
    private init() {}
    
    // MARK: - Initialization
    
    /// Initialize the PKCS#11 library and detect token
    func initialize() -> Result<TokenInfo, PKCS11Error> {
        print("🚀 Initializing PKCS#11 Service...")
        
        // Initialize library
        if case .failure(let error) = wrapper.initialize() {
            return .failure(error)
        }
        
        // Get slot list
        guard case .success(let slots) = wrapper.getSlotList(tokenPresent: true),
              let firstSlot = slots.first else {
            return .failure(.generalError(code: CKR_TOKEN_NOT_PRESENT))
        }
        
        currentSlot = firstSlot
        print("✅ Using slot: \(firstSlot)")
        
        // Get token info
        guard case .success(let tokenInfo) = wrapper.getTokenInfo(slotId: firstSlot) else {
            return .failure(.generalError(code: CKR_TOKEN_NOT_RECOGNIZED))
        }
        
        print("✅ Token detected: \(tokenInfo.label)")
        return .success(tokenInfo)
    }
    
    /// Cleanup and finalize
    func finalize() {
        if let session = currentSession {
            _ = wrapper.closeSession(sessionHandle: session)
            currentSession = nil
        }
        _ = wrapper.finalize()
        print("✅ PKCS#11 Service finalized")
    }
    
    // MARK: - Session Management
    
    /// Open a session with the token
    func openSession() -> Result<Void, PKCS11Error> {
        guard let slotId = currentSlot else {
            return .failure(.generalError(code: CKR_SLOT_ID_INVALID))
        }
        
        guard case .success(let sessionHandle) = wrapper.openSession(slotId: slotId, readWrite: false) else {
            return .failure(.generalError(code: CKR_SESSION_HANDLE_INVALID))
        }
        
        currentSession = sessionHandle
        return .success(())
    }
    
    /// Close the current session
    func closeSession() -> Result<Void, PKCS11Error> {
        guard let session = currentSession else {
            return .success(())
        }
        
        let result = wrapper.closeSession(sessionHandle: session)
        currentSession = nil
        return result
    }
    
    // MARK: - Authentication
    
    /// Login with PIN
    func login(pin: String) -> Result<Void, PKCS11Error> {
        guard let session = currentSession else {
            return .failure(.invalidSession)
        }
        
        return wrapper.login(sessionHandle: session, pin: pin)
    }
    
    /// Logout
    func logout() -> Result<Void, PKCS11Error> {
        guard let session = currentSession else {
            return .failure(.invalidSession)
        }
        
        return wrapper.logout(sessionHandle: session)
    }
    
    // MARK: - Certificate Operations
    
    /// List all certificates on the token
    func listCertificates() -> Result<[CertificateObject], PKCS11Error> {
        guard let session = currentSession else {
            return .failure(.invalidSession)
        }
        
        return objectManager.findCertificates(sessionHandle: session)
    }
    
    /// Get a specific certificate by ID
    func getCertificate(id: Data) -> Result<CertificateObject, PKCS11Error> {
        guard case .success(let certificates) = listCertificates() else {
            return .failure(.generalError(code: CKR_GENERAL_ERROR))
        }
        
        guard let certificate = certificates.first(where: { $0.id == id }) else {
            return .failure(.generalError(code: CKR_GENERAL_ERROR))
        }
        
        return .success(certificate)
    }
    
    // MARK: - Private Key Operations
    
    /// List all private keys on the token
    func listPrivateKeys() -> Result<[PrivateKeyObject], PKCS11Error> {
        guard let session = currentSession else {
            return .failure(.invalidSession)
        }
        
        return objectManager.findPrivateKeys(sessionHandle: session)
    }
    
    /// Get a specific private key by ID
    func getPrivateKey(id: Data) -> Result<PrivateKeyObject, PKCS11Error> {
        guard case .success(let keys) = listPrivateKeys() else {
            return .failure(.generalError(code: CKR_GENERAL_ERROR))
        }
        
        guard let key = keys.first(where: { $0.id == id }) else {
            return .failure(.generalError(code: CKR_GENERAL_ERROR))
        }
        
        return .success(key)
    }
    
    // MARK: - Cryptographic Operations
    
    /// Sign data with a private key
    func sign(data: Data, keyId: Data, mechanism: SignMechanism = .sha256WithRSA) -> Result<Data, PKCS11Error> {
        guard let session = currentSession else {
            return .failure(.invalidSession)
        }
        
        guard case .success(let privateKey) = getPrivateKey(id: keyId) else {
            return .failure(.generalError(code: CKR_GENERAL_ERROR))
        }
        
        return cryptoManager.sign(sessionHandle: session, privateKey: privateKey, data: data, mechanism: mechanism)
    }
    
    /// Sign a hash with a private key
    func signHash(hash: Data, keyId: Data, mechanism: SignMechanism = .rsaPKCS) -> Result<Data, PKCS11Error> {
        guard let session = currentSession else {
            return .failure(.invalidSession)
        }
        
        guard case .success(let privateKey) = getPrivateKey(id: keyId) else {
            return .failure(.generalError(code: CKR_GENERAL_ERROR))
        }
        
        return cryptoManager.signHash(sessionHandle: session, privateKey: privateKey, hash: hash, mechanism: mechanism)
    }
    
    /// Sign data with automatic hashing
    func signWithHash(data: Data, keyId: Data, hashAlgorithm: HashAlgorithm = .sha256) -> Result<Data, PKCS11Error> {
        guard let session = currentSession else {
            return .failure(.invalidSession)
        }
        
        guard case .success(let privateKey) = getPrivateKey(id: keyId) else {
            return .failure(.generalError(code: CKR_GENERAL_ERROR))
        }
        
        return cryptoManager.signWithHash(sessionHandle: session, privateKey: privateKey, data: data, hashAlgorithm: hashAlgorithm)
    }
    
    /// Decrypt data with a private key
    func decrypt(encryptedData: Data, keyId: Data, mechanism: DecryptMechanism = .rsaPKCS) -> Result<Data, PKCS11Error> {
        guard let session = currentSession else {
            return .failure(.invalidSession)
        }
        
        guard case .success(let privateKey) = getPrivateKey(id: keyId) else {
            return .failure(.generalError(code: CKR_GENERAL_ERROR))
        }
        
        return cryptoManager.decrypt(sessionHandle: session, privateKey: privateKey, encryptedData: encryptedData, mechanism: mechanism)
    }
    
    // MARK: - Convenience Methods
    
    /// Complete workflow: Initialize, open session, login
    func connect(pin: String) -> Result<TokenInfo, PKCS11Error> {
        // Initialize
        guard case .success(let tokenInfo) = initialize() else {
            return .failure(.initializationFailed(code: CKR_GENERAL_ERROR))
        }
        
        // Open session
        guard case .success = openSession() else {
            return .failure(.sessionOpenFailed(code: CKR_GENERAL_ERROR))
        }
        
        // Login
        guard case .success = login(pin: pin) else {
            _ = closeSession()
            return .failure(.loginFailed(code: CKR_PIN_INCORRECT))
        }
        
        print("✅ Connected to token: \(tokenInfo.label)")
        return .success(tokenInfo)
    }
    
    /// Complete workflow: Logout, close session, finalize
    func disconnect() {
        _ = logout()
        _ = closeSession()
        finalize()
        print("✅ Disconnected from token")
    }
    
    /// Get certificate and matching private key
    func getCertificateWithKey(certId: Data) -> Result<(CertificateObject, PrivateKeyObject), PKCS11Error> {
        guard case .success(let certificate) = getCertificate(id: certId) else {
            return .failure(.generalError(code: CKR_GENERAL_ERROR))
        }
        
        guard case .success(let privateKey) = getPrivateKey(id: certId) else {
            return .failure(.generalError(code: CKR_GENERAL_ERROR))
        }
        
        return .success((certificate, privateKey))
    }
}

// MARK: - Usage Example

/*
 
 // Example 1: Simple connection and certificate listing
 let service = PKCS11Service.shared
 
 if case .success(let tokenInfo) = service.connect(pin: "123456") {
     print("Connected to: \(tokenInfo.label)")
     
     if case .success(let certificates) = service.listCertificates() {
         for cert in certificates {
             print("Certificate: \(cert.label)")
             print("  Subject: \(cert.subjectString)")
             print("  Serial: \(cert.serialNumberString)")
         }
     }
     
     service.disconnect()
 }
 
 // Example 2: Sign data
 let service = PKCS11Service.shared
 
 if case .success = service.connect(pin: "123456") {
     let dataToSign = "Hello, PKCS#11!".data(using: .utf8)!
     let keyId = Data([0x01]) // Your key ID
     
     if case .success(let signature) = service.signWithHash(data: dataToSign, keyId: keyId) {
         print("Signature: \(signature.base64EncodedString())")
     }
     
     service.disconnect()
 }
 
 // Example 3: PDF signing workflow
 let service = PKCS11Service.shared
 
 if case .success = service.connect(pin: "123456") {
     // Get certificates
     if case .success(let certificates) = service.listCertificates(),
        let signingCert = certificates.first(where: { $0.label.contains("Signing") }) {
         
         // Sign PDF hash
         let pdfHash = Data(/* your PDF hash */)
         if case .success(let signature) = service.signHash(hash: pdfHash, keyId: signingCert.id) {
             print("PDF signed successfully")
             // Use signature in PDF
         }
     }
     
     service.disconnect()
 }
 
 */
