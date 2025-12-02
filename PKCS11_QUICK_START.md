# PKCS#11 Native Library - Quick Start

## Setup (One-Time)

### 1. Add Library to Xcode
```bash
# Copy library to project
cp libtrustokenP11Lib_iOS_V3.1.a gdm/ios/Runner/

# Open Xcode
open gdm/ios/Runner.xcworkspace
```

In Xcode:
1. Right-click Runner → Add Files
2. Select `libtrustokenP11Lib_iOS_V3.1.a`
3. Check "Copy items if needed"

### 2. Configure Build Settings
1. Select Runner target → Build Settings
2. Library Search Paths: Add `$(PROJECT_DIR)/Runner`
3. Other Linker Flags: Add `-ltrustokenP11Lib_iOS_V3.1`

### 3. Build
```bash
cd gdm
flutter build ios --debug
```

## Basic Usage

### Initialize and Connect
```swift
let service = PKCS11Service.shared

// Connect with PIN
if case .success(let tokenInfo) = service.connect(pin: "123456") {
    print("Connected to: \(tokenInfo.label)")
    
    // Your operations here
    
    service.disconnect()
}
```

### List Certificates
```swift
if case .success(let certs) = service.listCertificates() {
    for cert in certs {
        print("\(cert.label): \(cert.subjectString)")
    }
}
```

### List Private Keys
```swift
if case .success(let keys) = service.listPrivateKeys() {
    for key in keys {
        print("\(key.label) (\(key.keyType.description))")
    }
}
```

### Sign Data
```swift
let data = "Hello".data(using: .utf8)!
let keyId = Data([0x01]) // Your key ID

if case .success(let sig) = service.signWithHash(data: data, keyId: keyId) {
    print("Signature: \(sig.base64EncodedString())")
}
```

### Sign PDF Hash
```swift
let pdfHash = Data(SHA256.hash(data: pdfData))

if case .success(let sig) = service.signHash(hash: pdfHash, keyId: keyId) {
    print("PDF signed!")
}
```

## Testing

### Run All Tests
```swift
PKCS11NativeTest.runAllTests(pin: "123456")
```

### Run Individual Test
```swift
PKCS11NativeTest.testInitialization()
PKCS11NativeTest.testSlotList()
PKCS11NativeTest.testFindCertificates(pin: "123456")
```

## Common Patterns

### Safe Connection Pattern
```swift
let service = PKCS11Service.shared

guard case .success = service.connect(pin: pin) else {
    print("Connection failed")
    return
}

defer {
    service.disconnect()
}

// Your operations here
```

### Error Handling Pattern
```swift
switch service.connect(pin: pin) {
case .success(let info):
    print("Connected: \(info.label)")
case .failure(.pinIncorrect):
    print("Wrong PIN")
case .failure(.pinLocked):
    print("PIN locked")
case .failure(let error):
    print("Error: \(error.localizedDescription)")
}
```

### Certificate + Key Pattern
```swift
if case .success(let (cert, key)) = service.getCertificateWithKey(certId: id) {
    print("Certificate: \(cert.label)")
    print("Key: \(key.label)")
}
```

## API Reference

### PKCS11Service Methods

| Method | Description |
|--------|-------------|
| `initialize()` | Initialize library and detect token |
| `connect(pin:)` | Complete connection workflow |
| `disconnect()` | Complete disconnection workflow |
| `openSession()` | Open session |
| `closeSession()` | Close session |
| `login(pin:)` | Authenticate |
| `logout()` | End authentication |
| `listCertificates()` | Get all certificates |
| `listPrivateKeys()` | Get all private keys |
| `getCertificate(id:)` | Get specific certificate |
| `getPrivateKey(id:)` | Get specific private key |
| `sign(data:keyId:mechanism:)` | Sign data |
| `signHash(hash:keyId:mechanism:)` | Sign hash |
| `signWithHash(data:keyId:hashAlgorithm:)` | Sign with auto-hash |
| `decrypt(encryptedData:keyId:mechanism:)` | Decrypt data |

### Sign Mechanisms

- `.rsaPKCS` - RSA PKCS#1 v1.5
- `.rsaPSS` - RSA-PSS
- `.ecdsa` - ECDSA
- `.sha256WithRSA` - SHA-256 with RSA
- `.ecdsaSHA256` - ECDSA with SHA-256

### Hash Algorithms

- `.sha256` - SHA-256
- `.sha384` - SHA-384
- `.sha512` - SHA-512

## Error Codes

| Error | Description |
|-------|-------------|
| `.notInitialized` | Library not initialized |
| `.pinIncorrect` | Wrong PIN |
| `.pinLocked` | PIN locked |
| `.invalidSession` | Invalid session |
| `.generalError(code)` | General error with code |

## Troubleshooting

### Library Not Found
```
Check: Library Search Paths = $(PROJECT_DIR)/Runner
Check: Other Linker Flags = -ltrustokenP11Lib_iOS_V3.1
```

### Initialization Fails
```swift
// Check library info
if case .success(let info) = PKCS11Wrapper.shared.getInfo() {
    print("Library: \(info.libraryDescription)")
}
```

### No Slots Found
```swift
// Check slots
if case .success(let slots) = PKCS11Wrapper.shared.getSlotList() {
    print("Slots: \(slots)")
}
```

### PIN Error
```swift
// Check token info for PIN requirements
if case .success(let info) = service.initialize() {
    print("PIN length: \(info.minPinLen)-\(info.maxPinLen)")
}
```

## Migration from APDU

### Before (APDU)
```swift
CCIDTokenService.shared.performOperation(
    tokenID: tokenId,
    operation: "getCertificates",
    data: Data()
) { result in
    // Handle result
}
```

### After (PKCS#11)
```swift
let service = PKCS11Service.shared
if case .success = service.connect(pin: pin) {
    if case .success(let certs) = service.listCertificates() {
        // Use certificates
    }
    service.disconnect()
}
```

## Files

- `PKCS11Native.h` - C header
- `PKCS11Wrapper.swift` - Low-level wrapper
- `PKCS11ObjectManager.swift` - Object management
- `PKCS11CryptoManager.swift` - Crypto operations
- `PKCS11Service.swift` - High-level service
- `PKCS11NativeTest.swift` - Test suite

## Next Steps

1. ✅ Add library to Xcode
2. ✅ Configure build settings
3. ✅ Build project
4. ⬜ Run tests
5. ⬜ Integrate with existing code
6. ⬜ Test with real token

## Support

See `PKCS11_NATIVE_IMPLEMENTATION_GUIDE.md` for detailed documentation.
