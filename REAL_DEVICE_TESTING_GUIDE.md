# Real Device Testing Guide - Phase 1 & 2

**Date:** November 27, 2025  
**Target:** iOS Device with USB-C Smart Card Token  
**Phases:** Phase 1 (Foundation) + Phase 2 (Protocol Layer)

---

## 🎯 Overview

This guide walks you through testing the GDM implementation on a real iOS device with a real USB-C smart card token (e.g., YubiKey, Feitian ePass, or any ISO 7816 compliant token).

---

## 📋 Prerequisites

### Hardware Requirements

1. **iOS Device**
   - iPhone or iPad with USB-C port
   - iOS 16.0 or later (required for CCID support)
   - Examples: iPhone 15, iPhone 15 Pro, iPad Pro (USB-C models)

2. **USB-C Smart Card Token**
   - ISO 7816 compliant smart card token
   - USB-C connector (or USB-A with USB-C adapter)
   - Examples:
     - YubiKey 5C NFC
     - Feitian ePass FIDO-NFC
     - Any PIV/CAC compatible token
     - Indian DSC tokens (if USB-C compatible)

3. **Development Mac**
   - macOS with Xcode installed
   - USB-C cable to connect iPhone
   - Same WiFi network (for WebSocket testing)

### Software Requirements

1. **Xcode 15+**
2. **Flutter 3.10+**
3. **Apple Developer Account** (for device deployment)
4. **Web Browser** (for WebSocket test client)

---

## 🚀 Setup Instructions

### Step 1: Prepare iOS Device

1. **Enable Developer Mode**
   ```
   Settings → Privacy & Security → Developer Mode → ON
   ```

2. **Trust Your Mac**
   - Connect iPhone to Mac
   - Tap "Trust" when prompted

3. **Check iOS Version**
   ```
   Settings → General → About → iOS Version
   ```
   Must be iOS 16.0 or later

### Step 2: Build and Deploy GDM App

```bash
# Navigate to GDM project
cd gdm

# Clean build
flutter clean
flutter pub get

# Build and deploy to device
flutter run -d <device-id>

# Or use Xcode
open ios/Runner.xcworkspace
# Select your device
# Click Run (⌘R)
```

**Important:** Make sure the app has the required entitlements in `Info.plist`:
- `com.apple.security.smartcard` = YES
- `com.apple.developer.nfc.readersession.formats` = com.apple.nfc.tag

### Step 3: Build and Deploy ThirdPartyApp (Optional)

```bash
# Navigate to thirdpartyapp
cd thirdpartyapp

# Install dependencies
flutter pub get

# Build and deploy
flutter run -d <device-id>
```

---

## 🧪 Phase 1 Testing: Foundation & Core Operations

### Test 1.1: Token Detection ✅

**What to Test:** Serial number display and token detection

**Steps:**

1. **Launch GDM App**
   - Open GDM app on iPhone
   - You should see the home screen

2. **Connect Token**
   - Plug USB-C token into iPhone
   - Wait 2-3 seconds

3. **Verify Detection**
   - Check Xcode console logs:
     ```
     📱 CCID tokens found: 1
     🔍 CCID Token #1:
        ID: <slot-name>
        Name: Smart Card Token
        Serial: <actual-serial-number>
     ```

4. **Check Serial Number**
   - Serial number should be displayed (not ATR)
   - Should be readable text (UTF-8/ASCII)
   - Example: "BDINX0043E" or "12345678"

**Expected Results:**
- ✅ Token detected within 3 seconds
- ✅ Serial number displayed correctly
- ✅ Token name shows "Smart Card Token"
- ✅ No crashes or errors

**Troubleshooting:**
- If not detected: Check iOS version (must be 16+)
- If shows ATR: Check serial number parsing in `CCIDTokenService.swift`
- If crashes: Check entitlements in `Info.plist`

---

### Test 1.2: PIN Verification ✅

**What to Test:** PIN verification with real token

**Steps:**

1. **Ensure Token Connected**
   - Token should be detected (from Test 1.1)

2. **Trigger PIN Verification**
   - Use URL scheme (if using old method):
     ```
     gdm://v1/verifyPIN?pin=1234&callback=frontendapp://pin-result&requestId=123
     ```
   - Or use method channel from Flutter

3. **Enter Correct PIN**
   - Use your token's actual PIN
   - Default PINs vary by token:
     - YubiKey: Usually set during initialization
     - Feitian: Often "12345678"
     - Indian DSC: Provided by CA

4. **Check Logs**
   ```
   🔑 handleVerifyPIN called
   🔌 Attempting to connect to token...
   ✅ Token connected
   ✅ PIN verified successfully
   ```

5. **Try Wrong PIN**
   - Enter incorrect PIN
   - Should see error message
   - Check remaining attempts

**Expected Results:**
- ✅ Correct PIN: Verification succeeds
- ✅ Wrong PIN: Error with remaining attempts
- ✅ No crashes
- ✅ Token remains functional after test

**⚠️ Warning:** 
- Most tokens lock after 3-5 wrong attempts
- Use correct PIN or test PIN
- Have PUK code ready if available

---

### Test 1.3: Certificate Reading ✅

**What to Test:** Read certificates from token

**Steps:**

1. **Ensure Token Connected**
   - Token detected and PIN verified

2. **Read Certificates**
   - Trigger certificate reading
   - Check Xcode console:
     ```
     📜 Loading certificates from token...
     ✅ Found 2 certificates
     📜 Certificate 1: Digital Signature
     📜 Certificate 2: Key Encipherment
     ```

3. **Verify Certificate Data**
   - Common Name should be visible
   - Key Usage should be correct
   - Expiry date should be valid
   - Certificate value (Base64) should be present

**Expected Results:**
- ✅ Certificates read successfully
- ✅ Certificate details displayed
- ✅ No parsing errors
- ✅ Valid X.509 format

**Common Issues:**
- No certificates: Token may not have certificates loaded
- Parse error: Check certificate format
- Access denied: PIN may need verification first

---

### Test 1.4: Data Signing ✅

**What to Test:** Sign data using token's private key

**Steps:**

1. **Prepare Test Data**
   - Use a small hash (32 bytes for SHA-256)
   - Example: `echo -n "test" | shasum -a 256`

2. **Trigger Signing Operation**
   - Send sign request with hash
   - Check logs:
     ```
     🔐 Performing sign operation
     ✅ MSE RESTORE successful
     ✅ PSO DIGITAL SIGNATURE successful
     📝 Signature length: 256 bytes
     ```

3. **Verify Signature**
   - Signature should be returned
   - Length depends on key type:
     - RSA 2048: 256 bytes
     - RSA 4096: 512 bytes
     - ECC P-256: ~70 bytes

**Expected Results:**
- ✅ Signature generated
- ✅ Correct length
- ✅ No APDU errors
- ✅ Signature is valid (can verify with public key)

---

### Test 1.5: Encrypt/Decrypt ✅

**What to Test:** Encrypt and decrypt data

**Steps:**

1. **Test Encryption**
   - Send small data (< 200 bytes)
   - Check logs:
     ```
     🔐 Performing encrypt operation
     ✅ MSE RESTORE successful
     ✅ PSO ENCIPHER successful
     ```

2. **Test Decryption**
   - Use encrypted data from step 1
   - Decrypt it back
   - Verify original data matches

**Expected Results:**
- ✅ Encryption succeeds
- ✅ Decryption succeeds
- ✅ Decrypted data matches original
- ✅ No data corruption

---

### Test 1.6: Error Handling ✅

**What to Test:** Comprehensive error handling

**Steps:**

1. **Test Wrong PIN**
   - Enter incorrect PIN
   - Should see error code -141
   - Error message: "PIN verification failed"

2. **Test Without Token**
   - Disconnect token
   - Try operation
   - Should see error code -1
   - Error message: "Device not registered"

3. **Test Invalid Data**
   - Send malformed data
   - Should see appropriate error code
   - No crashes

**Expected Results:**
- ✅ All errors handled gracefully
- ✅ Descriptive error messages
- ✅ Correct error codes
- ✅ No crashes

---

## 🌐 Phase 2 Testing: Protocol Layer

### Test 2.1: WebSocket Server ✅

**What to Test:** WebSocket server on iOS device

**Steps:**

1. **Launch GDM App**
   - App should start WebSocket server automatically
   - Check logs:
     ```
     ✅ WebSocket server started on port 5090
     📡 Listening at: ws://localhost:5090/GDM
     ```

2. **Check Server Status**
   - Server should be running
   - Port 5090 should be listening
   - No errors in logs

**Expected Results:**
- ✅ Server starts automatically
- ✅ No port conflicts
- ✅ Ready to accept connections

---

### Test 2.2: WebSocket Connection (Web Client)

**What to Test:** Connect from web browser on Mac

**Prerequisites:**
- Mac and iPhone on same WiFi network
- Know iPhone's IP address (Settings → WiFi → (i) button)

**Steps:**

1. **Find iPhone IP Address**
   ```
   Settings → WiFi → Your Network → (i) button
   Example: 192.168.1.100
   ```

2. **Open Test Client on Mac**
   - Open `test_client.html` in browser
   - Change URL to: `ws://192.168.1.100:5090/GDM`
   - Click "Connect"

3. **Check Connection**
   - Should see "Connected to GDM"
   - Should receive Tag 81 (Pairing Request)
   - Check GDM app for secret code dialog

4. **Authenticate**
   - Enter 4-digit secret code from GDM
   - Click "Authenticate"
   - Should see "Authenticated" status

**Expected Results:**
- ✅ Connection established
- ✅ Pairing request received
- ✅ Secret code displayed in GDM
- ✅ Authentication succeeds

**Troubleshooting:**
- Can't connect: Check firewall settings
- No secret code: Check GDM logs
- Connection drops: Check WiFi stability

---

### Test 2.3: Token Detection Events (WebSocket)

**What to Test:** Real-time token detection via WebSocket

**Steps:**

1. **Connect Web Client**
   - Follow Test 2.2 to connect and authenticate

2. **Disconnect Token**
   - Unplug USB-C token
   - Check web client log
   - Should see Tag 91 with eventCode: 2

3. **Reconnect Token**
   - Plug token back in
   - Should see Tag 91 with eventCode: 1
   - Serial number should be displayed

4. **Verify Event Data**
   ```json
   {
     "pid": 0,
     "vid": 0,
     "tokenSerialNumber": "BDINX0043E",
     "slotDescription": "Smart Card Token",
     "eventCode": 1,
     "statusCode": 0,
     "remark": "Device is registered and active"
   }
   ```

**Expected Results:**
- ✅ Events received in real-time (<1 second)
- ✅ Correct event codes (1=connected, 2=removed)
- ✅ Serial number matches token
- ✅ Auto-acknowledgment works

---

### Test 2.4: WebSocket Connection (Flutter App)

**What to Test:** Connect from thirdpartyapp

**Steps:**

1. **Launch ThirdPartyApp**
   - Open thirdpartyapp on same iPhone
   - Navigate to WebSocket Connection screen

2. **Connect to GDM**
   - URL should be: `ws://localhost:5090/GDM`
   - Click "Connect"
   - Should see connection status change

3. **Authenticate**
   - Enter secret code from GDM
   - Select Security Mode 0
   - Click "Authenticate"

4. **Test Token Events**
   - Disconnect/reconnect token
   - Events should appear in app
   - Real-time updates

**Expected Results:**
- ✅ App connects to GDM
- ✅ Authentication works
- ✅ Token events received
- ✅ UI updates in real-time

---

### Test 2.5: Multiple Clients

**What to Test:** Multiple concurrent connections

**Steps:**

1. **Connect Web Client**
   - Open test_client.html on Mac
   - Connect and authenticate

2. **Connect Flutter App**
   - Open thirdpartyapp on iPhone
   - Connect and authenticate

3. **Test Broadcasting**
   - Disconnect token
   - Both clients should receive event
   - Reconnect token
   - Both clients should receive event

**Expected Results:**
- ✅ Both clients connected simultaneously
- ✅ Both receive same events
- ✅ No interference between clients
- ✅ Each has unique appId

---

## 📊 Test Results Checklist

### Phase 1: Foundation ✅

- [ ] Token detected on connection
- [ ] Serial number displayed correctly
- [ ] PIN verification works (correct PIN)
- [ ] PIN verification fails (wrong PIN)
- [ ] Certificates read successfully
- [ ] Data signing works
- [ ] Encrypt/decrypt works
- [ ] Error handling works
- [ ] No crashes or freezes

### Phase 2: Protocol Layer ✅

- [ ] WebSocket server starts automatically
- [ ] Web client can connect
- [ ] Authentication flow works
- [ ] Secret code displayed in GDM
- [ ] Token detection events received
- [ ] Events are real-time (<1 second)
- [ ] Flutter app can connect
- [ ] Multiple clients work simultaneously
- [ ] No connection drops

---

## 🐛 Common Issues & Solutions

### Issue: Token Not Detected

**Symptoms:** No token appears in GDM

**Solutions:**
1. Check iOS version (must be 16+)
2. Check token is USB-C compatible
3. Try different USB-C cable
4. Check entitlements in Info.plist
5. Restart GDM app
6. Check Xcode console for errors

### Issue: PIN Verification Fails

**Symptoms:** Correct PIN rejected

**Solutions:**
1. Verify PIN is correct for your token
2. Check token isn't locked (too many wrong attempts)
3. Try resetting PIN with PUK code
4. Check APDU sequence in logs
5. Verify MSE RESTORE is called first

### Issue: WebSocket Won't Connect

**Symptoms:** Connection refused or timeout

**Solutions:**
1. Check GDM app is running
2. Verify IP address is correct
3. Check both devices on same WiFi
4. Check firewall settings
5. Try localhost (if on same device)
6. Check port 5090 isn't blocked

### Issue: No Token Events

**Symptoms:** Token connects but no events

**Solutions:**
1. Verify client is authenticated
2. Check NotificationCenter observers
3. Check TokenDetectionService logs
4. Verify WebSocket connection is active
5. Try reconnecting client

### Issue: App Crashes

**Symptoms:** App crashes when token connected

**Solutions:**
1. Check Xcode crash logs
2. Verify entitlements are correct
3. Check for nil pointer exceptions
4. Verify CCID service is available
5. Update to latest iOS version

---

## 📝 Test Log Template

Use this template to document your testing:

```
# Test Session Log

Date: _______________
Device: _______________
iOS Version: _______________
Token: _______________

## Phase 1 Tests

### Token Detection
- [ ] Pass  [ ] Fail
Notes: _______________________________

### PIN Verification
- [ ] Pass  [ ] Fail
PIN Used: _______
Notes: _______________________________

### Certificate Reading
- [ ] Pass  [ ] Fail
Certificates Found: _______
Notes: _______________________________

### Data Signing
- [ ] Pass  [ ] Fail
Signature Length: _______
Notes: _______________________________

### Encrypt/Decrypt
- [ ] Pass  [ ] Fail
Notes: _______________________________

## Phase 2 Tests

### WebSocket Server
- [ ] Pass  [ ] Fail
Notes: _______________________________

### Web Client Connection
- [ ] Pass  [ ] Fail
IP Address: _______
Notes: _______________________________

### Token Events
- [ ] Pass  [ ] Fail
Event Latency: _______ms
Notes: _______________________________

### Flutter App Connection
- [ ] Pass  [ ] Fail
Notes: _______________________________

### Multiple Clients
- [ ] Pass  [ ] Fail
Clients Connected: _______
Notes: _______________________________

## Issues Encountered

1. _______________________________
2. _______________________________
3. _______________________________

## Overall Result

Phase 1: [ ] Pass  [ ] Fail
Phase 2: [ ] Pass  [ ] Fail

Tester Signature: _______________
```

---

## 🎯 Success Criteria

### Phase 1 Success
- ✅ All 6 tests pass
- ✅ No crashes
- ✅ Token operations work reliably
- ✅ Error handling works correctly

### Phase 2 Success
- ✅ All 5 tests pass
- ✅ WebSocket server stable
- ✅ Real-time events work
- ✅ Multiple clients supported
- ✅ No connection issues

---

## 📹 Recording Tests

**Recommended:** Record your testing session

1. **Screen Recording**
   - Use iPhone screen recording
   - Settings → Control Center → Screen Recording

2. **Xcode Console**
   - Save console logs
   - File → Export → Console Output

3. **Network Traffic**
   - Use Wireshark to capture WebSocket traffic
   - Filter: `tcp.port == 5090`

---

## 🚀 Next Steps After Testing

### If All Tests Pass ✅

1. Document results
2. Create test report
3. Move to Phase 3 (Security)
4. Plan production deployment

### If Tests Fail ❌

1. Document failures
2. Check error logs
3. Review implementation
4. Fix issues
5. Retest

---

## 📚 References

- PHASE_1_COMPLETE.md
- PHASE_2_COMPLETE.md
- STEP_2_3_INTEGRATION_GUIDE.md
- ERROR_CODES_REFERENCE.md
- CCID_SETUP_GUIDE.md
- TOKEN_DETECTION_GUIDE.md

---

## 💡 Tips for Successful Testing

1. **Start Simple**
   - Test one feature at a time
   - Don't rush through tests

2. **Document Everything**
   - Take screenshots
   - Save logs
   - Note any issues

3. **Use Real Tokens**
   - Mock tokens don't test APDU commands
   - Real tokens reveal actual issues

4. **Test Edge Cases**
   - Wrong PIN
   - Disconnected token
   - Network issues
   - Multiple clients

5. **Be Patient**
   - Some operations take time
   - Wait for logs to appear
   - Don't spam operations

---

## ✅ Final Checklist

Before considering testing complete:

- [ ] All Phase 1 tests passed
- [ ] All Phase 2 tests passed
- [ ] Test log completed
- [ ] Screenshots/recordings saved
- [ ] Console logs saved
- [ ] Issues documented
- [ ] Test report created
- [ ] Results shared with team

---

**Good luck with your testing! 🚀**

If you encounter any issues, check the troubleshooting section or refer to the detailed guides in the documentation.
