# How to Add PKCS#11 Library to Xcode

## Current Issue

The library file `libtrustokenP11Lib_iOS_V3.1.a` exists in `gdm/ios/Runner/` but is **not linked** to the Xcode project. This causes:
- `service.initialize()` to fail
- "No token detected" error
- Empty token list returned

## Solution: Add Library in Xcode

### Step 1: Open Xcode
```bash
cd gdm
open ios/Runner.xcworkspace
```

**Important:** Open `.xcworkspace`, NOT `.xcodeproj`!

### Step 2: Add Library File

1. In Xcode's left sidebar (Project Navigator), find the **Runner** folder
2. **Right-click** on the **Runner** folder (the one with the blue icon)
3. Select **"Add Files to Runner..."**
4. Navigate to `ios/Runner/` folder
5. Select `libtrustokenP11Lib_iOS_V3.1.a`
6. **Check** "Copy items if needed"
7. **Check** "Create groups"
8. Make sure **Runner** target is selected
9. Click **"Add"**

### Step 3: Verify Library is Added

In Project Navigator, you should now see:
```
Runner/
  ├── AppDelegate.swift
  ├── PKCS11Service.swift
  ├── ...
  └── libtrustokenP11Lib_iOS_V3.1.a  ← Should appear here
```

### Step 4: Configure Build Settings

1. Click on **Runner** project (blue icon at top of navigator)
2. Select **Runner** target (under TARGETS)
3. Click **"Build Settings"** tab
4. Search for **"Library Search Paths"**
5. Double-click the value field
6. Click **"+"** button
7. Add: `$(PROJECT_DIR)/Runner`
8. Press Enter

### Step 5: Add Linker Flag

1. Still in Build Settings
2. Search for **"Other Linker Flags"**
3. Double-click the value field
4. Click **"+"** button
5. Add: `-ltrustokenP11Lib_iOS_V3.1`
6. Press Enter

### Step 6: Clean and Build

1. In Xcode menu: **Product → Clean Build Folder** (⇧⌘K)
2. In Xcode menu: **Product → Build** (⌘B)
3. Check for any errors in the build log

### Step 7: Test

1. Run the app on your device
2. Connect USB token
3. Tap "Select USB Token" in frontend app
4. Should now show real token info!

## Verification Checklist

- [ ] Library file visible in Project Navigator
- [ ] Library Search Paths includes `$(PROJECT_DIR)/Runner`
- [ ] Other Linker Flags includes `-ltrustokenP11Lib_iOS_V3.1`
- [ ] Build succeeds without linker errors
- [ ] App runs without crashes
- [ ] Token detection works

## Alternative: Command Line (Advanced)

If you prefer command line, you can manually edit the project file:

```bash
# Backup first
cp gdm/ios/Runner.xcodeproj/project.pbxproj gdm/ios/Runner.xcodeproj/project.pbxproj.backup

# Then manually edit project.pbxproj to add:
# 1. File reference for the library
# 2. Build phase to link the library
# 3. Library search paths
# 4. Linker flags
```

This is complex and error-prone. **Using Xcode GUI is recommended.**

## Troubleshooting

### Library Not Showing in Navigator
- Make sure you added it to the **Runner** folder, not the project root
- Try closing and reopening Xcode

### Linker Errors
```
Undefined symbols for architecture arm64:
  "_C_Initialize", referenced from:
```
**Solution:** Check "Other Linker Flags" includes `-ltrustokenP11Lib_iOS_V3.1`

### Library Not Found
```
library not found for -ltrustokenP11Lib_iOS_V3.1
```
**Solution:** Check "Library Search Paths" includes `$(PROJECT_DIR)/Runner`

### Wrong Architecture
```
ld: warning: ignoring file libtrustokenP11Lib_iOS_V3.1.a, building for iOS-arm64 but attempting to link with file built for unknown-unsupported file format
```
**Solution:** Library might be for wrong architecture. Check with:
```bash
lipo -info gdm/ios/Runner/libtrustokenP11Lib_iOS_V3.1.a
```

Should show: `arm64` or `armv7 arm64`

## Expected Console Output After Fix

### Before (Current)
```
🔍 Listing tokens...
⚠️ No token detected: notInitialized
✅ Calling back with empty token list
```

### After (With Library)
```
🔍 Listing tokens...
🔧 Initializing PKCS#11 library...
✅ PKCS#11 library initialized
🔍 Getting slot list (tokenPresent: true)...
✅ Found 1 slot(s): [0]
✅ Using slot: 0
✅ Token detected: Smart Card Token
✅ Calling back with real token: frontendapp://token-list?status=ok&requestId=...&tokens=[...]
```

## Quick Test Without Token

To verify the library is linked correctly, you can test initialization:

```swift
// In AppDelegate, add a test method:
private func testLibraryLink() {
    if #available(iOS 16.0, *) {
        let wrapper = PKCS11Wrapper.shared
        switch wrapper.initialize() {
        case .success:
            print("✅ Library linked correctly!")
            _ = wrapper.finalize()
        case .failure(let error):
            print("❌ Library error: \(error)")
        }
    }
}

// Call it in didFinishLaunchingWithOptions:
testLibraryLink()
```

If you see "Library linked correctly!", the library is working!

## Summary

The library file exists but is not linked to the Xcode project. You must:
1. Open Xcode
2. Add the library file to the project
3. Configure build settings
4. Build and test

This cannot be done from the command line easily - you need to use Xcode GUI.
