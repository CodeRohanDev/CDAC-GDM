# GDM Error Codes Reference

**Based on:** Official GDM API v1.5 Specification  
**Implementation:** GDMErrors.swift  
**Last Updated:** November 27, 2025

---

## Quick Reference

### Success
- `0` - Success

### Device Registration/Activation (-1 to -4)
- `-1` - Device is not registered
- `-2` - Device is not active
- `-3` - Token is not allocated
- `-4` - DM connection not available

### PKCS#11 Errors (-100 to -123)
- `-100` - PKCS11 library initialization failed
- `-101` - Unable to retrieve token information
- `-102` - Error in installing PKCS11
- `-103` - Get certificate list failed
- `-104` - Get certificate data failed
- `-105` - Token login failed
- `-107` - Generate key pair failed
- `-108` - Load certificate failed
- `-109` - KeyPair successful, CSR creation failed
- `-110` - KeyPair successful, DM not available
- `-111` - KeyPair successful, DSC data not saved
- `-112` - DSC already issued to another user
- `-113` - Token serial number not registered
- `-114` - No DSC issued, cert not saved
- `-115` - Load cert successful, cert not saved
- `-116` - Exception in generate key pair
- `-117` - Exception in load certificate
- `-118` - Selected certificate not found
- `-119` - Selected certificate expired
- `-120` - Token validity file not valid
- `-121` - Token validity file expired
- `-122` - Invalid command
- `-123` - Exception in processing

### Authentication Errors (-124 to -153)
- `-124` - Invalid AppID
- `-125` - Failed to get reader list
- `-126` - Failed to get reader name
- `-148` - Invalid secret code
- `-149` - Client authentication failed
- `-150` - Failure response received
- `-151` - Exception in processing client message
- `-152` - Client already connected
- `-153` - Client authentication not completed

### Operation Errors (-154 to -186)
- `-154` - Token serial number not valid
- `-155` - Function name not valid
- `-156` - Function argument not valid
- `-157` - Command APDU not valid
- `-158` - Reader name not valid
- `-159` - No token connected
- `-160` - No reader connected
- `-161` - PKCS function not found
- `-162` - Error processing PKCS function
- `-163` - Token serial number not connected
- `-164` - No certificates found in token
- `-165` - Certificate import failed
- `-166` - Certificate type not valid
- `-167` - Invalid reader ID
- `-168` - Invalid KeyID or Label
- `-169` - Invalid Subject DN
- `-170` - Invalid certificate data
- `-171` - Invalid certificate template
- `-172` - Invalid issuer name
- `-173` - Only Digital Signature cert in CER
- `-174` - Only Key Encipherment cert in PFX
- `-175` - Invalid reader ID for APDU
- `-176` - Invalid command APDU
- `-177` - Key algorithm type not valid
- `-178` - Modulus bit not valid
- `-179` - Token login PIN not valid
- `-180` - Data packet length mismatch
- `-181` - Security mode not valid
- `-182` - Not received client public key
- `-183` - Invalid client key
- `-184` - Already received client public key
- `-185` - EC key pair generation failed
- `-186` - Client data decryption failed

### APDU Errors (-127 to -147)
- `-127` - SCardEstablishContext failed
- `-128` - SCardListReaders failed
- `-129` - SCardConnect failed
- `-130` - Reader not found
- `-131` - SCardTransmit failed
- `-132` - Get response command failed
- `-133` - Retransmit APDU failed
- `-134` - SW response length invalid
- `-135` - GetData response length invalid
- `-136` - SCardDisconnect failed
- `-137` - SCardReleaseContext failed
- `-138` - CardState SCardEstablishContext failed
- `-139` - CardState SCardGetStatusChange failed
- `-140` - Deinit SCardReleaseContext failed
- `-141` - Deinit SCardDisconnect failed
- `-142` - Connect reader failed
- `-143` - Card state failed
- `-144` - Send APDU failed
- `-145` - Get APDU response data failed
- `-146` - Disconnect reader failed
- `-147` - Deinit failed

### GDM Activation (-500 to -501)
- `-500` - AppID not generated
- `-501` - GDM is not activated

### Custom APDU Operations (-1001 to -1015)
- `-1001` - Failed to select Master File (MF)
- `-1002` - Failed to select Dedicated File (DF)
- `-1003` - Failed to select Certificate File (CEF)
- `-1004` - Failed to read binary data
- `-1005` - MSE RESTORE command failed
- `-1006` - PIN verification failed
- `-1007` - Sign operation failed
- `-1008` - Encrypt operation failed
- `-1009` - Decrypt operation failed
- `-1010` - Failed to get serial number
- `-1011` - No response from token
- `-1012` - Invalid response from token
- `-1013` - Operation timeout
- `-1014` - Card not present in reader
- `-1015` - Failed to begin session with token

---

## APDU Status Word Mapping

### Success
- `90 00` - Success

### Warnings (62 xx)
- `62 00` - No information given
- `62 81` - Part of returned data may be corrupted
- `62 82` - End of file reached before reading Le bytes
- `62 83` - Selected file invalidated
- `62 84` - FCI not formatted

### Verification Errors (63 xx)
- `63 00` - Verification failed
- `63 C0-CF` - Verification failed, X retries left (X = last nibble)

### Execution Errors (64 xx, 65 xx)
- `64 00` - Execution error
- `65 00` - No precise diagnosis
- `65 81` - Memory failure

### Wrong Length (67 xx)
- `67 00` - Wrong length

### CLA Not Supported (68 xx)
- `68 00` - No information given
- `68 81` - Logical channel not supported
- `68 82` - Secure messaging not supported

### Command Not Allowed (69 xx)
- `69 00` - No information given
- `69 81` - Command incompatible with file structure
- `69 82` - Security status not satisfied (→ `-105` Token login failed)
- `69 83` - Authentication method blocked (→ `-1006` PIN verification failed)
- `69 84` - Referenced data invalidated
- `69 85` - Conditions of use not satisfied
- `69 86` - Command not allowed (no current EF)
- `69 87` - Expected SM data objects missing
- `69 88` - SM data objects incorrect

### Wrong Parameters (6A xx)
- `6A 00` - No information given
- `6A 80` - Incorrect parameters in data field
- `6A 81` - Function not supported
- `6A 82` - File not found (→ `-1003` Select CEF failed)
- `6A 83` - Record not found
- `6A 84` - Not enough memory space
- `6A 85` - Lc inconsistent with TLV structure
- `6A 86` - Incorrect parameters P1-P2
- `6A 87` - Lc inconsistent with P1-P2
- `6A 88` - Referenced data not found

### Wrong Parameters P1-P2 (6B xx)
- `6B 00` - Wrong parameters P1-P2

### Instruction Not Supported (6D xx, 6E xx)
- `6D 00` - Instruction code not supported or invalid
- `6E 00` - Class not supported

### No Diagnosis (6F xx)
- `6F 00` - No precise diagnosis

---

## Usage Examples

### Swift

```swift
// Create error from error code
let error = NSError.gdmError(.tokenLoginFailed)

// Create error from APDU status word
let error = NSError.gdmError(sw1: 0x69, sw2: 0x82)

// Create error with additional info
let error = NSError.gdmError(.selectMFFailed, additionalInfo: "Timeout after 3 retries")

// Check error code
if let gdmError = error as NSError?, gdmError.domain == GDMErrorDomain {
    let code = GDMErrorCode(rawValue: gdmError.code)
    print("GDM Error: \(code?.description ?? "Unknown")")
}
```

### Dart/Flutter

```dart
// Parse error from GDM
final errorCode = int.parse(uri.queryParameters['errorCode'] ?? '0');
final errorMsg = uri.queryParameters['errorMsg'] ?? 'Unknown error';

// Map to user-friendly message
String getUserMessage(int errorCode) {
  switch (errorCode) {
    case -105:
      return 'Incorrect PIN. Please try again.';
    case -118:
      return 'Certificate not found on token.';
    case -164:
      return 'No certificates found. Please check your token.';
    default:
      return 'Error: $errorMsg';
  }
}
```

---

## Common Error Scenarios

### Scenario 1: PIN Verification Failed
**Status Word:** `69 82` or `63 CX`  
**Error Code:** `-105` (Token login failed) or `-1006` (PIN verification failed)  
**User Action:** Re-enter PIN, check caps lock, verify PIN is correct

### Scenario 2: Certificate Not Found
**Status Word:** `6A 82`  
**Error Code:** `-1003` (Select CEF failed) or `-118` (Selected certificate not found)  
**User Action:** Verify certificate exists on token, try different certificate

### Scenario 3: No Certificates on Token
**Error Code:** `-164` (No certificates found in token)  
**User Action:** Import certificates to token, verify token is initialized

### Scenario 4: Token Not Connected
**Error Code:** `-159` (No token connected) or `-1014` (Card not present)  
**User Action:** Insert token, check USB connection, restart GDM

### Scenario 5: Authentication Failed
**Status Word:** `69 82`  
**Error Code:** `-105` (Token login failed)  
**User Action:** Verify PIN, check if token is locked, contact administrator

---

## Error Handling Best Practices

### 1. Always Check Status Words
```swift
let sw1 = response[response.count - 2]
let sw2 = response[response.count - 1]

if sw1 == 0x90 && sw2 == 0x00 {
    // Success
} else {
    // Use standardized error
    completion(.failure(NSError.gdmError(sw1: sw1, sw2: sw2)))
}
```

### 2. Log Errors with Context
```swift
print("❌ Operation failed: \(error.localizedDescription)")
print("   Error code: \(error.code)")
print("   Status word: \(error.userInfo["statusWord"] ?? "N/A")")
```

### 3. Provide User-Friendly Messages
```swift
func getUserMessage(for error: NSError) -> String {
    guard error.domain == GDMErrorDomain else {
        return error.localizedDescription
    }
    
    switch GDMErrorCode(rawValue: error.code) {
    case .tokenLoginFailed:
        return "Incorrect PIN. Please try again."
    case .noCertificatesFoundInToken:
        return "No certificates found on your token."
    case .cardNotPresent:
        return "Please insert your token."
    default:
        return error.localizedDescription
    }
}
```

### 4. Handle Retries for Specific Errors
```swift
func verifyPINWithRetry(pin: String, maxRetries: Int = 3) {
    // Implementation with retry logic
}
```

---

## Testing Error Scenarios

### Unit Tests
```swift
func testTokenLoginFailed() {
    let error = NSError.gdmError(sw1: 0x69, sw2: 0x82)
    XCTAssertEqual(error.code, GDMErrorCode.tokenLoginFailed.rawValue)
}

func testPINVerificationWithRetries() {
    let error = NSError.gdmError(sw1: 0x63, sw2: 0xC3)
    // Should indicate 3 retries left
}
```

### Integration Tests
- Test with wrong PIN
- Test with expired certificate
- Test with disconnected token
- Test with unsupported operation

---

## Troubleshooting Guide

### Error -105 (Token Login Failed)
1. Verify PIN is correct
2. Check if token is locked
3. Try with different token
4. Contact token administrator

### Error -164 (No Certificates Found)
1. Verify token is initialized
2. Import certificates using token management tool
3. Check certificate validity
4. Try different token

### Error -130 (Reader Not Found)
1. Check USB connection
2. Restart GDM
3. Check reader drivers
4. Try different USB port

### Error -1011 (No Response)
1. Check token connection
2. Verify token is not damaged
3. Try different reader
4. Check for firmware updates

---

## References

- Official GDM API v1.5 Specification
- ISO/IEC 7816-4 (Smart Card Standard)
- PKCS#11 v2.40 Specification
- GDMErrors.swift Implementation
