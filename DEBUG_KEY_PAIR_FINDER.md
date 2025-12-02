# Debug: PKCS11KeyPairFinder Not Being Used

## Verification Complete ✅

I've verified that `PKCS11KeyPairFinder.swift` IS:
1. ✅ In the Xcode project file
2. ✅ Being compiled
3. ✅ Included in the binary (symbols found)

## The Problem

The code exists but the app is still using APDU method. This means:

**The PKCS#11 key pair finder is FAILING and falling back to APDU.**

## What's Happening

Looking at the code flow in `PKCS11CertificateFinder.swift`:

```swift
// Strategy 1: Find certificate-key pairs
let keyPairFinder = PKCS11KeyPairFinder(wrapper: wrapper)
let (keyPairs, keyPairLog) = keyPairFinder.findKeyPairs(pin: pin)

if !keyPairs.isEmpty {
    // Success - return key pairs
    completion(.success(keyPairs))
    return
}

// If empty, fall back to Strategy 2...
```

Since you're seeing APDU data, it means `keyPairs` is empty, so it's falling through to the APDU fallback.

## Why KeyPairs Might Be Empty

### Possible Reason 1: Session Opening Failed
```swift
rv = C_OpenSession(slotID, CKF_SERIAL_SESSION | CKF_RW_SESSION, nil, nil, &session)

if rv != CKR_OK {
    log += "❌ Failed to open session"
    return ([], log)  // Returns empty!
}
```

### Possible Reason 2: Login Failed
```swift
rv = C_Login(session, CKU_USER, pin, pinLength)

if rv != CKR_OK {
    log += "❌ Failed to login"
    return ([], log)  // Returns empty!
}
```

### Possible Reason 3: No Certificates Found
```swift
rv = C_FindObjects(session, &objectHandles, ...)

if objectCount == 0 {
    // No certificates found
    return []  // Returns empty!
}
```

## How to Debug

### Step 1: Check the Logs

Look for these log messages in Console.app or Xcode console:

**Success path:**
```
📋 Strategy 1: Finding certificate-key pairs...
🔍 Starting PKCS#11 key pair enumeration...
✅ Found 1 slot(s)
✅ Session opened: 12345
✅ Logged in successfully
✅ Found 3 certificate object(s)
✅ Found 3 certificate-key pair(s)
```

**Failure path (what you're probably seeing):**
```
📋 Strategy 1: Finding certificate-key pairs...
🔍 Starting PKCS#11 key pair enumeration...
❌ Failed to get slot count: 0x...
OR
❌ Failed to open session: 0x...
OR
❌ Failed to login: 0x...
```

### Step 2: Add More Logging

The issue is that the logs from `keyPairFinder.findKeyPairs()` are being added to the log but might not be visible.

Check if you see ANY of these in your logs:
- "Starting PKCS#11 key pair enumeration"
- "Failed to get slot count"
- "Failed to open session"
- "Failed to login"

### Step 3: Check Console.app

1. Open Console.app on your Mac
2. Connect your iPhone
3. Select your iPhone in the sidebar
4. Filter for "gdm" or "Runner"
5. Run the app and load certificates
6. Look for the PKCS#11 logs

## Most Likely Cause

Based on the APDU fallback, I suspect:

**The PKCS#11 library is failing to open a session or login.**

This could be because:
1. The token is already in use by another process
2. The PIN is being passed incorrectly
3. The slot ID is wrong
4. The PKCS#11 library has an issue

## Quick Test

Let's add a simple test to see if PKCS#11 is working at all:

### Check if C_Initialize works:

In your logs, look for:
```
✅ PKCS#11 initialized successfully
```

If you don't see this, the PKCS#11 library itself isn't working.

## Action Items

1. **Check Console.app logs** - Look for PKCS#11 error messages
2. **Look for error codes** - Any "0x..." error codes in logs
3. **Check if you see** "Starting PKCS#11 key pair enumeration" at all
4. **Verify PIN** - Make sure the PIN being passed is correct

## Expected vs Actual

### Expected (if working):
```
Strategy 1: Finding certificate-key pairs...
✅ Found 3 certificate-key pair(s)
[Shows green checkmarks with handles]
```

### Actual (what you're seeing):
```
Strategy 1: Finding certificate-key pairs...
[Returns empty - falls through]
Strategy 2: Using PKCS#11 C_FindObjects enumeration...
[Returns empty - falls through]
Strategy 3: Trying legacy PKCS#11 session search...
[Fails - falls through]
🔄 Falling back to APDU method...
[Shows blue info icon with APDU warning]
```

## Next Steps

Please check:
1. **Console.app** - What error messages do you see?
2. **App logs** - Do you see "Starting PKCS#11 key pair enumeration"?
3. **Error codes** - Any specific error codes like "0x000000B3"?

Share the logs and I can tell you exactly what's failing!

## Common Error Codes

- `0x000000B3` = CKR_SESSION_HANDLE_INVALID (session issue)
- `0x000000A0` = CKR_PIN_INCORRECT (wrong PIN)
- `0x000000E0` = CKR_TOKEN_NOT_PRESENT (token not found)
- `0x00000003` = CKR_SLOT_ID_INVALID (wrong slot)
- `0x00000005` = CKR_GENERAL_ERROR (general failure)
