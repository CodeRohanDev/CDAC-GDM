# APDU Fallback Removed from Certificate Loading

## Changes Made

Removed all APDU fallback code from the certificate loading flow. Now the app uses **PKCS#11 ONLY** for finding certificates and key handles.

## What Was Removed

### 1. Session Opening Failure Fallback
**Before:**
```swift
guard case .success(let sessionHandle) = wrapper.openSession(...) else {
    addLog("⚠️ All PKCS#11 session attempts failed, falling back to APDU...")
    findCertificatesViaAPDU(card: card, pin: pin, completion: completion)
    return
}
```

**After:**
```swift
guard case .success(let sessionHandle) = wrapper.openSession(...) else {
    addLog("❌ All PKCS#11 session attempts failed")
    completion(.failure(NSError(...)))
    return
}
```

### 2. No Certificates Found Fallback
**Before:**
```swift
if certificates.isEmpty {
    addLog("⚠️ No certificates found via PKCS#11, trying APDU fallback...")
    findCertificatesViaAPDU(card: card, pin: pin, completion: completion)
} else {
    completion(.success(certificates))
}
```

**After:**
```swift
// All PKCS#11 strategies failed
addLog("❌ All PKCS#11 strategies failed to find certificates")
addLog("⚠️ No certificates found. Check that:")
addLog("  1. Token is properly inserted")
addLog("  2. PIN is correct")
addLog("  3. Token contains certificates")
addLog("  4. PKCS#11 library is working correctly")

completion(.failure(NSError(...)))
```

## Why Remove APDU Fallback?

### 1. **APDU Doesn't Provide Key Handles**
APDU method reads certificate files directly but doesn't give us:
- Private key handles (needed for signing)
- Key type information (RSA/ECC)
- Key size information
- Certificate-key pair matching

### 2. **PKCS#11 is the Standard**
PKCS#11 is the proper way to:
- Enumerate certificates
- Find private keys
- Get key handles for signing
- Match certificates with their keys

### 3. **Cleaner Error Handling**
Instead of silently falling back to APDU (which masks PKCS#11 issues), we now:
- Show clear error messages
- Help users troubleshoot
- Force proper PKCS#11 initialization

## New Behavior

### Success Path (PKCS#11 Works):
```
📋 Strategy 1: Finding certificate-key pairs...
✅ PKCS#11 initialized
✅ Found 1 slot(s)
✅ Session opened: 12345
✅ Logged in successfully
✅ Found 3 certificate object(s)
✅ Found 3 certificate-key pair(s)

Result: Returns certificates with private key handles ✅
```

### Failure Path (PKCS#11 Fails):
```
📋 Strategy 1: Finding certificate-key pairs...
❌ Failed to initialize PKCS#11: 0x00000005

OR

✅ PKCS#11 initialized
❌ Failed to open session: 0x000000B3

OR

✅ Session opened
❌ Failed to login: 0x000000A0

Result: Returns error, no fallback ❌
```

## What This Means for Users

### Before (With APDU Fallback):
- PKCS#11 fails silently
- Falls back to APDU
- Shows "APDU Method Used" warning
- No private key handles available
- Cannot use for signing

### After (PKCS#11 Only):
- PKCS#11 failure is visible
- Clear error messages
- Forces proper initialization
- If successful, provides private key handles
- Ready for signing operations

## Error Messages

Users will now see helpful error messages:

### Session Opening Failed:
```
❌ All PKCS#11 session attempts failed
Error: Failed to open PKCS#11 session
```

### No Certificates Found:
```
❌ All PKCS#11 strategies failed to find certificates
⚠️ No certificates found. Check that:
  1. Token is properly inserted
  2. PIN is correct
  3. Token contains certificates
  4. PKCS#11 library is working correctly
```

## Strategies Still Available

The app still tries multiple PKCS#11 strategies:

1. **Strategy 1:** PKCS11KeyPairFinder (certificates + private keys)
2. **Strategy 2:** PKCS11CertificateEnumerator (certificates only)
3. ~~Strategy 3: APDU fallback~~ **REMOVED**

## Testing

After this change:

### Test 1: Normal Operation
1. Select token
2. Click "Refresh Certs"
3. Should see: ✅ Green checkmarks with real handles

### Test 2: PKCS#11 Failure
1. Remove token
2. Click "Refresh Certs"
3. Should see: ❌ Clear error message (not APDU fallback)

### Test 3: Wrong PIN
1. Enter wrong PIN
2. Click "Refresh Certs"
3. Should see: ❌ "Failed to login" error

## Benefits

1. **Forces Proper Implementation**
   - Must fix PKCS#11 issues
   - Cannot rely on APDU workaround

2. **Better Debugging**
   - Clear error messages
   - Know exactly what failed

3. **Proper Key Handles**
   - Only returns data with key handles
   - Ready for signing operations

4. **Standards Compliant**
   - Uses PKCS#11 as intended
   - No proprietary APDU commands

## Migration Notes

If you were relying on APDU fallback:
- Fix the PKCS#11 initialization issue
- Ensure C_Initialize() is called
- Check PIN is correct
- Verify token is properly inserted

## Files Modified

- ✅ `gdm/ios/Runner/PKCS11CertificateFinder.swift`
  - Removed `findCertificatesViaAPDU()` calls
  - Added clear error messages
  - Returns errors instead of falling back

## Summary

✅ **Removed** APDU fallback from certificate loading
✅ **PKCS#11 only** for finding certificates and keys
✅ **Clear errors** when PKCS#11 fails
✅ **Forces** proper initialization and error handling
✅ **Provides** private key handles when successful

The app now uses PKCS#11 exclusively for certificate enumeration, ensuring we always get private key handles needed for signing operations!
