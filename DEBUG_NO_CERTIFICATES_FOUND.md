# Debugging "No Certificates Found" Issue

## Current Status

Error: "No certificates found" with error code 0

## What I Added

Enhanced logging in `PKCS11KeyPairFinder.swift` to diagnose the issue:

### New Logging Features:

1. **Session Handle Verification**
   - Shows the actual session handle number
   - Confirms session is valid

2. **Template Details**
   - Shows what we're searching for (CKA_CLASS = CKO_CERTIFICATE)
   - Shows the actual class value

3. **Fallback Strategy**
   - If certificate search fails, tries to find ALL objects
   - This helps identify if the token is empty or if it's a search issue

4. **Object Enumeration**
   - For each object found, shows:
     - Object handle number
     - Object class type
     - Whether it's a certificate or not

5. **Detailed Error Messages**
   - If no objects found, explains possible causes:
     - Token is empty
     - PIN is incorrect
     - PKCS#11 library issue

## Testing Steps

1. **Delete the app** from your iPhone (important!)

2. **Reinstall:**
   ```bash
   cd gdm
   flutter run --release
   ```

3. **Test and capture logs:**
   - Insert token
   - Select token
   - Click "Refresh Certs"
   - Check the logs in Xcode console

## What to Look For in Logs

### Scenario 1: Session Opens But No Objects
```
✅ Session opened: 12345
🔍 Searching for certificate objects...
  Session handle: 12345
  Template: CKA_CLASS = CKO_CERTIFICATE (1)
✅ Found 0 object(s)
⚠️ No objects found on token!
```
**Meaning:** Token is empty or PIN is wrong

### Scenario 2: Objects Found But Not Certificates
```
✅ Found 5 object(s)
  📦 Checking object handle: 1
    Class: 2 (CKO_CERTIFICATE=1)
    ⚠️ Not a certificate (class=2)
  📦 Checking object handle: 2
    Class: 3 (CKO_CERTIFICATE=1)
    ⚠️ Not a certificate (class=3)
```
**Meaning:** Token has objects but they're not certificates (maybe keys only)

### Scenario 3: Certificates Found
```
✅ Found 3 object(s)
  📦 Checking object handle: 1
    Class: 1 (CKO_CERTIFICATE=1)
  📇 Certificate: User Certificate
  🆔 ID: 01020304
  📄 Size: 1234 bytes
```
**Meaning:** Success! Certificates found

### Scenario 4: FindObjectsInit Fails
```
❌ C_FindObjectsInit failed: 0x00000005
🔄 Trying to find all objects (no template)...
```
**Meaning:** PKCS#11 library issue with template

## Possible Issues and Solutions

### Issue 1: Wrong PIN
**Symptoms:**
- Login succeeds (✅ Logged in successfully)
- But no objects found

**Solution:**
- Verify PIN is correct
- Check if token requires different PIN format

### Issue 2: Token Not Initialized
**Symptoms:**
- Session opens
- Login succeeds
- No objects found

**Solution:**
- Token might need to be initialized first
- Check if certificates were actually written to token

### Issue 3: PKCS#11 Library Issue
**Symptoms:**
- C_FindObjectsInit fails
- Even fallback (no template) fails

**Solution:**
- Check if PKCS#11 library is compatible
- Verify library is correctly linked

### Issue 4: Wrong Slot
**Symptoms:**
- Everything succeeds but no objects

**Solution:**
- Token might be on different slot
- Try enumerating all slots

## Next Steps Based on Logs

After you run the test, share the logs and I can:

1. **If no objects found:**
   - Add slot enumeration to check all slots
   - Add token info query to verify token state

2. **If objects found but wrong class:**
   - Adjust search strategy
   - Check if certificates are stored differently

3. **If FindObjectsInit fails:**
   - Try different PKCS#11 function calls
   - Check library compatibility

4. **If login fails:**
   - Add PIN verification debugging
   - Check user type (CKU_USER vs CKU_SO)

## Quick Test Commands

```bash
# Delete app
# (Do this manually on iPhone)

# Rebuild and install
cd gdm
flutter run --release

# Watch logs in Xcode
# Xcode -> Window -> Devices and Simulators -> Select your device -> Open Console
```

## Files Modified

- ✅ `gdm/ios/Runner/PKCS11KeyPairFinder.swift`
  - Added detailed logging
  - Added fallback strategy
  - Added object class checking
  - Added helpful error messages
