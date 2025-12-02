# Quick Guide: Add PKCS11KeyPairFinder to Xcode

## Current Status
❌ **PKCS11KeyPairFinder.swift is NOT in the Xcode project**

This is why you're seeing:
```
Certificate Handle: N/A
Private Key Handle: N/A
Key Type: Unknown (0 bits)
```

The app is falling back to APDU method which doesn't provide PKCS#11 handles.

## Quick Fix (2 minutes)

### Option 1: Using Xcode (Recommended)

1. **Open Xcode:**
   ```bash
   cd gdm/ios
   open Runner.xcworkspace
   ```

2. **Add the file:**
   - In Project Navigator (left sidebar), find the `Runner` folder
   - Right-click on `Runner` → **"Add Files to Runner..."**
   - Navigate to: `gdm/ios/Runner/PKCS11KeyPairFinder.swift`
   - ✅ Make sure **"Runner" target is checked**
   - Click **"Add"**

3. **Build:**
   ```bash
   cd ../..
   flutter build ios --release
   ```

4. **Run:**
   ```bash
   flutter run --release
   ```

### Option 2: Command Line (Alternative)

If you can't use Xcode GUI, the file is already in the correct location. Just rebuild:

```bash
cd gdm
flutter clean
flutter pub get
flutter build ios --release
flutter run --release
```

## What Will Change

### Before (Current - APDU Method):
```
📜 Pair 1: Certificate 6F08 (Direct)
   ℹ️ APDU data - No PKCS#11 handles available
   
📜 Certificate
   File ID:     6F08
   Size:        4096 bytes
   
⚠️ APDU Method Used
   PKCS#11 key pair finder not available.
```

### After (With PKCS11KeyPairFinder):
```
📜 Pair 1: User Certificate
   🔑 Key Type: RSA (2048 bits)
   🔐 Private Key: ✅ Found
   
📜 Certificate
   Handle:      12345
   File ID:     6F08
   Size:        2985 bytes
   ID:          01 02 03 04
   
🔐 Private Key
   Handle:      67890        ← YOU NEED THIS!
   Type:        RSA
   Size:        2048 bits
   Can Sign:    ✅ Yes
```

## Verify It's Working

After adding the file and rebuilding, check the logs:

### Success Indicators:
```
📋 Strategy 1: Finding certificate-key pairs...
🔍 Starting PKCS#11 key pair enumeration...
✅ Found 1 slot(s)
✅ Session opened: 12345
✅ Logged in successfully
🔍 Searching for certificate objects...
✅ Found 3 certificate object(s)
🔑 Looking for private key with ID: 01020304
✅ Found private key handle: 67890
✅ Found 3 certificate-key pair(s)
```

### Failure Indicators (file not added):
```
📋 Strategy 1: Finding certificate-key pairs...
❌ Cannot find 'PKCS11KeyPairFinder' in scope
🔄 Falling back to APDU method...
```

## Troubleshooting

### Build Error: "Cannot find 'PKCS11KeyPairFinder' in scope"
**Solution:** File not added to Xcode project. Follow Option 1 above.

### File Already Exists Error
**Solution:** File is already added. Just rebuild:
```bash
flutter clean && flutter build ios --release
```

### No Private Keys Found
**Solution:** This is normal if:
- Token only has certificates (no private keys)
- Private keys are in a different slot
- CKA_ID doesn't match between cert and key

Check the logs for:
```
🔑 Looking for private key with ID: 01020304
⚠️ No private key found with matching ID
```

## Why This Matters

### Without PKCS11KeyPairFinder:
- ❌ No private key handles
- ❌ Cannot use PKCS#11 for signing
- ❌ Must use APDU commands (less reliable)

### With PKCS11KeyPairFinder:
- ✅ Get private key handles
- ✅ Can use C_Sign() for signing
- ✅ Standards-compliant PKCS#11
- ✅ More reliable signing operations

## Next Steps

1. **Add file to Xcode** (see Option 1 above)
2. **Rebuild app**
3. **Load certificates** (Refresh Certs button)
4. **View handles** (View Key Pair Handles button)
5. **Verify** you see actual handle numbers (not "N/A")
6. **Use handles** for signing operations

## Quick Test

After adding the file:

```bash
# Clean and rebuild
cd gdm
flutter clean
flutter build ios --release

# Run on device
flutter run --release

# In the app:
# 1. Select token
# 2. Click "Refresh Certs"
# 3. Click "View Key Pair Handles"
# 4. Expand a certificate
# 5. Check if you see actual handle numbers
```

If you see actual numbers instead of "N/A", it's working! 🎉
