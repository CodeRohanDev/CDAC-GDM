# Testing Guide - APDU & UI Features

Quick guide to test all the new APDU and UI features.

## Prerequisites

1. **Hardware**:
   - iPhone with iOS 16+
   - USB-C token connected via adapter
   - Mac with Console.app for logs

2. **Software**:
   - GDM app installed
   - Frontend app installed
   - Both apps running latest code

---

## Test 1: Certificate Reading

### Steps:
1. Open Frontend app
2. Tap "No token selected" → Select your token
3. Wait for automatic certificate loading
4. Check certificate count in token card

### Expected Results:
- ✅ Shows "3 found (tap)" if certificates exist
- ✅ Shows "0 found" if no certificates
- ✅ Loading spinner appears briefly
- ✅ Logs show: "📜 Reading certificates from token"

### Console.app Logs to Check:
```
📂 Reading RSA Encryption certificate (file 0x6F08)...
✅ MF selected
✅ DF selected
✅ CEF 0x6F08 selected
✅ RSA Encryption certificate read: 1234 bytes
📊 Total certificates found: 3
```

---

## Test 2: Certificate Details View

### Steps:
1. After certificates are loaded
2. Tap on certificate count "(tap)"
3. View certificate list
4. Tap on a certificate to expand
5. Tap "Copy Full Certificate"

### Expected Results:
- ✅ Certificate Details screen opens
- ✅ Shows all 3 certificates
- ✅ Each certificate shows metadata
- ✅ Certificate data is displayed
- ✅ Copy button copies to clipboard
- ✅ Toast shows "Certificate data copied"

---

## Test 3: PIN Entry Dialog

### Steps:
1. Tap "Sign PDF Document"
2. Select a PDF file
3. Enter signer name
4. PIN dialog appears
5. Enter PIN (try 123456)
6. Tap "Verify"

### Expected Results:
- ✅ PIN dialog appears before signing
- ✅ Shows/hides PIN with eye icon
- ✅ Only accepts numbers
- ✅ Shows hint "Default PIN is 123456"
- ✅ Cancel button closes dialog
- ✅ Verify button proceeds with signing

### Test Cancel:
1. Tap "Sign PDF Document"
2. Select PDF and enter name
3. Tap "Cancel" on PIN dialog

### Expected Results:
- ✅ Returns to home screen
- ✅ No signing operation starts
- ✅ Log shows "User cancelled PIN entry"

---

## Test 4: Certificate Refresh

### Steps:
1. On home screen with token selected
2. Tap "Refresh Certs" button
3. Watch loading state
4. Check updated count

### Expected Results:
- ✅ Button shows loading spinner
- ✅ Certificate count updates
- ✅ Success card appears if certificates found
- ✅ Warning card appears if no certificates

---

## Test 5: Change Token

### Steps:
1. On home screen with token selected
2. Tap "Change Token" button
3. Select different token
4. Return to home screen

### Expected Results:
- ✅ Token selection screen opens
- ✅ New token is selected
- ✅ Certificates automatically reload
- ✅ Token info updates

---

## Test 6: Empty State

### Steps:
1. Use a token with no certificates
2. Load certificates
3. Check UI state

### Expected Results:
- ✅ Shows "0 found" in red
- ✅ Orange warning card appears
- ✅ Message: "No Certificates Found"
- ✅ Explanation about possible reasons

---

## Test 7: Full PDF Signing Flow

### Steps:
1. Tap "Sign PDF Document"
2. Select PDF file
3. Enter signer name "John Doe"
4. Enter PIN "123456"
5. Wait for signing
6. Tap "Save to Location"
7. Choose folder

### Expected Results:
- ✅ PIN dialog appears
- ✅ GDM opens for signing
- ✅ Returns with signature
- ✅ Success card appears
- ✅ Can save PDF to chosen location
- ✅ Signed PDF has signature on all pages

---

## Test 8: Error Handling

### Test Wrong PIN:
1. Start PDF signing
2. Enter wrong PIN (e.g., "000000")
3. Check behavior

### Expected (Future):
- Should show error with remaining attempts
- Currently: Proceeds anyway (PIN verification not yet integrated)

### Test No Token:
1. Disconnect token
2. Try to sign PDF

### Expected:
- ✅ Error message appears
- ✅ Operation fails gracefully

---

## Console.app Debugging

### Filter Settings:
- **Process**: GDM or Frontend
- **Search**: "Certificate" or "APDU" or "PIN"

### Key Log Messages:

**Certificate Loading**:
```
📜 Reading certificates from token using specific APDU commands
📂 Reading RSA Encryption certificate (file 0x6F08)...
✅ MF selected
✅ DF selected
✅ CEF 0x6F08 selected
✅ RSA Encryption certificate read: 1234 bytes
📊 Total certificates found: 3
```

**PIN Entry**:
```
🔑 PIN entered, proceeding with signing...
```

**Errors**:
```
❌ Failed to select MF
❌ CEF selection failed: 6A 82
❌ No certificate at 0x6F08
```

---

## Common Issues & Solutions

### Issue: 0 Certificates Found

**Possible Causes**:
1. Token doesn't have certificates installed
2. Certificates are in different file locations
3. Token requires PIN before reading

**Solutions**:
- Check Console.app logs for specific error codes
- Verify token has certificates using other tools
- Try different file IDs in APDU commands

### Issue: PIN Dialog Doesn't Appear

**Possible Causes**:
1. Import statement missing
2. Dialog not properly integrated

**Solutions**:
- Check imports in home_screen.dart
- Verify showDialog is called before signing

### Issue: Certificate Details Screen Empty

**Possible Causes**:
1. Certificates not properly parsed
2. Navigation issue

**Solutions**:
- Check _certificates list is not null
- Verify navigation code
- Check Console.app for parsing errors

---

## Performance Benchmarks

### Certificate Loading:
- **Expected Time**: 2-5 seconds
- **Timeout**: 30 seconds
- **Retry**: Manual via "Refresh Certs"

### PDF Signing:
- **Expected Time**: 3-10 seconds
- **Depends On**: PDF size, token speed
- **Timeout**: 10 seconds (auto-close dialog)

---

## Test Matrix

| Feature | iOS 16 | iOS 17 | USB Token | CCID Token |
|---------|--------|--------|-----------|------------|
| Certificate Reading | ✅ | ✅ | ✅ | ✅ |
| PIN Entry | ✅ | ✅ | ✅ | ✅ |
| Certificate Details | ✅ | ✅ | ✅ | ✅ |
| PDF Signing | ✅ | ✅ | ✅ | ✅ |
| Token Change | ✅ | ✅ | ✅ | ✅ |

---

## Regression Testing

After any code changes, verify:
- [ ] Certificate count displays correctly
- [ ] PIN dialog appears before signing
- [ ] Certificate details screen opens
- [ ] All buttons work
- [ ] No crashes or freezes
- [ ] Logs show expected messages
- [ ] UI is responsive

---

## Automated Testing (Future)

Consider adding:
1. **Unit Tests**: Certificate parsing, PIN validation
2. **Widget Tests**: UI components, dialogs
3. **Integration Tests**: Full signing flow
4. **Screenshot Tests**: Visual regression

---

## Reporting Issues

When reporting issues, include:
1. **Steps to reproduce**
2. **Expected vs actual behavior**
3. **Console.app logs** (filtered for relevant messages)
4. **Screenshots** of UI state
5. **Device info** (iOS version, token model)
6. **App version** (GDM and Frontend)

---

## Success Criteria

All features working correctly when:
- ✅ Certificates load automatically on token selection
- ✅ Certificate count is accurate
- ✅ Certificate details show all metadata
- ✅ PIN dialog appears before signing
- ✅ PDF signing completes successfully
- ✅ No crashes or errors in normal flow
- ✅ Logs show clear progress messages
