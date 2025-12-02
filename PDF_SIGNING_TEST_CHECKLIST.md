# PDF Signing Test Checklist

## Pre-Testing Setup

### Hardware Requirements
- [ ] iOS device (iPhone/iPad) with USB-C or Lightning port
- [ ] ISO 7816-4 compliant USB token
- [ ] USB adapter (if needed)
- [ ] Test PDF files (various sizes)

### Software Requirements
- [ ] GDM app installed and running
- [ ] ThirdPartyApp installed and running
- [ ] Both apps have proper URL scheme configuration
- [ ] Token is detected by GDM

## Test Cases

### 1. Basic PDF Signing Flow
- [ ] Launch ThirdPartyApp
- [ ] Navigate to home screen
- [ ] Verify token is selected (or select one)
- [ ] Tap "Sign PDF Document" button
- [ ] Verify PDF signing screen opens
- [ ] Default signer name is "John Doe"
- [ ] Tap "Select PDF" button
- [ ] Choose a test PDF file
- [ ] Verify PDF file name is displayed
- [ ] Tap "Sign PDF" button
- [ ] Verify app switches to GDM (briefly)
- [ ] Verify app returns to ThirdPartyApp
- [ ] Verify success message appears
- [ ] Verify signed PDF path is shown
- [ ] Tap "Share Signed PDF"
- [ ] Verify share sheet appears
- [ ] Save or share the signed PDF

### 2. Custom Signer Name
- [ ] Open PDF signing screen
- [ ] Change signer name to "Test User"
- [ ] Select and sign a PDF
- [ ] Open signed PDF
- [ ] Verify signature shows "Test User"

### 3. Multiple PDF Signing
- [ ] Sign first PDF
- [ ] Tap "Change PDF" button
- [ ] Select different PDF
- [ ] Sign second PDF
- [ ] Verify both PDFs are signed correctly
- [ ] Verify different timestamps

### 4. Large PDF Handling
- [ ] Select PDF > 5MB
- [ ] Verify hash computation completes
- [ ] Verify signing completes
- [ ] Check performance (should be < 2 seconds)

### 5. Error Handling
- [ ] Try signing without selecting token
  - [ ] Verify error message appears
- [ ] Try signing without selecting PDF
  - [ ] Verify error message appears
- [ ] Disconnect token during signing
  - [ ] Verify error is handled gracefully
- [ ] Cancel file picker
  - [ ] Verify app returns to normal state

### 6. Logging Verification
- [ ] Open log viewer during signing
- [ ] Verify these log entries appear:
  - [ ] "📄 Reading PDF file..."
  - [ ] "PDF size: X bytes"
  - [ ] "Hash: [hex values]"
  - [ ] "🔐 Sending hash to GDM for signing..."
  - [ ] "✅ Signature received from token"
  - [ ] "📝 Embedding signature in PDF..."
  - [ ] "🎉 PDF signed successfully!"

### 7. Signature Verification
- [ ] Open signed PDF in PDF viewer
- [ ] Navigate to last page
- [ ] Verify signature box is visible
- [ ] Verify signature contains:
  - [ ] "DIGITALLY SIGNED" header
  - [ ] Signer name
  - [ ] Date/timestamp
  - [ ] Method: "ISO 7816-4 Token (RSA)"
  - [ ] Hash preview (first 16 bytes)
  - [ ] Signature preview (first 40 chars)

### 8. Background Processing
- [ ] Start PDF signing
- [ ] Observe app switching behavior
- [ ] Verify GDM appears briefly (< 1 second)
- [ ] Verify automatic return to ThirdPartyApp
- [ ] Verify no user interaction needed

### 9. Token Communication
- [ ] Enable detailed logging in GDM
- [ ] Sign a PDF
- [ ] Verify APDU commands in logs:
  - [ ] SELECT MF command
  - [ ] SELECT DF command
  - [ ] MSE RESTORE command
  - [ ] PSO SIGN command
  - [ ] Signature response

### 10. File System
- [ ] Sign multiple PDFs
- [ ] Check app documents directory
- [ ] Verify files are named: `signed_document_[timestamp].pdf`
- [ ] Verify unique timestamps
- [ ] Verify files are accessible

## Performance Benchmarks

### Expected Timings
| Operation | Expected Time | Actual Time | Pass/Fail |
|-----------|--------------|-------------|-----------|
| PDF Selection | Instant | | |
| Hash Computation (1MB) | < 100ms | | |
| Token Signing | 200-500ms | | |
| Signature Embedding | < 200ms | | |
| Total (1MB PDF) | < 1 second | | |
| Total (10MB PDF) | < 2 seconds | | |

## Security Checks

### Cryptographic Verification
- [ ] Hash algorithm is SHA-256
- [ ] Hash length is 32 bytes (256 bits)
- [ ] Signature length matches token key size
- [ ] Private key never leaves token
- [ ] Signature is unique for each PDF

### Data Integrity
- [ ] Same PDF produces same hash
- [ ] Different PDFs produce different hashes
- [ ] Signature is deterministic (same hash = same signature)
- [ ] Modified PDF produces different hash

## Edge Cases

### Unusual Scenarios
- [ ] Sign empty PDF (0 pages)
- [ ] Sign very small PDF (< 1KB)
- [ ] Sign very large PDF (> 50MB)
- [ ] Sign password-protected PDF
- [ ] Sign already-signed PDF
- [ ] Sign corrupted PDF
- [ ] Rapid successive signing (stress test)

### App State
- [ ] Sign PDF, then background app
- [ ] Sign PDF, then lock device
- [ ] Sign PDF, then receive phone call
- [ ] Sign PDF with low battery
- [ ] Sign PDF with low storage

## Integration Tests

### GDM Communication
- [ ] GDM app is running
- [ ] GDM app is not running (should launch)
- [ ] GDM app is in background
- [ ] Multiple GDM requests in sequence

### Token States
- [ ] Token connected before signing
- [ ] Token connected during signing
- [ ] Token disconnected after signing
- [ ] Multiple tokens available
- [ ] No token available

## User Experience

### UI/UX Checks
- [ ] All buttons are responsive
- [ ] Loading indicators appear during processing
- [ ] Success/error messages are clear
- [ ] Navigation is intuitive
- [ ] Colors and icons are appropriate
- [ ] Text is readable
- [ ] Layout works on different screen sizes

### Accessibility
- [ ] VoiceOver support (if implemented)
- [ ] Dynamic type support
- [ ] Color contrast is sufficient
- [ ] Touch targets are large enough

## Regression Tests

### After Code Changes
- [ ] Re-run all basic tests
- [ ] Verify no new errors in logs
- [ ] Check performance hasn't degraded
- [ ] Verify backward compatibility

## Known Issues

### Document Known Limitations
- [ ] Not a full PKI signature (no certificate chain)
- [ ] Visual annotation only (not embedded in PDF structure)
- [ ] Uses device time (no timestamp authority)
- [ ] No revocation checking (no CRL/OCSP)

## Test Results Summary

### Overall Status
- **Date Tested**: _______________
- **Tester**: _______________
- **Device**: _______________
- **iOS Version**: _______________
- **Token Model**: _______________

### Results
- **Total Tests**: _______________
- **Passed**: _______________
- **Failed**: _______________
- **Skipped**: _______________
- **Pass Rate**: _______________%

### Critical Issues Found
1. _______________________________________________
2. _______________________________________________
3. _______________________________________________

### Recommendations
1. _______________________________________________
2. _______________________________________________
3. _______________________________________________

---

**Status**: Ready for testing
**Last Updated**: November 25, 2025
**Version**: 1.0.0
