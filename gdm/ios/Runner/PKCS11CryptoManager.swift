//
//  PKCS11CryptoManager.swift
//  Runner
//
//  Cryptographic operations for PKCS#11
//

import Foundation
import CryptoKit

/// Manager for PKCS#11 cryptographic operations
@available(iOS 16.0, *)
class PKCS11CryptoManager {
    
    // MARK: - Signing Operations
    
    /// Sign data using a private key
    func sign(sessionHandle: CK_SESSION_HANDLE, 
              privateKey: PrivateKeyObject, 
              data: Data, 
              mechanism: SignMechanism = .sha256WithRSA) -> Result<Data, PKCS11Error> {
        
        print("✍️ Signing data with \(privateKey.label)...")
        print("   Mechanism: \(mechanism.description)")
        print("   Data size: \(data.count) bytes")
        
        // Prepare mechanism
        var ckMechanism = CK_MECHANISM(
            mechanism: mechanism.rawValue,
            pParameter: nil,
            ulParameterLen: 0
        )
        
        // Initialize signing operation
        var rv = C_SignInit(sessionHandle, &ckMechanism, privateKey.handle)
        guard rv == CKR_OK else {
            print("❌ C_SignInit failed: 0x\(String(format: "%08X", rv))")
            return .failure(.generalError(code: rv))
        }
        
        // Get signature length
        var signatureLen: CK_ULONG = 0
        var dataBytes = [CK_BYTE](data)
        rv = C_Sign(sessionHandle, &dataBytes, CK_ULONG(dataBytes.count), nil, &signatureLen)
        guard rv == CKR_OK else {
            print("❌ C_Sign (get length) failed: 0x\(String(format: "%08X", rv))")
            return .failure(.generalError(code: rv))
        }
        
        // Perform signing
        var signatureBuffer = [CK_BYTE](repeating: 0, count: Int(signatureLen))
        rv = C_Sign(sessionHandle, &dataBytes, CK_ULONG(dataBytes.count), &signatureBuffer, &signatureLen)
        guard rv == CKR_OK else {
            print("❌ C_Sign failed: 0x\(String(format: "%08X", rv))")
            return .failure(.generalError(code: rv))
        }
        
        let signature = Data(signatureBuffer.prefix(Int(signatureLen)))
        print("✅ Signature created: \(signature.count) bytes")
        
        return .success(signature)
    }
    
    /// Sign a hash (pre-computed digest)
    func signHash(sessionHandle: CK_SESSION_HANDLE,
                  privateKey: PrivateKeyObject,
                  hash: Data,
                  mechanism: SignMechanism = .rsaPKCS) -> Result<Data, PKCS11Error> {
        
        print("✍️ Signing hash with \(privateKey.label)...")
        print("   Mechanism: \(mechanism.description)")
        print("   Hash size: \(hash.count) bytes")
        
        return sign(sessionHandle: sessionHandle, privateKey: privateKey, data: hash, mechanism: mechanism)
    }
    
    /// Sign data with automatic hashing
    func signWithHash(sessionHandle: CK_SESSION_HANDLE,
                      privateKey: PrivateKeyObject,
                      data: Data,
                      hashAlgorithm: HashAlgorithm = .sha256) -> Result<Data, PKCS11Error> {
        
        print("✍️ Signing data with automatic hashing...")
        print("   Hash algorithm: \(hashAlgorithm.description)")
        
        // Compute hash
        let hash: Data
        switch hashAlgorithm {
        case .sha256:
            hash = Data(SHA256.hash(data: data))
        case .sha384:
            hash = Data(SHA384.hash(data: data))
        case .sha512:
            hash = Data(SHA512.hash(data: data))
        }
        
        print("   Hash: \(hash.map { String(format: "%02x", $0) }.prefix(16).joined())...")
        
        // Determine mechanism based on key type and hash
        let mechanism: SignMechanism
        switch (privateKey.keyType, hashAlgorithm) {
        case (.rsa, .sha256):
            mechanism = .sha256WithRSA
        case (.ecc, .sha256):
            mechanism = .ecdsaSHA256
        default:
            mechanism = .rsaPKCS
        }
        
        return signHash(sessionHandle: sessionHandle, privateKey: privateKey, hash: hash, mechanism: mechanism)
    }
    
    // MARK: - Decryption Operations
    
    /// Decrypt data using a private key
    func decrypt(sessionHandle: CK_SESSION_HANDLE,
                 privateKey: PrivateKeyObject,
                 encryptedData: Data,
                 mechanism: DecryptMechanism = .rsaPKCS) -> Result<Data, PKCS11Error> {
        
        print("🔓 Decrypting data with \(privateKey.label)...")
        print("   Mechanism: \(mechanism.description)")
        print("   Encrypted data size: \(encryptedData.count) bytes")
        
        // Prepare mechanism
        var ckMechanism = CK_MECHANISM(
            mechanism: mechanism.rawValue,
            pParameter: nil,
            ulParameterLen: 0
        )
        
        // Initialize decryption operation
        var rv = C_DecryptInit(sessionHandle, &ckMechanism, privateKey.handle)
        guard rv == CKR_OK else {
            print("❌ C_DecryptInit failed: 0x\(String(format: "%08X", rv))")
            return .failure(.generalError(code: rv))
        }
        
        // Get decrypted data length
        var decryptedLen: CK_ULONG = 0
        var encryptedBytes = [CK_BYTE](encryptedData)
        rv = C_Decrypt(sessionHandle, &encryptedBytes, CK_ULONG(encryptedBytes.count), nil, &decryptedLen)
        guard rv == CKR_OK else {
            print("❌ C_Decrypt (get length) failed: 0x\(String(format: "%08X", rv))")
            return .failure(.generalError(code: rv))
        }
        
        // Perform decryption
        var decryptedBuffer = [CK_BYTE](repeating: 0, count: Int(decryptedLen))
        rv = C_Decrypt(sessionHandle, &encryptedBytes, CK_ULONG(encryptedBytes.count), &decryptedBuffer, &decryptedLen)
        guard rv == CKR_OK else {
            print("❌ C_Decrypt failed: 0x\(String(format: "%08X", rv))")
            return .failure(.generalError(code: rv))
        }
        
        let decryptedData = Data(decryptedBuffer.prefix(Int(decryptedLen)))
        print("✅ Data decrypted: \(decryptedData.count) bytes")
        
        return .success(decryptedData)
    }
}

// MARK: - Mechanism Enums

enum SignMechanism {
    case rsaPKCS
    case rsaPSS
    case ecdsa
    case sha256WithRSA
    case ecdsaSHA256
    
    var rawValue: CK_ULONG {
        switch self {
        case .rsaPKCS: return CKM_RSA_PKCS
        case .rsaPSS: return 0x0000000D // CKM_RSA_PKCS_PSS
        case .ecdsa: return CKM_ECDSA
        case .sha256WithRSA: return CKM_SHA256_RSA_PKCS
        case .ecdsaSHA256: return CKM_ECDSA_SHA256
        }
    }
    
    var description: String {
        switch self {
        case .rsaPKCS: return "RSA PKCS#1 v1.5"
        case .rsaPSS: return "RSA-PSS"
        case .ecdsa: return "ECDSA"
        case .sha256WithRSA: return "SHA-256 with RSA"
        case .ecdsaSHA256: return "ECDSA with SHA-256"
        }
    }
}

enum DecryptMechanism {
    case rsaPKCS
    case rsaOAEP
    
    var rawValue: CK_ULONG {
        switch self {
        case .rsaPKCS: return CKM_RSA_PKCS
        case .rsaOAEP: return 0x00000009 // CKM_RSA_PKCS_OAEP
        }
    }
    
    var description: String {
        switch self {
        case .rsaPKCS: return "RSA PKCS#1 v1.5"
        case .rsaOAEP: return "RSA-OAEP"
        }
    }
}

enum HashAlgorithm {
    case sha256
    case sha384
    case sha512
    
    var description: String {
        switch self {
        case .sha256: return "SHA-256"
        case .sha384: return "SHA-384"
        case .sha512: return "SHA-512"
        }
    }
}
