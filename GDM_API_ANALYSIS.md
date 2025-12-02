# GDM API Version 1.5 - Complete Analysis

## Overview

**GDM (Generic Device Manager)** - Also known as "Token Sangam"
- **Developer:** C-DAC (Centre for Development of Advanced Computing)
- **Purpose:** Middleware for DSC (Digital Signature Certificate) USB token communication
- **Authority:** Controller of Certifying Authorities (CCA), Ministry of Electronics and Information Technology, India
- **Version:** 1.5 (Released: August 5, 2024)

## Architecture

### Communication Channels

1. **WebSocket (Desktop/Web)**
   - URL: `ws://localhost:5090/GDM`
   - Upgrading to: `wss://localhost:5090/GDM` (WebSocket Secure)
   - Protocol: TLV (Tag-Length-Value) over WebSocket

2. **TCP/IP (Android)**
   - Host: `localhost`
   - Port: `8111`
   - Protocol: TLV over TCP

### Data Format: TLV Protocol

```
┌─────────────┬──────────────────┬─────────────────┐
│ Tag (1 byte)│ Length (4 bytes) │ Value (Variable)│
└─────────────┴──────────────────┴─────────────────┘
```

- **Tag:** Command/Event identifier
- **Length:** Big-endian, 4 bytes, represents Value length
- **Value:** JSON format data

## API Categories

### 1. GDM → Application (Events/Responses)

#### Application Pairing (Tags: 81 Input, 82 Output)
**Purpose:** Initial connection and authentication

**Input (GDM → App):**
```json
{
  "appId": "QfouLi1EzCy4PDMrBRLL7Q==",  // Base64, 24 chars
  "statusCode": 0,
  "gdmVersion": 2.0
}
```

**Output (App → GDM):**
```json
{
  "statusCode": 0,
  "appId": "QfouLi1EzCy4PDMrBRLL7Q==",
  "secretCode": "5689",  // Displayed on GDM GUI
  "securityMode": 1      // 0, 1, or 2
}
```

**Flow:**
1. Client connects to GDM
2. GDM generates AppID and Secret Code
3. Secret Code displayed on GDM GUI
4. User enters Secret Code in app
5. App sends Secret Code back for authentication

---

#### Key Exchange API (Tags: 83 Input, 84 Output)
**Purpose:** ECDH key exchange for Security Mode 2

**Input (GDM → App):**
```json
{
  "statusCode": 0,
  "publicKey": "QfouLi1EzCy4PDMrBRLL7Q=="  // ECDH nistp256
}
```

**Output (App → GDM):**
```json
{
  "appId": "QfouLi1EzCy4PDMrBRLL7Q==",
  "statusCode": 1,
  "clientPublicKey": "QfouLi1EzCy4PDMrBRLL7Q=="
}
```

**Details:**
- Uses ECDH with nistp-256 curve
- KDF generates session key from shared secret
- Only used when Security Mode 2 is selected

---

#### Token Detection (Tags: 91 Input, 92 Output)
**Purpose:** Notify when tokens connect/disconnect

**Input (GDM → App):**
```json
[{
  "pid": 64,
  "vid": 10381,
  "tokenSerialNumber": "BDINX0043E",
  "slotDescription": "CDAC INDIA TrusToken 0",
  "statusCode": 0,
  "eventCode": 1,  // 1=Connected, 2=Removed
  "remark": "Device is registered and active"
}]
```

**Output (App → GDM):**
```json
{
  "appId": "QfouLi1EzCy4PDMrBRLL7Q==",
  "statusCode": 1,
  "remark": "Success"
}
```

**Event Codes:**
- `1` - Token Connected
- `2` - Token Removed

---

#### Certificate Management (Tags: 93 Input, 94 Output)
**Purpose:** Send certificate list from token

**Input (GDM → App):**
```json
[{
  "tokenSerialNumber": "HS32302070000003",
  "slotDescription": "HYPERSECU USB TOKEN 0",
  "certificates": [
    {
      "commonName": "Class 3 Individual Test",
      "keyUsage": "Digital Signature,Non Repudiation",
      "certValue": "MIIGRzCCBS+gAwIBAgIEAVKeAzAN...",  // Base64
      "keyId": "MjM1NDFCRjEtNjAyRS00NEYxLThCNDUtQjA3QzI5OTk3MjQ5MQA=",
      "expiryDate": "2025-02-21T11:42:01Z",
      "CA": "e-Mudhra Sub CA for Class 3 Individual 2022"
    }
  ],
  "statusCode": 0,
  "remark": "success"
}]
```

**Output (App → GDM):**
```json
{
  "appId": "QfouLi1EzCy4PDMrBRLL7Q==",
  "statusCode": 0,
  "remark": "Success"
}
```

---

#### Reader Detection (Tags: C1 Input, C2 Output)
**Purpose:** Detect card readers (APDU mode only)

**Input (GDM → App):**
```json
[{
  "readerName": "CDAC INDIA TrusToken 0",
  "statusCode": 0,
  "eventCode": 1,  // 1=Connected, 2=Removed
  "remark": "Reader Detected"
}]
```

**Output (App → GDM):**
```json
{
  "appId": "nd8y4yr1ma8UXaKHjdemzA==",
  "statusCode": 1,
  "remark": "Success"
}
```

---

#### Error Message (Tag: 99)
**Purpose:** Send error notifications

**Input (GDM → App):**
```json
{
  "statusCode": -124,
  "remark": "Invalid AppID"
}
```

---

### 2. Application → GDM (Commands)

#### Execute Operation (Tags: 96 Input, 97 Output)
**Purpose:** Main command for all token operations

**Command Types:**
- `0` - APDU Commands
- `1` - PKCS#11 Operations
- `2` - High-Level Operational Commands

##### High-Level Operations (commandType: 2)

**Operational Command Types:**
- `1` - Key Pair Generation
- `2` - Load/Import Certificate

**Key Pair Generation Example:**
```json
{
  "appId": "QfouLi1EzCy4PDMrBRLL7Q==",
  "input": {
    "commandType": 2,
    "operationalCommand": {
      "operationalCommandType": 1,
      "tokenSerialNumber": "BDINX0100E",
      "pin": "1234",
      "keyPair": {
        "keyAlgoType": 0,  // 0=RSA, 1=ECC
        "privateKeyTemplate": "{\"keyId\":\"Test123\",\"label\":\"TestLabel\",\"modulusBit\":2048}",
        "publicKeyTemplate": "{\"keyId\":\"Test123\",\"label\":\"TestLabel\",\"modulusBit\":2048}",
        "subjectDN": "{\"commonName\":\"Test\",\"orgName\":\"CDAC\",\"organizationUnit\":\"EMB\",\"stateName\":\"UP\",\"countryName\":\"India\"}",
        "keyUsage": "Sign",
        "issuerName": "CA Name"
      }
    }
  }
}
```

**Key Algorithm Types:**
- `0` - RSA (2048 or 4096 bits)
- `1` - ECC (P-256 curve, 256 bits)

**Response:**
```json
{
  "output": {
    "responseType": 2,
    "statusCode": 0,
    "remark": "KeyPair Generation successful!",
    "operationalResponse": {
      "operationalResponseType": 1,
      "keyPairResponse": {
        "publicKeyValue": "MIIBCgKCAQEAoBbTbHz51mPeM3De89bC6dP8p6Ya...",
        "publicKeyModulus": "oBbTbHz51mPeM3De89bC6dP8p6Ya5a0rzGq9iaEt...",
        "publicKeyExponent": "AQAB",
        "csr": "MIICkjCCAXoCAQEwTzERMA8GA1UEAwwIVGVzdENEQUMx..."
      }
    }
  }
}
```

**Load Certificate Example:**
```json
{
  "appId": "QfouLi1EzCy4PDMrBRLL7Q==",
  "input": {
    "commandType": 2,
    "operationalCommand": {
      "operationalCommandType": 2,
      "tokenSerialNumber": "BDINX0100E",
      "pin": "1234",
      "loadCertificate": {
        "template": "{\"certVal\":\"MIIDHDCCAgSgAwIBAgIHANtuDUDdjDANBgkqhkiG...\",\"password\":\"\",\"certLen\":800,\"keyId\":\"1234567\"}",
        "certificateType": 0  // 0=CER, 1=PFX
      }
    }
  }
}
```

**Certificate Types:**
- `0` - CER (Digital Signature certificates only)
- `1` - PFX (Key Encipherment certificates only)

---

##### PKCS#11 Operations (commandType: 1)

**Example:**
```json
{
  "appId": "QfouLi1EzCy4PDMrBRLL7Q==",
  "input": {
    "commandType": 1,
    "pkcs": {
      "libraryInfoParam": {
        "tokenSerialNumber": "BDINX0043E"
      },
      "libraryFunctionParam": {
        "functionName": "C_GetSlotList",
        "functionArgument": "{\"tokenPresent\":true,\"pSlotList\":[],\"pulCount\":0}"
      }
    }
  }
}
```

**Response:**
```json
{
  "output": {
    "responseType": 1,
    "statusCode": 0,
    "remark": "C_GetSlotList successful",
    "pkcs": {
      "functionName": "C_GetSlotList",
      "pkcsResponse": "{\"tokenPresent\":true,\"pSlotList\":[1],\"pulCount\":1}",
      "pkcsResponseLen": 28
    }
  }
}
```

**Supported PKCS#11 Functions:**
- All standard PKCS#11 v2.40 functions
- C_Initialize, C_Finalize
- C_GetSlotList, C_GetSlotInfo
- C_OpenSession, C_CloseSession
- C_Login, C_Logout
- C_Sign, C_Verify
- C_Encrypt, C_Decrypt
- And more...

---

##### APDU Operations (commandType: 0)

**APDU Command Types:**
- `1` - Connect to Reader
- `2` - Disconnect from Reader
- `3` - Send Command APDU

**Connect Example:**
```json
{
  "appId": "QfouLi1EzCy4PDMrBRLL7Q==",
  "input": {
    "commandType": 0,
    "apdu": {
      "apduCommandType": 1,
      "apduParam": {
        "readerName": "HYPERSECU USB TOKEN 0",
        "commandAPDU": "",
        "readerID": 0
      }
    }
  }
}
```

**Response:**
```json
{
  "output": {
    "responseType": 0,
    "statusCode": 0,
    "remark": "Connect Reader successful",
    "apdu": {
      "apduResponseType": 1,
      "apduResponse": {
        "readerID": 555,  // Use this for subsequent commands
        "sw1sw2": "",
        "response": "",
        "apduRespLen": 0
      }
    }
  }
}
```

**Send APDU Example:**
```json
{
  "apdu": {
    "apduCommandType": 3,
    "apduParam": {
      "readerName": "",
      "commandAPDU": "00A4000C023F00",  // SELECT MF
      "readerID": 555
    }
  }
}
```

---

## Security Modes

### Mode 0: Default (WSS Only)
- WebSocket Secure with self-signed SSL certificate
- Secret Code authentication
- No data encryption beyond TLS

**Limitations:**
- Self-signed cert not trusted by browsers
- Requires manual cert acceptance
- If cert expires, requests new one from DM

---

### Mode 1: WSS + AES-256 (Secret Code)
- All Mode 0 features
- Session key derived from Secret Code
- Formula: `Ks = SHA-256(SecretCode)`
- All JSON data (Value in TLV) encrypted with AES-256

**Encryption:**
- Only the Value portion of TLV is encrypted
- Tag and Length remain plaintext
- Length field contains encrypted data length

---

### Mode 2: WSS + AES-256 (ECDH)
- All Mode 0 features
- Session key via ECDH key exchange
- Uses nistp-256 elliptic curve
- KDF derives session key from shared secret
- All JSON data encrypted with AES-256

**Key Exchange Flow:**
1. GDM generates EC key pair
2. GDM sends public key to client
3. Client generates EC key pair
4. Client sends public key to GDM
5. Both compute shared secret
6. KDF derives session key
7. All subsequent data encrypted

---

## Error Codes

### Success
- `0` - Success

### Authentication Errors
- `-124` - Invalid AppID
- `-148` - Invalid Secret Code
- `-149` - Client Authentication failed
- `-152` - Client already connected & authenticated
- `-153` - Client Authentication not completed
- `-181` - Security Mode is not valid
- `-182` - Not received client public key for Mode 2
- `-183` - Invalid Client key for Mode 2
- `-185` - EC key pair generation failed
- `-186` - Client Data decryption failed

### Token/Device Errors
- `-1` - Device is not registered
- `-2` - Device is not active
- `-3` - Token is not allocated
- `-4` - DM connection not available
- `-154` - Token Serial Number is not valid
- `-159` - No token connected
- `-163` - Token Serial Number not connected

### PKCS#11 Errors
- `-100` - PKCS11 library initialization failed
- `-101` - Unable to retrieve token information
- `-102` - Error in installing PKCS11
- `-105` - Token login failed
- `-155` - Function Name not valid
- `-156` - Function Argument not valid
- `-161` - PKCS function not found
- `-162` - Error in processing PKCS function

### Certificate Errors
- `-103` - Failed to get certificate list
- `-104` - Get Certificate Data failed
- `-108` - Load Certificate failed
- `-112` - DSC already issued to another user
- `-113` - Token serial number not registered
- `-118` - Selected certificate not found
- `-119` - Selected certificate is expired
- `-164` - No certificates found in token
- `-165` - Certificate import failed
- `-166` - Certificate type is not valid
- `-170` - Invalid Certificate data
- `-173` - Only Digital Signature cert can be imported in CER format
- `-174` - Only Key Encipherment cert can be imported in PFX format

### Key Pair Generation Errors
- `-107` - Generate Key pair failed
- `-109` - KeyPair successful but CSR creation failed
- `-116` - Exception in Generate key pair
- `-168` - Invalid KeyID or Label
- `-169` - Invalid Subject DN
- `-177` - Key Algorithm type not valid
- `-178` - Modulus Bit not valid for RSA
- `-179` - Token login PIN not valid

### APDU Errors
- `-125` - Failed to get Reader List
- `-126` - Failed to get Reader Name
- `-127` - SCardEstablishContext failed
- `-128` - SCardListReaders failed
- `-129` - SCardConnect failed
- `-130` - Reader not found
- `-131` - SCardTransmit failed
- `-132` - Get Response command failed
- `-157` - Command APDU is not valid
- `-158` - Reader name is not valid
- `-160` - No reader connected
- `-167` - Invalid Reader ID
- `-175` - Invalid Reader ID
- `-176` - Invalid Command APDU

### General Errors
- `-122` - Invalid command
- `-123` - Exception in Processing
- `-150` - Failure response received
- `-151` - Exception in processing client message
- `-180` - Data packet length mismatch
- `-500` - AppID not generated
- `-501` - GDM is not activated

---

## Security: GDM ↔ Device Manager (DM)

### Activation Process
1. GDM sends MacID to DM over HTTPS
2. DM generates:
   - Activation Number
   - Unique GDM Serial Number
   - Validity Date
3. DM derives key: `Kd = KDF(ActivationNumber, GDMSerialNumber)`
4. GDM receives activation data
5. GDM derives same key: `Kd = KDF(ActivationNumber, GDMSerialNumber)`
6. GDM stores activation data encrypted in system keyring
7. All subsequent GDM ↔ DM communication encrypted with Kd

### Data at Rest
- **Sensitive files** (Activation, Token Validity, Sign Count): AES-256 encrypted
- **Log files**: Plain text for troubleshooting

---

## Comparison: Your Implementation vs Official GDM

### ✅ What You Have
- Token detection
- Certificate reading
- PIN verification
- Signing operations
- APDU command support
- URL scheme callbacks

### ❌ What You're Missing
- TLV protocol format
- Tag-based command system
- AppID + Secret Code authentication
- Security Modes (0, 1, 2)
- AES-256 data encryption
- ECDH key exchange
- Full PKCS#11 function support
- Key pair generation
- Certificate import
- DM integration

### 🔶 Partial Implementation
- You use URL schemes instead of WebSocket/TCP
- You have custom callback mechanism
- You support some operations but not the full API

---

## PDF Signing Reality

**Important:** The GDM specification **DOES NOT include PDF signing**.

### What GDM Provides:
- Raw cryptographic signing (PKCS#11 C_Sign)
- APDU-level signing commands
- Certificate management
- Returns raw signature bytes

### What You Must Do:
1. Hash the PDF document (SHA-256)
2. Send hash to GDM for signing
3. Receive raw signature
4. **Manually construct PKCS#7/CMS signature structure**
5. **Manually embed signature in PDF following PDF specification**

### Why It's Hard:
- PDF signature structure is complex
- Requires ASN.1/DER encoding
- Must calculate byte ranges
- Must update PDF cross-reference table
- No iOS library supports this natively
- Would require 1000+ lines of custom code

---

## Recommendations

### For Your iOS Project:

**Option 1: Functional Compatibility (Recommended)**
- Keep your current URL scheme approach
- Focus on core operations (sign, verify, read certs)
- Document differences from official spec
- Works for demonstration and basic use cases

**Option 2: Full Compliance**
- Implement complete TLV protocol
- Add all security modes
- Support all tag-based commands
- Major rewrite (3-4 weeks of work)
- Only needed if you must be 100% compatible

### For PDF Signing:

**Option A: Visual Signatures Only**
- Current approach (annotation-based)
- Not cryptographically valid
- Good for demonstration
- Fast to implement

**Option B: Backend Service**
- Send PDF + signature to server
- Server uses proper PDF library (iText, PDFBox)
- Returns properly signed PDF
- Recommended for production

**Option C: Native Implementation**
- Manually implement PKCS#7 and PDF structures
- 1000+ lines of complex code
- Multi-week project
- Only if absolutely necessary

---

## Key Takeaways

1. **GDM is middleware** - It bridges apps and tokens, doesn't do PDF signing
2. **Your implementation works** - It's just not fully GDM-compliant
3. **PDF signing is separate** - You need additional libraries/services
4. **Security modes are optional** - Mode 0 works for most cases
5. **Full compliance is expensive** - Only do it if required by regulations

---

## Next Steps

1. **Decide on compliance level** - Functional vs Full
2. **Choose PDF signing approach** - Visual, Backend, or Native
3. **Document your architecture** - Make it clear what you support
4. **Test with real tokens** - Ensure operations work correctly
5. **Plan for production** - Consider security, error handling, logging
