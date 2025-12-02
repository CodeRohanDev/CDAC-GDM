# Rebuild and Install - PKCS11KeyPairFinder

## Issue
The app is still showing "APDU Method Used" even though `PKCS11KeyPairFinder.swift` is in the Xcode project.

## Cause
The app on your device is running an old build that doesn't include the new code.

## Solution

### Quick Fix (Recommended)

1. **Delete the app from your device:**
   - Long press the GDM app icon
   - Tap "Remove App" → "Delete App"

2. **Rebuild and install:**
   ```bash
   cd gdm
   flutter clean
   flutter build ios --release
   flutter install --release
   ```

3. **Or run directly:**
   ```bash
   flutter run --release
   ```

### Alternative: Using Xcode

1. **Open Xcode:**
   ```bash
   cd gdm/ios
   open Runner.xcworkspace
   ```

2. **Clean build folder:**
   - Menu: Product → Clean Build Folder (Cmd+Shift+K)

3. **Delete app from device:**
   - Long press app icon → Delete

4. **Build and run:**
   - Select your device
   - Press Cmd+R

### Verify the File is Included

Check that the file is in the build:
```bash
cd gdm/ios
grep "PKCS11KeyPairFinder" Runner.xcodeproj/project.pbxproj
```

Should show:
```
✅ PKCS11KeyPairFinder.swift in Sources
✅ PKCS11KeyPairFinder.swift (file reference)
```

## After Reinstalling

### Test the New Build

1. **Open the app**
2. **Select token**
3. **Click "Refresh Certs"**
4. **Check logs** - should see:
   ```
   📋 Strategy 1: Finding certificate-key pairs...
   🔍 Starting PKCS#11 key pair enumeration...
   ✅ Found 1 slot(s)
   ```

5. **Click "View Key Pair Handles"**
6. **Expand a certificate**

### Expected Result (Success)

```
✅ Pair 1: User Certificate
   RSA (2048 bits) - Private key found

📜 Certificate
   Handle:      12345        ← Real number!
   File ID:     6F08
   Size:        2985 bytes
   ID:          01 02 03 04

🔐 Private Key
   Handle:      67890        ← Real number!
   Type:        RSA
   Size:        2048 bits
   Can Sign:    ✅ Yes
```

### Still Seeing APDU? (Troubleshooting)

If you still see "APDU Method Used":

#### Check 1: Verify Build Includes File
```bash
cd gdm
flutter build ios --release --verbose 2>&1 | grep PKCS11KeyPairFinder
```

Should show:
```
Compiling PKCS11KeyPairFinder.swift
```

#### Check 2: Verify File is in Target
In Xcode:
1. Click on `PKCS11KeyPairFinder.swift` in Project Navigator
2. Check File Inspector (right panel)
3. Under "Target Membership", verify "Runner" is checked ✅

#### Check 3: Check for Compilation Errors
```bash
cd gdm
flutter build ios --release 2>&1 | grep -i error
```

Should show no errors related to PKCS11KeyPairFinder.

#### Check 4: Verify App Version
After installing, check the app is the new version:
- The build should be fresh (check build time)
- Old cached version might still be running

## Why This Happens

iOS caches apps aggressively. Even after rebuilding:
- Old app binary might still be in memory
- App might not be fully replaced
- Xcode might use cached build

**Solution:** Always delete the app before reinstalling when adding new Swift files.

## Quick Command Sequence

```bash
# 1. Clean everything
cd gdm
flutter clean

# 2. Get dependencies
flutter pub get

# 3. Build fresh
flutter build ios --release

# 4. Delete app from device (manually)
# Long press app icon → Delete

# 5. Install fresh build
flutter install --release

# 6. Or just run (will install automatically)
flutter run --release
```

## Verification Checklist

After reinstalling, verify:

- [ ] App launches successfully
- [ ] Can select token
- [ ] "Refresh Certs" works
- [ ] Logs show "Strategy 1: Finding certificate-key pairs..."
- [ ] "View Key Pair Handles" shows real handle numbers (not "N/A")
- [ ] No blue "APDU Method Used" warning
- [ ] Green checkmark for certificates with private keys

## Success Indicators

You'll know it's working when you see:

1. **In Logs:**
   ```
   ✅ Found private key handle: 67890
   ✅ Found 3 certificate-key pair(s)
   ```

2. **In UI:**
   - Green checkmark (not blue info icon)
   - Real handle numbers (not "N/A")
   - Key type and size shown
   - No "APDU Method Used" warning

## Still Not Working?

If after deleting and reinstalling you still see APDU:

1. **Check the logs carefully** - look for:
   ```
   ❌ Failed to open session
   ⚠️ All PKCS#11 attempts failed, falling back to APDU
   ```

2. **This means:** PKCS#11 is trying but failing, not that the code isn't there

3. **Possible causes:**
   - Token not properly initialized
   - PIN incorrect
   - PKCS#11 library issue
   - Session opening failed

4. **Check for specific error codes** in the logs

Let me know what you see in the logs after reinstalling!
