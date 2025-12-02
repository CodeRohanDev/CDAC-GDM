# Certificate Chain Parsing Fix

## Problem
The TrusToken stores certificates in a **SET structure** (ASN.1 tag `0x31`) containing a certificate chain, rather than individual certificates. When we extracted the 852-byte certificate from the 2985-byte chain, the parsing was failing because:

1. The certificate data had trailing null bytes (padding to 4096 bytes)
2. The SET structure (tag 0x31) was not being properly handled
3. After extracting certificates from the SET, we were trying to parse them again unnecessarily

## Solution
Updated `thirdpartyapp/lib/utils/certificate_parser.dart` with:

### 1. New `_extractCertificatesFromSET` Method
```dart
/// Extract certificates from SET structure (tag 0x31)
static List<Uint8List> _extractCertificatesFromSET(Uint8List setData)
```
This method:
- Detects SET structures (tag 0x31)
- Parses the SET length
- Extracts all SEQUENCE structures (tag 0x30) which are the actual certificates
- Returns a list of individual certificate bytes

### 2. Updated `getCertificateInfo` Method
Now:
- Trims trailing null bytes before parsing
- Detects SET structures and extracts the first certificate
- Parses the clean certificate data to extract subject, issuer, and type

### 3. Updated `splitCertificateChain` Method
Now:
- Trims trailing null bytes
- Detects SET structures vs regular DER sequences
- Uses appropriate extraction method based on structure type

## Certificate Structure on TrusToken

```
File 6F08 (4096 bytes total):
├── Actual data: 2985 bytes
│   ├── SET (tag 0x31) - Certificate Chain Container
│   │   ├── Certificate 1: 852 bytes (SEQUENCE 0x30)
│   │   │   ├── TBSCertificate
│   │   │   ├── SignatureAlgorithm
│   │   │   └── SignatureValue
│   │   ├── Certificate 2: ~1200 bytes (SEQUENCE 0x30)
│   │   └── Certificate 3: ~900 bytes (SEQUENCE 0x30)
└── Padding: 1111 null bytes (0x00)
```

## Testing
After rebuilding both apps:
1. Load certificates from token with PIN
2. The certificate should now parse correctly
3. Subject, issuer, and type should be displayed
4. Certificate can be used for PDF signing

## Key Insights
- TrusToken uses **SET (0x31)** for certificate chains, not SEQUENCE (0x30)
- Each certificate within the SET is a SEQUENCE (0x30)
- Files are padded to 4096 bytes with null bytes
- The first certificate in the chain is typically the user certificate
- Subsequent certificates are intermediate and root CA certificates

## Next Steps
If certificates still don't parse:
1. Check the logs for "Found X certificates in chain"
2. Verify the extracted certificate size (should be 852 bytes)
3. Check if subject/issuer CN extraction is working
4. Test PDF signing with the parsed certificate
