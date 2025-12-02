# PKCS#11 Implementation Checklist

## Phase 1: Setup ✅ COMPLETED

- [x] Create PKCS11Native.h (C header)
- [x] Create PKCS11Wrapper.swift (Low-level wrapper)
- [x] Create PKCS11ObjectManager.swift (Object management)
- [x] Create PKCS11CryptoManager.swift (Crypto operations)
- [x] Create PKCS11Service.swift (High-level service)
- [x] Create PKCS11NativeTest.swift (Test suite)
- [x] Update Runner-Bridging-Header.h
- [x] Create documentation

## Phase 2: Xcode Integration ⬜ PENDING

### Step 1: Add Library
- [ ] Verify library file exists: `libtrustokenP11Lib_iOS_V3.1.a`
- [ ] Copy library to `gdm/ios/Runner/`
- [ ] Open Xcode: `open gdm/ios/Runner.xcworkspace`
- [ ] Right-click Runner folder → "Add Files to Runner"
- [ ] Select `libtrustokenP11Lib_iOS_V3.1.a`
- [ ] Check "Copy items if needed"
- [ ] Verify library appears in project navigator

### Step 2: Configure Build Settings
- [ ] Select Runner target
- [ ] Go to "Build Settings" tab
- [ ] Search for "Library Search Paths"
- [ ] Add: `$(PROJECT_DIR)/Runner`
- [ ] Search for "Other Linker Flags"
- [ ] Add: `-ltrustokenP11Lib_iOS_V3.1`
- [ ] Search for "Enable Bitcode"
- [ ] Set to "No" (if library doesn't support bitcode)

### Step 3: Verify Files
- [ ] Verify all Swift files are in project
  - [ ] PKCS11Wrapper.swift
  - [ ] PKCS11ObjectManager.swift
  - [ ] PKCS11CryptoManager.swift
  - [ ] PKCS11Service.swift
  - [ ] PKCS11NativeTest.swift
- [ ] Verify PKCS11Native.h is in project
- [ ] Verify Runner-Bridging-Header.h includes PKCS11Native.h

### Step 4: Build
- [ ] Clean build folder: Product → Clean Build Folder
- [ ] Build project: Product → Build (⌘B)
- [ ] Fix any compilation errors
- [ ] Verify build succeeds

## Phase 3: Basic Testing ⬜ PENDING

### Test 1: Initialization (No Token Required)
```swift
// Add to AppDelegate.swift didFinishLaunchingWithOptions
if #available(iOS 16.0, *) {
    PKCS11NativeTest.testInitialization()
}
```
- [ ] Run app
- [ ] Check console for test output
- [ ] Verify "Library initialized" message
- [ ] Verify library info is displayed

### Test 2: Slot Detection (Token Required)
```swift
if #available(iOS 16.0, *) {
    PKCS11NativeTest.testSlotList()
}
```
- [ ] Connect USB token
- [ ] Run app
- [ ] Check console for slot list
- [ ] Verify token is detected

### Test 3: Session Management (Token Required)
```swift
if #available(iOS 16.0, *) {
    PKCS11NativeTest.testSession()
}
```
- [ ] Run app
- [ ] Verify session opens
- [ ] Verify session info is displayed
- [ ] Verify session closes

### Test 4: Authentication (Token + PIN Required)
```swift
if #available(iOS 16.0, *) {
    PKCS11NativeTest.testAuthentication(pin: "123456")
}
```
- [ ] Run app with correct PIN
- [ ] Verify login succeeds
- [ ] Verify logout succeeds
- [ ] Test with incorrect PIN
- [ ] Verify error handling

## Phase 4: Advanced Testing ⬜ PENDING

### Test 5: Certificate Discovery
```swift
if #available(iOS 16.0, *) {
    PKCS11NativeTest.testFindCertificates(pin: "123456")
}
```
- [ ] Run app
- [ ] Verify certificates are found
- [ ] Check certificate details (subject, issuer, serial)
- [ ] Verify DER data is present

### Test 6: Private Key Discovery
```swift
if #available(iOS 16.0, *) {
    PKCS11NativeTest.testFindPrivateKeys(pin: "123456")
}
```
- [ ] Run app
- [ ] Verify private keys are found
- [ ] Check key details (label, type)
- [ ] Verify key IDs match certificate IDs

### Test 7: High-Level Service
```swift
if #available(iOS 16.0, *) {
    PKCS11NativeTest.testService(pin: "123456")
}
```
- [ ] Run app
- [ ] Verify connection workflow
- [ ] Verify certificate listing
- [ ] Verify private key listing
- [ ] Verify disconnection

### Test 8: Signing Operation
```swift
if #available(iOS 16.0, *) {
    let keyId = Data([0x01]) // Use actual key ID from Test 6
    PKCS11NativeTest.testSigning(pin: "123456", keyId: keyId)
}
```
- [ ] Run app
- [ ] Verify signature is created
- [ ] Check signature length
- [ ] Verify signature format

## Phase 5: WebSocket Integration ⬜ PENDING

### Step 1: Create WebSocket Handler
- [ ] Create `PKCS11WebSocketHandler.swift`
- [ ] Implement message handling
- [ ] Implement action handlers
- [ ] Add error handling

### Step 2: Update Existing WebSocket Handler
- [ ] Update `WebSocketHandler.swift`
- [ ] Add PKCS11 message routing
- [ ] Test message flow

### Step 3: Test WebSocket Communication
- [ ] Test initialize message
- [ ] Test connect message
- [ ] Test getCertificates message
- [ ] Test sign message
- [ ] Test error responses

## Phase 6: Flutter Integration ⬜ PENDING

### Step 1: Create Flutter Service
- [ ] Create `pkcs11_token_service.dart`
- [ ] Implement initialize method
- [ ] Implement connect method
- [ ] Implement getCertificates method
- [ ] Implement sign methods
- [ ] Implement disconnect method

### Step 2: Update UI
- [ ] Update certificate selection screen
- [ ] Update PDF signing screen
- [ ] Update PIN entry dialog
- [ ] Add error handling

### Step 3: Test End-to-End
- [ ] Test token detection
- [ ] Test PIN verification
- [ ] Test certificate listing
- [ ] Test PDF signing
- [ ] Test error scenarios

## Phase 7: Migration ⬜ PENDING

### Step 1: Replace APDU Code
- [ ] Identify all APDU-based calls
- [ ] Replace with PKCS#11 calls
- [ ] Update CCIDTokenService (or deprecate)
- [ ] Update UsbTokenService

### Step 2: Clean Up
- [ ] Remove unused APDU code
- [ ] Remove old test files
- [ ] Update documentation
- [ ] Update comments

### Step 3: Final Testing
- [ ] Test all features
- [ ] Test error handling
- [ ] Test performance
- [ ] Test memory usage

## Phase 8: Documentation ⬜ PENDING

### Update Documentation
- [ ] Update README.md
- [ ] Update QUICK_START.md
- [ ] Update API documentation
- [ ] Create user guide
- [ ] Create troubleshooting guide

### Create Examples
- [ ] Simple connection example
- [ ] Certificate listing example
- [ ] PDF signing example
- [ ] Error handling example

## Quick Commands

### Build
```bash
cd gdm
flutter clean
flutter build ios --debug
```

### Run Tests
```bash
# Open Xcode
open gdm/ios/Runner.xcworkspace

# Add to AppDelegate.swift:
if #available(iOS 16.0, *) {
    PKCS11NativeTest.runAllTests(pin: "123456")
}

# Run app and check console
```

### Check Library
```bash
# Verify library exists
ls -la gdm/ios/Runner/libtrustokenP11Lib_iOS_V3.1.a

# Check library architecture
file gdm/ios/Runner/libtrustokenP11Lib_iOS_V3.1.a

# Check library symbols
nm gdm/ios/Runner/libtrustokenP11Lib_iOS_V3.1.a | grep C_Initialize
```

## Troubleshooting Checklist

### Build Errors
- [ ] Library is in correct location
- [ ] Library Search Paths is set
- [ ] Other Linker Flags is set
- [ ] Bridging header includes PKCS11Native.h
- [ ] All Swift files are added to target

### Runtime Errors
- [ ] Library is compatible with iOS version
- [ ] Library architecture matches device (arm64)
- [ ] Token is connected
- [ ] USB adapter is working
- [ ] PIN is correct

### Token Not Detected
- [ ] Token is connected
- [ ] Token is initialized
- [ ] USB permissions are granted
- [ ] Check slot list output
- [ ] Check token info output

### Signing Errors
- [ ] User is logged in
- [ ] Key ID is correct
- [ ] Mechanism is supported
- [ ] Data format is correct
- [ ] Check error code

## Success Criteria

### Phase 2: Xcode Integration
- ✅ Project builds without errors
- ✅ Library is linked correctly
- ✅ All files are included

### Phase 3: Basic Testing
- ✅ Library initializes
- ✅ Token is detected
- ✅ Session opens/closes
- ✅ Login/logout works

### Phase 4: Advanced Testing
- ✅ Certificates are found
- ✅ Private keys are found
- ✅ Signing works
- ✅ All tests pass

### Phase 5: WebSocket Integration
- ✅ Messages are handled
- ✅ Actions work correctly
- ✅ Errors are handled

### Phase 6: Flutter Integration
- ✅ Service works from Flutter
- ✅ UI is updated
- ✅ End-to-end flow works

### Phase 7: Migration
- ✅ APDU code is removed
- ✅ All features work
- ✅ Performance is good

### Phase 8: Documentation
- ✅ Documentation is complete
- ✅ Examples are provided
- ✅ Troubleshooting guide exists

## Current Status

**Phase 1: Setup** ✅ COMPLETED
- All implementation files created
- All documentation created
- Ready for Xcode integration

**Phase 2: Xcode Integration** ⬜ PENDING
- Next step: Add library to Xcode project

**Overall Progress: 12.5% (1/8 phases complete)**

## Next Immediate Steps

1. **Add Library to Xcode** (15 minutes)
   - Copy library file
   - Add to project
   - Configure build settings

2. **Build Project** (5 minutes)
   - Clean build
   - Build project
   - Fix any errors

3. **Run Basic Test** (5 minutes)
   - Add test call to AppDelegate
   - Run app
   - Check console output

4. **Test with Token** (10 minutes)
   - Connect token
   - Run slot detection test
   - Verify token is detected

**Total Time Estimate: ~35 minutes to complete Phase 2 & 3**

## Notes

- Keep backup of working code before migration
- Test each phase thoroughly before moving to next
- Document any issues encountered
- Update this checklist as you progress

## Resources

- Implementation Guide: `PKCS11_NATIVE_IMPLEMENTATION_GUIDE.md`
- Quick Start: `PKCS11_QUICK_START.md`
- WebSocket Integration: `PKCS11_WEBSOCKET_INTEGRATION.md`
- Summary: `PKCS11_NATIVE_PIVOT_SUMMARY.md`
