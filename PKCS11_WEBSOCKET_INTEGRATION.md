# PKCS#11 WebSocket Integration Guide

## Overview

This guide shows how to integrate the PKCS#11 native library with the existing WebSocket-based GDM architecture.

## Architecture

```
Flutter App (thirdpartyapp)
    ↓ WebSocket
GDM App (WebSocketServer)
    ↓
PKCS11Service
    ↓
libtrustokenP11Lib
    ↓
USB Token
```

## WebSocket Message Format

### Request Format
```json
{
  "type": "request",
  "action": "getCertificates" | "sign" | "decrypt" | "verifyPIN",
  "data": {
    "pin": "123456",
    "hash": "base64-encoded-hash",
    "keyId": "base64-encoded-key-id",
    "mechanism": "RSA_PKCS" | "SHA256_RSA" | "ECDSA"
  }
}
```

### Response Format
```json
{
  "type": "response",
  "success": true,
  "data": {
    // Response data
  },
  "error": {
    "code": "PIN_INCORRECT",
    "message": "Incorrect PIN"
  }
}
```

## Implementation

### 1. Create PKCS11WebSocketHandler.swift

```swift
//
//  PKCS11WebSocketHandler.swift
//  Runner
//
//  WebSocket handler for PKCS#11 operations
//

import Foundation

@available(iOS 16.0, *)
class PKCS11WebSocketHandler {
    
    private let service = PKCS11Service.shared
    private var isConnected = false
    private var currentPin: String?
    
    // MARK: - Message Handling
    
    func handleMessage(_ message: [String: Any], completion: @escaping ([String: Any]) -> Void) {
        guard let action = message["action"] as? String else {
            completion(errorResponse(code: "INVALID_REQUEST", message: "Missing action"))
            return
        }
        
        let data = message["data"] as? [String: Any] ?? [:]
        
        switch action {
        case "initialize":
            handleInitialize(data: data, completion: completion)
        case "connect":
            handleConnect(data: data, completion: completion)
        case "disconnect":
            handleDisconnect(completion: completion)
        case "getCertificates":
            handleGetCertificates(completion: completion)
        case "getPrivateKeys":
            handleGetPrivateKeys(completion: completion)
        case "sign":
            handleSign(data: data, completion: completion)
        case "signHash":
            handleSignHash(data: data, completion: completion)
        case "decrypt":
            handleDecrypt(data: data, completion: completion)
        case "verifyPIN":
            handleVerifyPIN(data: data, completion: completion)
        default:
            completion(errorResponse(code: "UNKNOWN_ACTION", message: "Unknown action: \(action)"))
        }
    }
    
    // MARK: - Action Handlers
    
    private func handleInitialize(data: [String: Any], completion: @escaping ([String: Any]) -> Void) {
        switch service.initialize() {
        case .success(let tokenInfo):
            completion(successResponse(data: [
                "label": tokenInfo.label,
                "manufacturer": tokenInfo.manufacturerID,
                "model": tokenInfo.model,
                "serialNumber": tokenInfo.serialNumber,
                "minPinLen": tokenInfo.minPinLen,
                "maxPinLen": tokenInfo.maxPinLen
            ]))
        case .failure(let error):
            completion(errorResponse(from: error))
        }
    }
    
    private func handleConnect(data: [String: Any], completion: @escaping ([String: Any]) -> Void) {
        guard let pin = data["pin"] as? String else {
            completion(errorResponse(code: "MISSING_PIN", message: "PIN is required"))
            return
        }
        
        switch service.connect(pin: pin) {
        case .success(let tokenInfo):
            isConnected = true
            currentPin = pin
            completion(successResponse(data: [
                "connected": true,
                "tokenInfo": [
                    "label": tokenInfo.label,
                    "model": tokenInfo.model,
                    "serialNumber": tokenInfo.serialNumber
                ]
            ]))
        case .failure(let error):
            completion(errorResponse(from: error))
        }
    }
    
    private func handleDisconnect(completion: @escaping ([String: Any]) -> Void) {
        service.disconnect()
        isConnected = false
        currentPin = nil
        completion(successResponse(data: ["disconnected": true]))
    }
    
    private func handleGetCertificates(completion: @escaping ([String: Any]) -> Void) {
        guard isConnected else {
            completion(errorResponse(code: "NOT_CONNECTED", message: "Not connected to token"))
            return
        }
        
        switch service.listCertificates() {
        case .success(let certificates):
            let certsData = certificates.map { cert -> [String: Any] in
                return [
                    "id": cert.id.base64EncodedString(),
                    "label": cert.label,
                    "subject": cert.subjectString,
                    "issuer": cert.issuerString,
                    "serialNumber": cert.serialNumberString,
                    "derData": cert.derData.base64EncodedString()
                ]
            }
            completion(successResponse(data: ["certificates": certsData]))
        case .failure(let error):
            completion(errorResponse(from: error))
        }
    }
    
    private func handleGetPrivateKeys(completion: @escaping ([String: Any]) -> Void) {
        guard isConnected else {
            completion(errorResponse(code: "NOT_CONNECTED", message: "Not connected to token"))
            return
        }
        
        switch service.listPrivateKeys() {
        case .success(let keys):
            let keysData = keys.map { key -> [String: Any] in
                return [
                    "id": key.id.base64EncodedString(),
                    "label": key.label,
                    "keyType": key.keyType.description
                ]
            }
            completion(successResponse(data: ["privateKeys": keysData]))
        case .failure(let error):
            completion(errorResponse(from: error))
        }
    }
    
    private func handleSign(data: [String: Any], completion: @escaping ([String: Any]) -> Void) {
        guard isConnected else {
            completion(errorResponse(code: "NOT_CONNECTED", message: "Not connected to token"))
            return
        }
        
        guard let dataToSignBase64 = data["data"] as? String,
              let dataToSign = Data(base64Encoded: dataToSignBase64),
              let keyIdBase64 = data["keyId"] as? String,
              let keyId = Data(base64Encoded: keyIdBase64) else {
            completion(errorResponse(code: "INVALID_DATA", message: "Invalid data or keyId"))
            return
        }
        
        let hashAlgorithm: HashAlgorithm = {
            if let algo = data["hashAlgorithm"] as? String {
                switch algo {
                case "SHA256": return .sha256
                case "SHA384": return .sha384
                case "SHA512": return .sha512
                default: return .sha256
                }
            }
            return .sha256
        }()
        
        switch service.signWithHash(data: dataToSign, keyId: keyId, hashAlgorithm: hashAlgorithm) {
        case .success(let signature):
            completion(successResponse(data: [
                "signature": signature.base64EncodedString()
            ]))
        case .failure(let error):
            completion(errorResponse(from: error))
        }
    }
    
    private func handleSignHash(data: [String: Any], completion: @escaping ([String: Any]) -> Void) {
        guard isConnected else {
            completion(errorResponse(code: "NOT_CONNECTED", message: "Not connected to token"))
            return
        }
        
        guard let hashBase64 = data["hash"] as? String,
              let hash = Data(base64Encoded: hashBase64),
              let keyIdBase64 = data["keyId"] as? String,
              let keyId = Data(base64Encoded: keyIdBase64) else {
            completion(errorResponse(code: "INVALID_DATA", message: "Invalid hash or keyId"))
            return
        }
        
        let mechanism: SignMechanism = {
            if let mech = data["mechanism"] as? String {
                switch mech {
                case "RSA_PKCS": return .rsaPKCS
                case "RSA_PSS": return .rsaPSS
                case "ECDSA": return .ecdsa
                case "SHA256_RSA": return .sha256WithRSA
                case "ECDSA_SHA256": return .ecdsaSHA256
                default: return .rsaPKCS
                }
            }
            return .rsaPKCS
        }()
        
        switch service.signHash(hash: hash, keyId: keyId, mechanism: mechanism) {
        case .success(let signature):
            completion(successResponse(data: [
                "signature": signature.base64EncodedString()
            ]))
        case .failure(let error):
            completion(errorResponse(from: error))
        }
    }
    
    private func handleDecrypt(data: [String: Any], completion: @escaping ([String: Any]) -> Void) {
        guard isConnected else {
            completion(errorResponse(code: "NOT_CONNECTED", message: "Not connected to token"))
            return
        }
        
        guard let encryptedDataBase64 = data["encryptedData"] as? String,
              let encryptedData = Data(base64Encoded: encryptedDataBase64),
              let keyIdBase64 = data["keyId"] as? String,
              let keyId = Data(base64Encoded: keyIdBase64) else {
            completion(errorResponse(code: "INVALID_DATA", message: "Invalid encryptedData or keyId"))
            return
        }
        
        let mechanism: DecryptMechanism = {
            if let mech = data["mechanism"] as? String {
                switch mech {
                case "RSA_PKCS": return .rsaPKCS
                case "RSA_OAEP": return .rsaOAEP
                default: return .rsaPKCS
                }
            }
            return .rsaPKCS
        }()
        
        switch service.decrypt(encryptedData: encryptedData, keyId: keyId, mechanism: mechanism) {
        case .success(let decryptedData):
            completion(successResponse(data: [
                "decryptedData": decryptedData.base64EncodedString()
            ]))
        case .failure(let error):
            completion(errorResponse(from: error))
        }
    }
    
    private func handleVerifyPIN(data: [String: Any], completion: @escaping ([String: Any]) -> Void) {
        guard let pin = data["pin"] as? String else {
            completion(errorResponse(code: "MISSING_PIN", message: "PIN is required"))
            return
        }
        
        // Temporarily connect to verify PIN
        switch service.connect(pin: pin) {
        case .success:
            service.disconnect()
            completion(successResponse(data: ["valid": true]))
        case .failure(.pinIncorrect):
            completion(successResponse(data: ["valid": false]))
        case .failure(let error):
            completion(errorResponse(from: error))
        }
    }
    
    // MARK: - Response Helpers
    
    private func successResponse(data: [String: Any]) -> [String: Any] {
        return [
            "type": "response",
            "success": true,
            "data": data
        ]
    }
    
    private func errorResponse(code: String, message: String) -> [String: Any] {
        return [
            "type": "response",
            "success": false,
            "error": [
                "code": code,
                "message": message
            ]
        ]
    }
    
    private func errorResponse(from error: PKCS11Error) -> [String: Any] {
        let code: String
        let message = error.localizedDescription
        
        switch error {
        case .notInitialized:
            code = "NOT_INITIALIZED"
        case .pinIncorrect:
            code = "PIN_INCORRECT"
        case .pinLocked:
            code = "PIN_LOCKED"
        case .invalidSession:
            code = "INVALID_SESSION"
        case .initializationFailed:
            code = "INITIALIZATION_FAILED"
        case .loginFailed:
            code = "LOGIN_FAILED"
        default:
            code = "GENERAL_ERROR"
        }
        
        return errorResponse(code: code, message: message)
    }
}
```

### 2. Update WebSocketHandler.swift

```swift
// Add to existing WebSocketHandler.swift

@available(iOS 16.0, *)
extension WebSocketHandler {
    
    private func handlePKCS11Message(_ message: [String: Any]) {
        let handler = PKCS11WebSocketHandler()
        
        handler.handleMessage(message) { [weak self] response in
            self?.sendResponse(response)
        }
    }
    
    // Update existing handleMessage method
    func handleMessage(_ text: String) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            sendError("Invalid JSON")
            return
        }
        
        // Check if this is a PKCS#11 message
        if let type = json["type"] as? String, type == "pkcs11" {
            handlePKCS11Message(json)
            return
        }
        
        // Handle other message types...
    }
}
```

### 3. Flutter Integration

```dart
// In thirdpartyapp/lib/services/pkcs11_token_service.dart

class PKCS11TokenService {
  final WebSocketTokenService _wsService;
  
  PKCS11TokenService(this._wsService);
  
  // Initialize token
  Future<TokenInfo> initialize() async {
    final response = await _wsService.sendRequest({
      'type': 'pkcs11',
      'action': 'initialize',
      'data': {}
    });
    
    if (response['success'] == true) {
      return TokenInfo.fromJson(response['data']);
    } else {
      throw Exception(response['error']['message']);
    }
  }
  
  // Connect with PIN
  Future<void> connect(String pin) async {
    final response = await _wsService.sendRequest({
      'type': 'pkcs11',
      'action': 'connect',
      'data': {'pin': pin}
    });
    
    if (response['success'] != true) {
      throw Exception(response['error']['message']);
    }
  }
  
  // Get certificates
  Future<List<CertificateInfo>> getCertificates() async {
    final response = await _wsService.sendRequest({
      'type': 'pkcs11',
      'action': 'getCertificates',
      'data': {}
    });
    
    if (response['success'] == true) {
      final certs = response['data']['certificates'] as List;
      return certs.map((c) => CertificateInfo.fromJson(c)).toList();
    } else {
      throw Exception(response['error']['message']);
    }
  }
  
  // Sign hash
  Future<String> signHash(String hash, String keyId, {String mechanism = 'RSA_PKCS'}) async {
    final response = await _wsService.sendRequest({
      'type': 'pkcs11',
      'action': 'signHash',
      'data': {
        'hash': hash,
        'keyId': keyId,
        'mechanism': mechanism
      }
    });
    
    if (response['success'] == true) {
      return response['data']['signature'];
    } else {
      throw Exception(response['error']['message']);
    }
  }
  
  // Verify PIN
  Future<bool> verifyPIN(String pin) async {
    final response = await _wsService.sendRequest({
      'type': 'pkcs11',
      'action': 'verifyPIN',
      'data': {'pin': pin}
    });
    
    if (response['success'] == true) {
      return response['data']['valid'] == true;
    } else {
      throw Exception(response['error']['message']);
    }
  }
  
  // Disconnect
  Future<void> disconnect() async {
    await _wsService.sendRequest({
      'type': 'pkcs11',
      'action': 'disconnect',
      'data': {}
    });
  }
}
```

## Usage Example

### Complete PDF Signing Workflow

```dart
// In Flutter app
class PDFSigningService {
  final PKCS11TokenService _tokenService;
  
  Future<void> signPDF(File pdfFile, String pin) async {
    try {
      // 1. Initialize token
      final tokenInfo = await _tokenService.initialize();
      print('Token: ${tokenInfo.label}');
      
      // 2. Connect with PIN
      await _tokenService.connect(pin);
      
      // 3. Get certificates
      final certificates = await _tokenService.getCertificates();
      final signingCert = certificates.firstWhere(
        (c) => c.label.contains('Signing'),
        orElse: () => certificates.first
      );
      
      // 4. Compute PDF hash
      final pdfBytes = await pdfFile.readAsBytes();
      final hash = sha256.convert(pdfBytes);
      final hashBase64 = base64Encode(hash.bytes);
      
      // 5. Sign hash
      final signature = await _tokenService.signHash(
        hashBase64,
        signingCert.id,
        mechanism: 'RSA_PKCS'
      );
      
      // 6. Embed signature in PDF
      final signedPDF = embedSignature(pdfBytes, signature, signingCert.derData);
      
      // 7. Save signed PDF
      await File('signed.pdf').writeAsBytes(signedPDF);
      
      // 8. Disconnect
      await _tokenService.disconnect();
      
      print('PDF signed successfully!');
      
    } catch (e) {
      print('Error: $e');
      await _tokenService.disconnect();
      rethrow;
    }
  }
}
```

## Error Handling

### Swift Side
```swift
// In PKCS11WebSocketHandler
private func errorResponse(from error: PKCS11Error) -> [String: Any] {
    let code: String
    let message = error.localizedDescription
    
    switch error {
    case .notInitialized:
        code = "NOT_INITIALIZED"
    case .pinIncorrect:
        code = "PIN_INCORRECT"
    case .pinLocked:
        code = "PIN_LOCKED"
    case .invalidSession:
        code = "INVALID_SESSION"
    default:
        code = "GENERAL_ERROR"
    }
    
    return errorResponse(code: code, message: message)
}
```

### Flutter Side
```dart
try {
  await tokenService.connect(pin);
} catch (e) {
  if (e.toString().contains('PIN_INCORRECT')) {
    showDialog('Incorrect PIN');
  } else if (e.toString().contains('PIN_LOCKED')) {
    showDialog('PIN is locked');
  } else {
    showDialog('Connection failed: $e');
  }
}
```

## Testing

### Test WebSocket Handler
```swift
// In test file
func testPKCS11WebSocketHandler() {
    let handler = PKCS11WebSocketHandler()
    
    // Test initialize
    handler.handleMessage([
        "action": "initialize",
        "data": [:]
    ]) { response in
        print("Initialize response: \(response)")
    }
    
    // Test connect
    handler.handleMessage([
        "action": "connect",
        "data": ["pin": "123456"]
    ]) { response in
        print("Connect response: \(response)")
    }
    
    // Test get certificates
    handler.handleMessage([
        "action": "getCertificates",
        "data": [:]
    ]) { response in
        print("Certificates response: \(response)")
    }
}
```

### Test Flutter Service
```dart
void main() async {
  final wsService = WebSocketTokenService();
  await wsService.connect('ws://localhost:8080');
  
  final pkcs11Service = PKCS11TokenService(wsService);
  
  // Test initialize
  final tokenInfo = await pkcs11Service.initialize();
  print('Token: ${tokenInfo.label}');
  
  // Test connect
  await pkcs11Service.connect('123456');
  print('Connected');
  
  // Test get certificates
  final certs = await pkcs11Service.getCertificates();
  print('Found ${certs.length} certificates');
  
  // Test disconnect
  await pkcs11Service.disconnect();
  print('Disconnected');
}
```

## Migration Checklist

- [ ] Create PKCS11WebSocketHandler.swift
- [ ] Update WebSocketHandler.swift
- [ ] Create PKCS11TokenService.dart
- [ ] Update PDF signing service
- [ ] Update certificate selection screen
- [ ] Test initialize
- [ ] Test connect
- [ ] Test get certificates
- [ ] Test signing
- [ ] Test error handling
- [ ] Remove old APDU code
- [ ] Update documentation

## Summary

The PKCS#11 WebSocket integration provides a clean, type-safe interface between Flutter and the native PKCS#11 library. The architecture maintains the existing WebSocket communication pattern while replacing APDU commands with standard PKCS#11 operations.

Key benefits:
- ✅ Maintains existing WebSocket architecture
- ✅ Clean separation of concerns
- ✅ Type-safe error handling
- ✅ Easy to test
- ✅ Standard PKCS#11 operations
