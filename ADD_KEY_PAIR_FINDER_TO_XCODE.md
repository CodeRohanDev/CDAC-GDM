# Add PKCS11KeyPairFinder to Xcode Project

## Quick Steps

### Option 1: Using Xcode GUI

1. Open Xcode:
   ```bash
   cd gdm/ios
   open Runner.xcworkspace
   ```

2. In Xcode Project Navigator:
   - Right-click on `Runner` folder
   - Select "Add Files to Runner..."
   - Navigate to: `gdm/ios/Runner/PKCS11KeyPairFinder.swift`
   - Make sure "Runner" target is checked
   - Click "Add"

3. Build:
   - Press `Cmd+B` or
   - Run `flutter build ios --release`

### Option 2: Using Command Line

```bash
# Add the file reference to the Xcode project
cd gdm/ios
# The file is already in the correct location, just needs to be added to project

# Then build
cd ..
flutter build ios --release
```

## What This File Does

`PKCS11KeyPairFinder.swift` finds:
1. **Certificates** on the token
2. **Private keys** that match each certificate (by CKA_ID)
3. **Key information**: type (RSA/ECC), size, handle

## Expected Output

When certificates are loaded, you should see:

```
📋 Strategy 1: Finding certificate-key pairs...
🔍 Starting PKCS#11 key pair enumeration...
✅ Found 1 slot(s)
🎯 Using slot ID: 0
✅ Session opened: 12345
✅ Logged in successfully
🔍 Searching for certificate objects...
✅ Found 3 certificate object(s)
  📇 Certificate: User Certificate
  🆔 ID: 01020304
  📄 Size: 2985 bytes
🔑 Looking for private key with ID: 01020304
✅ Found private key handle: 67890
  🔑 Key Type: RSA
  📏 Key Size: 2048 bits
  🏷️ Label: User Key
✅ Found matching private key (handle: 67890)
✅ Found 3 certificate-key pair(s)
  📜 Pair 1: User Certificate
    🔑 Key Type: RSA (2048 bits)
    🔐 Private Key: ✅ Found
```

## Key Features

### 1. Certificate-Key Matching
- Uses `CKA_ID` attribute to match certificates with private keys
- Each certificate has a unique ID that its private key shares

### 2. Key Type Detection
- Identifies RSA vs ECC keys
- Determines key size (2048, 3072, 4096 for RSA; 256, 384, 521 for ECC)

### 3. Private Key Handles
- Returns the PKCS#11 handle for each private key
- This handle is needed for signing operations

## Return Format

Each certificate-key pair includes:

```json
{
  "id": "<Data>",                    // CKA_ID (matches cert and key)
  "label": "User Certificate",       // Certificate label
  "certValue": "<base64>",           // Certificate data
  "size": 2985,                      // Certificate size
  "handle": 12345,                   // Certificate handle
  "privateKeyHandle": 67890,         // Private key handle (for signing!)
  "privateKeyId": "<Data>",          // Private key ID
  "keyType": "RSA",                  // RSA or ECC
  "keySize": 2048,                   // Key size in bits
  "canSign": true                    // Whether key can sign
}
```

## Why This Is Important

### Before (Certificate Only):
```
Certificate: sudhansh
Size: 2985 bytes
❌ No way to sign with this certificate
```

### After (Certificate + Private Key):
```
Certificate: sudhansh
Size: 2985 bytes
Private Key Handle: 67890
Key Type: RSA (2048 bits)
✅ Can sign using handle 67890
```

## Usage in Signing

When signing data:

```swift
// Get the private key handle from the certificate-key pair
let privateKeyHandle = pair["privateKeyHandle"] as! CK_OBJECT_HANDLE

// Use it for signing
C_SignInit(session, &mechanism, privateKeyHandle)
C_Sign(session, dataToSign, dataLength, signature, &signatureLength)
```

## Troubleshooting

### File Not Found in Xcode
- Make sure file is in `gdm/ios/Runner/` directory
- Check file permissions: `ls -la gdm/ios/Runner/PKCS11KeyPairFinder.swift`

### Build Errors
- Clean build: `flutter clean && flutter pub get`
- Rebuild: `flutter build ios --release`

### No Private Keys Found
- Check that token has private keys (not just certificates)
- Verify PIN is correct
- Check that CKA_ID matches between certificate and key

## Next Steps

After adding this file:
1. Build the app
2. Run on device with token
3. Load certificates
4. Check logs for private key handles
5. Use handles for signing operations
