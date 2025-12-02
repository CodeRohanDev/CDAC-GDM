# Add PKCS11CertificateEnumerator to Xcode Project

## Steps to Add the New File

### 1. Open Xcode Project
```bash
cd gdm/ios
open Runner.xcworkspace
```

### 2. Add the New Swift File

1. In Xcode, **right-click** on the `Runner` folder in the Project Navigator
2. Select **"Add Files to Runner..."**
3. Navigate to: `gdm/ios/Runner/PKCS11CertificateEnumerator.swift`
4. Make sure these options are checked:
   - ✅ **Copy items if needed** (should be unchecked since file is already in the folder)
   - ✅ **Create groups** (not folder references)
   - ✅ **Add to targets: Runner**
5. Click **"Add"**

### 3. Verify File is Added

1. Click on the **Runner** project in Project Navigator
2. Select the **Runner** target
3. Go to **"Build Phases"** tab
4. Expand **"Compile Sources"**
5. Verify `PKCS11CertificateEnumerator.swift` is listed

### 4. Build the Project

```bash
# Clean build folder
cd gdm
flutter clean

# Get dependencies
flutter pub get

# Build iOS
flutter build ios --debug
```

Or in Xcode:
- Press **Cmd+B** to build
- Check for any compilation errors

### 5. Run and Test

```bash
# Run on simulator or device
flutter run
```

Or in Xcode:
- Select your device/simulator
- Press **Cmd+R** to run

## Verification

After running the app:

1. **Select a token** from the token list
2. **Enter PIN** (123456)
3. **Click "Load Certificates"**
4. **Check the logs** - should see:
   ```
   📋 Strategy 1: Using PKCS#11 C_FindObjects enumeration...
   🔍 Starting PKCS#11 certificate enumeration...
   ✅ Found X slot(s)
   ...
   ✅ Found X certificate(s) via PKCS#11 enumeration
   ```

## Troubleshooting

### File Not Compiling

**Error:** "No such module 'Foundation'" or similar
**Solution:** Make sure the file is added to the Runner target

### Duplicate Symbols

**Error:** "Duplicate symbol _OBJC_CLASS_$_PKCS11CertificateEnumerator"
**Solution:** File was added twice, remove one instance from Build Phases

### Cannot Find Type

**Error:** "Cannot find type 'PKCS11CertificateEnumerator' in scope"
**Solution:** 
1. Make sure file is in the same folder as other Swift files
2. Check that it's added to the Runner target
3. Clean build folder (Cmd+Shift+K)

### Build Fails

**Error:** Various Swift compilation errors
**Solution:**
1. Check that all PKCS#11 constants are defined in `PKCS11Native.h`
2. Verify `PKCS11Wrapper.swift` is properly configured
3. Make sure bridging header is set up correctly

## Alternative: Manual File Addition

If the above doesn't work, you can manually edit the project file:

1. Close Xcode
2. Open `gdm/ios/Runner.xcodeproj/project.pbxproj` in a text editor
3. Find the section with other Swift files (search for "PKCS11CertificateFinder.swift")
4. Add a similar entry for `PKCS11CertificateEnumerator.swift`
5. Save and reopen in Xcode

## Expected Result

After successful integration, the app should:
- ✅ Use PKCS#11 standard functions to enumerate certificates
- ✅ Find all certificates on the token (should find 3 instead of 1)
- ✅ Display certificate details in the UI
- ✅ Parse certificate chains correctly
- ✅ Fall back to APDU only if PKCS#11 fails

## Files Involved

- `gdm/ios/Runner/PKCS11CertificateEnumerator.swift` (NEW)
- `gdm/ios/Runner/PKCS11CertificateFinder.swift` (UPDATED)
- `gdm/ios/Runner/PKCS11Wrapper.swift` (EXISTING)
- `gdm/ios/Runner/PKCS11Native.h` (EXISTING)
- `thirdpartyapp/lib/utils/certificate_parser.dart` (UPDATED)
