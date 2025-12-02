# PKCS#11 Library Issue Summary

## Problem

The PKCS#11 library (`libtrustokenP11Lib_iOS_V3.1.a`) from your OS team has non-standard behavior that prevents certificate enumeration.

## What We've Tried

### 1. Standard PKCS#11 Slot Enumeration
```swift
C_Initialize(nil)
C_GetSlotList(CK_TRUE, nil, &slotCount)  // Returns: slotCount=1 ✅
C_GetSlotList(CK_TRUE, &slotList, &slotCount)  // Returns: slotCount=0 ❌
```
**Result:** Second call returns 0 slots (library bug)

### 2. Get All Slots (Not Just With Tokens)
```swift
C_GetSlotList(CK_FALSE, nil, &slotCount)  // Returns: slotCount=1 ✅
C_GetSlotList(CK_FALSE, &slotList, &slotCount)  // Returns: CKR_TOKEN_NOT_PRESENT (0xE0) ❌
```
**Result:** Returns "token not present" error

### 3. Direct Slot ID Enumeration
```swift
for slotID in 0..<10 {
    C_GetTokenInfo(slotID, &tokenInfo)
}
```
**Result:** 
- Slot 0: `CKR_SLOT_ID_INVALID` (0x03)
- Stops immediately

### 4. Fresh Initialize/Finalize Cycle
```swift
C_Finalize(nil)  // Clean state
C_Initialize(nil)  // Fresh init
// Try enumeration
C_Finalize(nil)  // Cleanup
```
**Result:** Still returns `CKR_SLOT_ID_INVALID` for all slots

## Current Logs

```
✅ PKCS#11 initialized successfully
⚠️ C_GetSlotList appears buggy, trying slot IDs directly...
  Slot 0: Invalid (stopping search)
❌ No valid slots found with tokens
```

## Analysis

The library has one or more of these issues:

1. **Non-standard slot management** - Doesn't follow PKCS#11 v2.x standard
2. **Requires pre-connection** - Might need token connected via CryptoTokenKit first
3. **iOS-specific initialization** - Might need special initialization parameters
4. **Missing slot mapping** - Might not map CryptoTokenKit tokens to PKCS#11 slots automatically

## Questions for Your OS Team

### 1. Initialization
**Q:** Does `libtrustokenP11Lib_iOS_V3.1.a` require special initialization parameters on iOS?

Standard PKCS#11:
```c
CK_RV rv = C_Initialize(NULL_PTR);
```

Does your library need something like:
```c
CK_C_INITIALIZE_ARGS args = { ... };
CK_RV rv = C_Initialize(&args);
```

### 2. Token Connection
**Q:** Must the token be connected via CryptoTokenKit before calling PKCS#11 functions?

Our current flow:
```
1. CryptoTokenKit detects token
2. User selects token
3. We call C_Initialize()
4. We try to enumerate slots
```

Should it be:
```
1. CryptoTokenKit detects token
2. User selects token
3. CryptoTokenKit connects to token (TKSmartCard.beginSession)
4. We call C_Initialize()
5. We enumerate slots
```

### 3. Slot IDs
**Q:** What slot IDs does your library use?

- Does it always use slot 0?
- Does it use slot 1?
- Does it dynamically assign slot IDs?
- How do we discover the correct slot ID?

### 4. Sample Code
**Q:** Can you provide iOS sample code showing:
- How to initialize the library
- How to enumerate slots
- How to open a session
- How to find certificates

### 5. Documentation
**Q:** Is there iOS-specific documentation for `libtrustokenP11Lib_iOS_V3.1.a`?

The standard PKCS#11 documentation doesn't seem to apply to this implementation.

## Workaround Options

### Option A: Hardcode Slot ID
If your library always uses a specific slot ID (like 1 or 2), we can hardcode it:

```swift
let slotID: CK_SLOT_ID = 1  // Or whatever your library uses
C_OpenSession(slotID, ...)
```

### Option B: Use CryptoTokenKit Directly
Skip PKCS#11 entirely and use CryptoTokenKit for everything:
- Certificate enumeration via APDU
- Signing via APDU
- No PKCS#11 dependency

**Pros:** Works now (we already have this code)
**Cons:** No standard PKCS#11 handles for signing

### Option C: Hybrid Approach
Use CryptoTokenKit to get certificates, but somehow map them to PKCS#11 handles for signing.

## What We Need

To proceed with PKCS#11, we need from your OS team:

1. ✅ Working iOS sample code
2. ✅ Correct initialization sequence
3. ✅ How to discover slot IDs
4. ✅ iOS-specific documentation
5. ✅ Any special requirements or limitations

## Current Working Alternative

We have a working APDU-based implementation that can:
- ✅ Enumerate certificates
- ✅ Read certificate data
- ✅ Parse certificate chains
- ❌ But doesn't provide PKCS#11 handles for signing

If PKCS#11 is required for signing, we need the OS team's help to make their library work on iOS.

## Files to Share with OS Team

1. This document
2. `h files/cdac_pkcs11.h` (their header)
3. `h files/cryptoki.h` (their header)
4. `h files/pkcs11t.h` (their header)
5. `h files/pkcs11f.h` (their header)
6. Our test code: `gdm/ios/Runner/PKCS11KeyPairFinder.swift`

## Test Environment

- **Device:** iPhone (iOS 16+)
- **Token:** TrusToken (CDAC-INDIA-TrusToken)
- **Serial:** ALINX0032
- **Connection:** USB via Lightning adapter
- **Library:** libtrustokenP11Lib_iOS_V3.1.a (v3.1)
- **Framework:** CryptoTokenKit for token detection
