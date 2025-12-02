# PKCS#11 Native Library Implementation Guide

## Overview

This guide documents the implementation of native PKCS#11 library integration for iOS, replacing direct APDU commands with the `libtrustokenP11Lib_iOS_V3.1.a` library.

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Flutter Application                       │
└─────────────────────┬───────────────────────────────────────┘
                      │
                      ▼
┌─────────────────────────────────────────────────────────────┐
│                  PKCS11Service.swift                         │
│              (High-level API)                                │
└─────────────────────┬───────────────────────────────────────┘
                      │
        ┌─────────────┼─────────────┐
        ▼             ▼             ▼
┌──────────────┐ ┌──────────────┐ ┌──────────────┐
│ PKCS11Wrapper│ │ ObjectManager│ │ CryptoManager│
│   .swift     │ │   .swift     │ │   .swift     │
└──────┬───────┘ └──────┬───────┘ └──────┬───────┘
       │                │                │
       └────────────────┼────────────────┘
                        ▼
              ┌──────────────────┐
              │ PKCS11Native.h   │
              │  (C Interface)   │
              └─────────┬────────┘
                        ▼
              ┌──────────────────┐
              │ libtrusttoken    │
              │ P11Lib_iOS_V3.1.a│
              │ (Native Library) │
              └──────────────────┘
```

## Components

### 1. PKCS11Native.h
C header file defining PKCS#11 types, constants, and function declarations.

**Key Features:**
- Standard PKCS#11 types (CK_RV, CK_SLOT_ID, CK_SESSION_HANDLE, etc.)
- Return codes (CKR_OK, CKR_PIN_INCORRECT, etc.)
- Structures (CK_TOKEN_INFO, CK_ATTRIBUTE, CK_MECHANISM, etc.)
- Function declarations (C_Initialize, C_GetSlotList, C_OpenSession, etc.)

### 2. PKCS11Wrapper.swift
Low-level Swift wrapper for native PKCS#11 functions.

**Core Functions:**
- `initialize()` - Initialize the PKCS#11 library
- `finalize()` - Cleanup and finalize
- `getSlotList()` - Get available token slots
- `getTokenInfo()` - Get token information
- `openSession()` - Open a session with the token
- `closeSession()` - Close a session
- `login()` - Authenticate with PIN
- `logout()` - End authentication

### 3. PKCS11ObjectManager.swift
Object discovery and management (certificates, keys).

**Core Functions:**
- `findCertificates()` - Find all X.509 certificates
- `findPrivateKeys()` - Find all private keys
- `getCertificateAttributes()` - Extract certificate details
- `getPrivateKeyAttributes()` - Extract key details

### 4. PKCS11CryptoManager.swift
Cryptographic operations (signing, decryption).

**Core Functions:**
- `sign()` - Sign data with a private key
- `signHash()` - Sign a pre-computed hash
- `signWithHash()` - Sign data with automatic hashing
- `decrypt()` - Decrypt data with a private key

**Supported Mechanisms:**
- RSA PKCS#1 v1.5
- RSA-PSS
- ECDSA
- SHA-256 with RSA
- ECDSA with SHA-256

### 5. PKCS11Service.swift
High-level service combining all functionality.

**Core Functions:**
- `initialize()` - Setup and detect token
- `connect()` - Complete connection workflow
- `disconnect()` - Complete disconnection workflow
- `listCertificates()` - Get all certificates
- `listPrivateKeys()` - Get all private keys
- `sign()` - Sign data
- `decrypt()` - Decrypt data

### 6. PKCS11NativeTest.swift
Comprehensive test suite for all functionality.

## Setup Instructions

### Step 1: Add Library to Xcode Project

1. Copy `libtrustokenP11Lib_iOS_V3.1.a` to `gdm/ios/Runner/`
2. Open Xcode project: `gdm/ios/Runner.xcworkspace`
3. Add library to project:
   - Right-click on Runner folder
   - Select "Add Files to Runner"
   - Select `libtrustokenP11Lib_iOS_V3.1.a`
   - Check "Copy items if needed"

### Step 2: Configure Build Settings

1. Select Runner target
2. Go to "Build Settings"
3. Search for "Library Search Paths"
4. Add: `$(PROJECT_DIR)/Runner`
5. Search for "Other Linker Flags"
6. Add: `-ltrustokenP11Lib_iOS_V3.1`

### Step 3: Verify Bridging Header

Ensure `Runner-Bridging-Header.h` includes:
```objc
#import "GeneratedPluginRegistrant.h"
#import "PKCS11Native.h"
```

### Step 4: Build and Test

```bash
cd gdm
flutter build ios --debug
```

## Usage Examples

### Example 1: Basic Connection

```swift
let service = PKCS11Service.shared

// Connect to token
if case .success(let tokenInfo) = service.connect(pin: "123456") {
    print("Connected to: \(tokenInfo.label)")
    
    // Your operations here
    
    service.disconnect()
}
```

### Example 2: List Certificates

```swift
let service = PKCS11Service.shared

if case .success = service.connect(pin: "123456") {
    if case .success(let certificates) = service.listCertificates() {
        for cert in certificates {
            print("Certificate: \(cert.label)")
            print("  Subject: \(cert.subjectString)")
            print("  Issuer: \(cert.issuerString)")
            print("  Serial: \(cert.serialNumberString)")
            print("  DER Size: \(cert.derData.count) bytes")
        }
    }
    
    service.disconnect()
}
```

### Example 3: Sign Data

```swift
let service = PKCS11Service.shared

if case .success = service.connect(pin: "123456") {
    let dataToSign = "Hello, PKCS#11!".data(using: .utf8)!
    
    // Get first private key
    if case .success(let keys) = service.listPrivateKeys(),
       let firstKey = keys.first {
        
        // Sign with automatic hashing
        if case .success(let signature) = service.signWithHash(
            data: dataToSign,
            keyId: firstKey.id,
            hashAlgorithm: .sha256
        ) {
            print("Signature: \(signature.base64EncodedString())")
        }
    }
    
    service.disconnect()
}
```

### Example 4: PDF Signing Workflow

```swift
let service = PKCS11Service.shared

// Connect
guard case .success = service.connect(pin: "123456") else {
    print("Connection failed")
    return
}

// Get signing certificate
guard case .success(let certificates) = service.listCertificates(),
      let signingCert = certificates.first(where: { $0.label.contains("Signing") }) else {
    print("No signing certificate found")
    service.disconnect()
    return
}

// Compute PDF hash (SHA-256)
let pdfData = Data(/* your PDF data */)
let pdfHash = Data(SHA256.hash(data: pdfData))

// Sign the hash
if case .success(let signature) = service.signHash(
    hash: pdfHash,
    keyId: signingCert.id,
    mechanism: .rsaPKCS
) {
    print("PDF signed successfully")
    print("Signature length: \(signature.count) bytes")
    
    // Use signature in PDF
    // embedSignatureInPDF(signature: signature, certificate: signingCert.derData)
}

service.disconnect()
```

### Example 5: Error Handling

```swift
let service = PKCS11Service.shared

switch service.connect(pin: "123456") {
case .success(let tokenInfo):
    print("Connected: \(tokenInfo.label)")
    
    // Perform operations
    
    service.disconnect()
    
case .failure(let error):
    switch error {
    case .pinIncorrect:
        print("Incorrect PIN")
    case .pinLocked:
        print("PIN is locked")
    case .initializationFailed:
        print("Failed to initialize library")
    case .generalError(let code):
        print("Error: 0x\(String(format: "%08X", code))")
    default:
        print("Error: \(error.localizedDescription)")
    }
}
```

## Testing

### Run All Tests

```swift
// In your Swift code or test file
PKCS11NativeTest.runAllTests(pin: "123456")
```

### Run Individual Tests

```swift
// Test initialization
PKCS11NativeTest.testInitialization()

// Test slot detection
PKCS11NativeTest.testSlotList()

// Test session management
PKCS11NativeTest.testSession()

// Test authentication
PKCS11NativeTest.testAuthentication(pin: "123456")

// Test certificate discovery
PKCS11NativeTest.testFindCertificates(pin: "123456")

// Test private key discovery
PKCS11NativeTest.testFindPrivateKeys(pin: "123456")

// Test high-level service
PKCS11NativeTest.testService(pin: "123456")

// Test signing
let keyId = Data([0x01])
PKCS11NativeTest.testSigning(pin: "123456", keyId: keyId)
```

## Integration with Existing Code

### Replace APDU-based Certificate Discovery

**Before (APDU):**
```swift
CCIDTokenService.shared.performOperation(tokenID: tokenId, operation: "getCertificates", data: Data()) { result in
    // Handle result
}
```

**After (PKCS#11):**
```swift
let service = PKCS11Service.shared
if case .success = service.connect(pin: pin) {
    if case .success(let certificates) = service.listCertificates() {
        // Use certificates
    }
    service.disconnect()
}
```

### Replace APDU-based Signing

**Before (APDU):**
```swift
CCIDTokenService.shared.performOperation(tokenID: tokenId, operation: "sign", data: data) { result in
    // Handle result
}
```

**After (PKCS#11):**
```swift
let service = PKCS11Service.shared
if case .success = service.connect(pin: pin) {
    if case .success(let signature) = service.signWithHash(data: data, keyId: keyId) {
        // Use signature
    }
    service.disconnect()
}
```

## Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| 0x00000000 | CKR_OK | Success |
| 0x00000003 | CKR_SLOT_ID_INVALID | Invalid slot ID |
| 0x00000005 | CKR_GENERAL_ERROR | General error |
| 0x000000A0 | CKR_PIN_INCORRECT | Incorrect PIN |
| 0x000000A4 | CKR_PIN_LOCKED | PIN is locked |
| 0x000000B0 | CKR_SESSION_CLOSED | Session closed |
| 0x000000B3 | CKR_SESSION_HANDLE_INVALID | Invalid session |
| 0x000000E0 | CKR_TOKEN_NOT_PRESENT | Token not present |
| 0x00000101 | CKR_USER_NOT_LOGGED_IN | Not logged in |

## Best Practices

### 1. Always Initialize Before Use
```swift
let service = PKCS11Service.shared
guard case .success = service.initialize() else {
    print("Initialization failed")
    return
}
```

### 2. Always Cleanup After Use
```swift
defer {
    service.disconnect()
}
```

### 3. Handle Errors Gracefully
```swift
switch service.connect(pin: pin) {
case .success:
    // Continue
case .failure(let error):
    // Handle error
}
```

### 4. Use High-Level Service
Prefer `PKCS11Service` over direct wrapper calls for cleaner code.

### 5. Reuse Sessions
Open a session once and reuse it for multiple operations.

## Troubleshooting

### Library Not Found
- Verify library is in `gdm/ios/Runner/`
- Check "Library Search Paths" in Build Settings
- Ensure library is added to target

### Linking Errors
- Check "Other Linker Flags" includes `-ltrustokenP11Lib_iOS_V3.1`
- Verify library architecture matches target (arm64)

### Initialization Fails
- Check library is compatible with iOS version
- Verify library has correct permissions
- Check console for detailed error messages

### Token Not Detected
- Ensure token is connected
- Check USB/Lightning adapter is working
- Verify token is initialized

### PIN Errors
- Verify PIN is correct
- Check PIN length (min/max)
- Handle PIN locked state

## Next Steps

1. **Test Basic Functions**
   - Run initialization test
   - Test slot detection
   - Test session management

2. **Test Authentication**
   - Test login with correct PIN
   - Test login with incorrect PIN
   - Test logout

3. **Test Object Discovery**
   - Find certificates
   - Find private keys
   - Verify attributes

4. **Test Cryptographic Operations**
   - Sign test data
   - Verify signature format
   - Test different mechanisms

5. **Integration**
   - Replace APDU calls in existing code
   - Update WebSocket handlers
   - Update Flutter integration

## Files Created

1. `gdm/ios/Runner/PKCS11Native.h` - C header
2. `gdm/ios/Runner/PKCS11Wrapper.swift` - Low-level wrapper
3. `gdm/ios/Runner/PKCS11ObjectManager.swift` - Object management
4. `gdm/ios/Runner/PKCS11CryptoManager.swift` - Crypto operations
5. `gdm/ios/Runner/PKCS11Service.swift` - High-level service
6. `gdm/ios/Runner/PKCS11NativeTest.swift` - Test suite
7. `gdm/ios/Runner/Runner-Bridging-Header.h` - Updated bridging header

## Summary

The PKCS#11 native library implementation provides a clean, type-safe, and efficient way to interact with USB tokens on iOS. It replaces direct APDU commands with standard PKCS#11 API calls, making the code more maintainable and portable.

Key benefits:
- ✅ Standard PKCS#11 API
- ✅ Type-safe Swift interface
- ✅ Comprehensive error handling
- ✅ Easy to test and debug
- ✅ Better performance
- ✅ More maintainable code
