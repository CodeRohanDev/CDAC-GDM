import 'dart:convert';
import 'dart:typed_data';
import 'package:asn1lib/asn1lib.dart';
import '../services/log_service.dart';

/// Parsed X.509 Certificate Information
class CertificateInfo {
  final String commonName;
  final String organization;
  final String organizationalUnit;
  final String country;
  final String state;
  final String locality;
  final String emailAddress;
  
  final String issuerCommonName;
  final String issuerOrganization;
  final String issuerCountry;
  
  final DateTime notBefore;
  final DateTime notAfter;
  
  final String serialNumber;
  final String signatureAlgorithm;
  final String publicKeyAlgorithm;
  final int publicKeySize;
  
  final List<String> keyUsage;
  final List<String> extendedKeyUsage;
  
  final String certificatePem;
  final Uint8List certificateDer;
  final Uint8List publicKey;
  
  final String fingerprint;
  
  // Raw certificate data (Base64) - for displaying without parsing
  final String? rawCertificateData;
  
  /// Get PEM formatted certificate with proper headers and line breaks
  String get pemFormatted {
    // Always regenerate from DER to ensure proper formatting
    // This handles cases where the original PEM has no line breaks
    final base64Cert = base64Encode(certificateDer);
    return '-----BEGIN CERTIFICATE-----\n${_splitIntoLines(base64Cert, 64)}\n-----END CERTIFICATE-----';
  }

  CertificateInfo({
    required this.commonName,
    required this.organization,
    required this.organizationalUnit,
    required this.country,
    required this.state,
    required this.locality,
    required this.emailAddress,
    required this.issuerCommonName,
    required this.issuerOrganization,
    required this.issuerCountry,
    required this.notBefore,
    required this.notAfter,
    required this.serialNumber,
    required this.signatureAlgorithm,
    required this.publicKeyAlgorithm,
    required this.publicKeySize,
    required this.keyUsage,
    required this.extendedKeyUsage,
    required this.certificatePem,
    required this.certificateDer,
    required this.publicKey,
    required this.fingerprint,
    this.rawCertificateData,
  });

  bool get isValid {
    final now = DateTime.now();
    return now.isAfter(notBefore) && now.isBefore(notAfter);
  }

  bool get isExpired => DateTime.now().isAfter(notAfter);
  
  bool get isNotYetValid => DateTime.now().isBefore(notBefore);

  int get daysUntilExpiry {
    return notAfter.difference(DateTime.now()).inDays;
  }

  String get validityStatus {
    if (isNotYetValid) return 'Not Yet Valid';
    if (isExpired) return 'Expired';
    if (daysUntilExpiry < 30) return 'Expiring Soon';
    return 'Valid';
  }

  /// Parse X.509 certificate from Base64 string
  /// Handles both standard X.509 certificates and TLV-wrapped certificate chains
  /// Optional pemFormat parameter can be provided if already formatted by backend
  static CertificateInfo? fromBase64(String base64Cert, {String? pemFormat}) {
    try {
      // The certValue might have JSON escaping or URL encoding
      String cleanBase64 = base64Cert;
      
      final log = LogService();
      log.debug('fromBase64: Input length: ${base64Cert.length}');
      log.debug('fromBase64: First 50 chars: ${base64Cert.substring(0, base64Cert.length > 50 ? 50 : base64Cert.length)}');
      log.debug('fromBase64: Contains backslash: ${base64Cert.contains('\\')}');
      log.debug('fromBase64: Contains %5C: ${base64Cert.contains('%5C')}');
      
      // Remove JSON escape sequences (backslash before characters)
      // In JSON, \/ is an escaped forward slash
      // Use both raw string and regular string to catch all cases
      cleanBase64 = cleanBase64.replaceAll('\\/', '/');  // Literal backslash + forward slash
      cleanBase64 = cleanBase64.replaceAll('\\+', '+');
      cleanBase64 = cleanBase64.replaceAll('\\=', '=');
      
      log.debug('fromBase64: After escape removal, first 50: ${cleanBase64.substring(0, cleanBase64.length > 50 ? 50 : cleanBase64.length)}');
      
      // Try URL decoding if it looks URL-encoded
      if (cleanBase64.contains('%')) {
        try {
          cleanBase64 = Uri.decodeComponent(cleanBase64);
        } catch (e) {
          // Not URL encoded, continue
        }
      }
      
      // IMPORTANT: URL decoding converts '+' to space, but '+' is valid base64
      // Convert spaces back to '+' for proper base64 decoding
      cleanBase64 = cleanBase64.replaceAll(' ', '+');
      
      log.debug('fromBase64: After space fix, first 50: ${cleanBase64.substring(0, cleanBase64.length > 50 ? 50 : cleanBase64.length)}');
      
      // Remove PEM headers if present
      cleanBase64 = cleanBase64
          .replaceAll('-----BEGIN CERTIFICATE-----', '')
          .replaceAll('-----END CERTIFICATE-----', '')
          .replaceAll('\n', '')
          .replaceAll('\r', '')
          .replaceAll(' ', '')
          .trim();

      print('Certificate parsing - Original length: ${base64Cert.length}');
      print('Certificate parsing - Clean base64 length: ${cleanBase64.length}');
      print('Certificate parsing - First 20 chars: ${cleanBase64.substring(0, cleanBase64.length > 20 ? 20 : cleanBase64.length)}');

      // Decode Base64 to DER
      Uint8List derBytes;
      try {
        derBytes = Uint8List.fromList(base64Decode(cleanBase64));
        log.debug('Base64 decode OK - DER bytes: ${derBytes.length}');
        log.debug('First 10 bytes: ${derBytes.take(10).map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}');
      } catch (e) {
        log.error('Base64 decode FAILED: $e');
        log.error('Problematic base64: ${cleanBase64.substring(0, cleanBase64.length > 100 ? 100 : cleanBase64.length)}');
        return null;
      }
      
      // Remove trailing null bytes (padding from token)
      int actualLength = derBytes.length;
      while (actualLength > 0 && derBytes[actualLength - 1] == 0x00) {
        actualLength--;
      }
      if (actualLength < derBytes.length) {
        print('Certificate parsing - Trimmed ${derBytes.length - actualLength} trailing null bytes');
        derBytes = derBytes.sublist(0, actualLength);
      }
      
      // Check if this is a TLV-wrapped certificate chain (starts with 0x31 = SET/SEQUENCE)
      // The token returns certificate files that may have a TLV wrapper
      if (derBytes.isNotEmpty && derBytes[0] == 0x31) {
        print('Certificate data starts with 0x31 (SET), extracting first certificate from chain...');
        final extractedCert = _extractFirstCertificateFromChain(derBytes);
        if (extractedCert != null) {
          print('Extracted certificate: ${extractedCert.length} bytes');
          return fromDer(extractedCert);
        }
      }
      
      // Standard X.509 certificate starts with 0x30 (SEQUENCE)
      if (derBytes.isNotEmpty && derBytes[0] == 0x30) {
        return fromDer(derBytes);
      }
      
      // Try to find a certificate within the data
      print('Searching for embedded certificate (0x30 tag)...');
      final embeddedCert = _findEmbeddedCertificate(derBytes);
      if (embeddedCert != null) {
        print('Found embedded certificate: ${embeddedCert.length} bytes');
        return fromDer(embeddedCert);
      }
      
      print('Could not find valid certificate structure in data');
      return null;
    } catch (e, stackTrace) {
      print('Error parsing certificate from Base64: $e');
      print('Stack trace: $stackTrace');
      return null;
    }
  }
  
  /// Extract the last (end-entity) certificate from a TLV-wrapped certificate chain
  /// Certificate chains typically have: Root CA -> Intermediate CA -> End Entity
  /// We want the end-entity certificate (last one, or the one with shortest validity)
  static Uint8List? _extractFirstCertificateFromChain(Uint8List data) {
    try {
      print('_extractFirstCertificateFromChain: Processing ${data.length} bytes');
      print('_extractFirstCertificateFromChain: First 10 bytes: ${data.take(10).map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}');
      
      int offset = 0;
      
      // Skip the outer SET tag (0x31)
      if (data[offset] != 0x31) {
        print('_extractFirstCertificateFromChain: Not a SET (0x31), got 0x${data[offset].toRadixString(16)}');
        return null;
      }
      offset++;
      
      // Parse length of outer SET
      final outerLength = _parseTlvLength(data, offset);
      if (outerLength == null) {
        print('_extractFirstCertificateFromChain: Failed to parse outer length');
        return null;
      }
      print('_extractFirstCertificateFromChain: Outer SET length: ${outerLength.length}, data starts at offset ${outerLength.nextOffset}');
      offset = outerLength.nextOffset;
      
      // Collect all certificates in the chain
      List<Uint8List> certificates = [];
      
      // Now we should be at the first certificate (SEQUENCE tag 0x30)
      // Look for certificates within the chain - they all start with 0x30
      while (offset < data.length - 10) {
        if (data[offset] == 0x30) {
          // Found a SEQUENCE - this should be a certificate
          final certStart = offset;
          offset++; // Skip tag
          
          final certLength = _parseTlvLength(data, offset);
          if (certLength == null) {
            print('_extractFirstCertificateFromChain: Failed to parse cert length at offset $certStart');
            offset = certStart + 1;
            continue;
          }
          
          final totalCertLength = 1 + (certLength.nextOffset - certStart - 1) + certLength.length;
          final certEnd = certStart + totalCertLength;
          
          print('_extractFirstCertificateFromChain: Found SEQUENCE at $certStart, length: $totalCertLength');
          
          if (certEnd <= data.length) {
            // Extract this certificate
            final cert = data.sublist(certStart, certEnd);
            
            // Verify it looks like a valid certificate by checking structure
            if (_looksLikeCertificate(cert)) {
              print('_extractFirstCertificateFromChain: Valid certificate #${certificates.length + 1} at offset $certStart, length: ${cert.length}');
              certificates.add(cert);
            }
          }
          
          // Move to next potential certificate
          offset = certEnd;
        } else {
          offset++;
        }
      }
      
      print('_extractFirstCertificateFromChain: Found ${certificates.length} certificates in chain');
      
      if (certificates.isEmpty) return null;
      
      // If only one certificate, return it
      if (certificates.length == 1) {
        return certificates.first;
      }
      
      // Try to find the end-entity certificate by parsing each and checking key usage
      // End-entity certificates typically don't have keyCertSign
      for (final certBytes in certificates) {
        try {
          final certInfo = fromDer(certBytes);
          if (certInfo != null) {
            final hasKeyCertSign = certInfo.keyUsage.any((u) => 
                u.toLowerCase().contains('key cert sign'));
            if (!hasKeyCertSign) {
              print('_extractFirstCertificateFromChain: Found end-entity cert: ${certInfo.commonName}');
              return certBytes;
            }
          }
        } catch (e) {
          // Continue to next certificate
        }
      }
      
      // Fallback: return the last certificate (traditional chain order)
      print('_extractFirstCertificateFromChain: Fallback to last certificate');
      return certificates.last;
    } catch (e, stackTrace) {
      print('Error extracting certificate from chain: $e');
      print('Stack trace: $stackTrace');
      return null;
    }
  }
  
  /// Find an embedded X.509 certificate within arbitrary data
  static Uint8List? _findEmbeddedCertificate(Uint8List data) {
    // Search for SEQUENCE tag (0x30) followed by valid length encoding
    for (int i = 0; i < data.length - 10; i++) {
      if (data[i] == 0x30) {
        final lengthInfo = _parseTlvLength(data, i + 1);
        if (lengthInfo != null && lengthInfo.length > 100 && lengthInfo.length < 10000) {
          // Reasonable certificate size
          final totalLength = 1 + (lengthInfo.nextOffset - i - 1) + lengthInfo.length;
          if (i + totalLength <= data.length) {
            final potentialCert = data.sublist(i, i + totalLength);
            if (_looksLikeCertificate(potentialCert)) {
              return potentialCert;
            }
          }
        }
      }
    }
    return null;
  }
  
  /// Check if data looks like a valid X.509 certificate
  static bool _looksLikeCertificate(Uint8List data) {
    if (data.length < 100) return false;
    if (data[0] != 0x30) return false;
    
    try {
      // Try to parse the outer SEQUENCE
      final outerLength = _parseTlvLength(data, 1);
      if (outerLength == null) return false;
      
      // Check for tbsCertificate (should be a SEQUENCE)
      int offset = outerLength.nextOffset;
      if (offset >= data.length || data[offset] != 0x30) return false;
      
      return true;
    } catch (e) {
      return false;
    }
  }
  
  /// Parse TLV length encoding
  static ({int length, int nextOffset})? _parseTlvLength(Uint8List data, int offset) {
    if (offset >= data.length) return null;
    
    int length;
    int nextOffset;
    
    if (data[offset] < 0x80) {
      // Short form: length is in single byte
      length = data[offset];
      nextOffset = offset + 1;
    } else if (data[offset] == 0x81) {
      // Long form: 1 byte length
      if (offset + 1 >= data.length) return null;
      length = data[offset + 1];
      nextOffset = offset + 2;
    } else if (data[offset] == 0x82) {
      // Long form: 2 byte length
      if (offset + 2 >= data.length) return null;
      length = (data[offset + 1] << 8) | data[offset + 2];
      nextOffset = offset + 3;
    } else if (data[offset] == 0x83) {
      // Long form: 3 byte length
      if (offset + 3 >= data.length) return null;
      length = (data[offset + 1] << 16) | (data[offset + 2] << 8) | data[offset + 3];
      nextOffset = offset + 4;
    } else {
      return null;
    }
    
    return (length: length, nextOffset: nextOffset);
  }

  /// Parse X.509 certificate from DER bytes
  static CertificateInfo? fromDer(Uint8List derBytes) {
    final log = LogService();
    try {
      log.debug('fromDer: Parsing ${derBytes.length} bytes');
      log.debug('fromDer: First 5 bytes: ${derBytes.take(5).map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}');
      
      final asn1Parser = ASN1Parser(derBytes);
      final topLevelSeq = asn1Parser.nextObject() as ASN1Sequence;
      
      log.debug('fromDer: Top level sequence has ${topLevelSeq.elements.length} elements');
      
      // Certificate structure: SEQUENCE {
      //   tbsCertificate       TBSCertificate,
      //   signatureAlgorithm   AlgorithmIdentifier,
      //   signatureValue       BIT STRING
      // }
      
      final tbsCertificate = topLevelSeq.elements[0] as ASN1Sequence;
      final signatureAlgorithmSeq = topLevelSeq.elements[1] as ASN1Sequence;
      
      log.debug('fromDer: TBS certificate has ${tbsCertificate.elements.length} elements');
      
      // Parse version (optional, default v1)
      // Version is wrapped in context-specific tag [0] (0xA0)
      int startIndex = 0;
      final firstElement = tbsCertificate.elements[0];
      log.debug('fromDer: First TBS element tag: 0x${firstElement.tag.toRadixString(16)}');
      
      // Check for version tag (context-specific [0] = 0xA0)
      if (firstElement.tag == 0xA0) {
        startIndex = 1; // Skip version
        log.debug('fromDer: Found version tag, skipping');
      }
      
      // Serial number
      final serialNumberObj = tbsCertificate.elements[startIndex] as ASN1Integer;
      final serialNumber = serialNumberObj.intValue.toRadixString(16).toUpperCase();
      
      // Signature algorithm
      startIndex++;
      
      // Issuer
      final issuerSeq = tbsCertificate.elements[startIndex + 1] as ASN1Sequence;
      final issuerInfo = _parseDistinguishedName(issuerSeq);
      
      // Validity
      final validitySeq = tbsCertificate.elements[startIndex + 2] as ASN1Sequence;
      final notBefore = _parseTime(validitySeq.elements[0]);
      final notAfter = _parseTime(validitySeq.elements[1]);
      
      // Subject
      final subjectSeq = tbsCertificate.elements[startIndex + 3] as ASN1Sequence;
      final subjectInfo = _parseDistinguishedName(subjectSeq);
      
      // Subject Public Key Info
      final publicKeyInfoSeq = tbsCertificate.elements[startIndex + 4] as ASN1Sequence;
      final publicKeyAlgorithmSeq = publicKeyInfoSeq.elements[0] as ASN1Sequence;
      final publicKeyBitString = publicKeyInfoSeq.elements[1] as ASN1BitString;
      
      final publicKeyAlgorithm = _parseAlgorithmOid(publicKeyAlgorithmSeq);
      final publicKeyBytes = publicKeyBitString.valueBytes();
      final publicKeySize = _estimateKeySize(publicKeyBytes);
      
      // Extensions (optional) - search for tag 0xA3 in remaining elements
      List<String> keyUsage = [];
      List<String> extendedKeyUsage = [];
      
      log.debug('fromDer: Searching for extensions in ${tbsCertificate.elements.length} TBS elements');
      
      // Search for extensions (tag 0xA3) in all remaining elements
      for (int i = startIndex + 5; i < tbsCertificate.elements.length; i++) {
        final element = tbsCertificate.elements[i];
        log.debug('fromDer: TBS element $i tag: 0x${element.tag.toRadixString(16)}');
        
        if (element.tag == 0xA3) {
          log.debug('fromDer: Found extensions at index $i');
          try {
            // Parse the inner content of the context-specific tag
            final innerParser = ASN1Parser(element.valueBytes());
            final extensionsSeq = innerParser.nextObject() as ASN1Sequence;
            log.debug('fromDer: Extensions sequence has ${extensionsSeq.elements.length} extensions');
            
            final extensions = _parseExtensions(extensionsSeq);
            keyUsage = extensions['keyUsage'] ?? [];
            extendedKeyUsage = extensions['extendedKeyUsage'] ?? [];
            
            log.debug('fromDer: Parsed keyUsage: $keyUsage');
            log.debug('fromDer: Parsed extendedKeyUsage: $extendedKeyUsage');
          } catch (e) {
            log.error('fromDer: Error parsing extensions: $e');
          }
          break;
        }
      }
      
      // Signature algorithm
      final signatureAlgorithm = _parseAlgorithmOid(signatureAlgorithmSeq);
      
      // Create PEM format
      final base64Cert = base64Encode(derBytes);
      final pem = '-----BEGIN CERTIFICATE-----\n${_splitIntoLines(base64Cert, 64)}\n-----END CERTIFICATE-----';
      
      // Compute fingerprint (SHA-256)
      final fingerprint = _computeFingerprint(derBytes);
      
      return CertificateInfo(
        commonName: subjectInfo['CN'] ?? '',
        organization: subjectInfo['O'] ?? '',
        organizationalUnit: subjectInfo['OU'] ?? '',
        country: subjectInfo['C'] ?? '',
        state: subjectInfo['ST'] ?? '',
        locality: subjectInfo['L'] ?? '',
        emailAddress: subjectInfo['E'] ?? '',
        issuerCommonName: issuerInfo['CN'] ?? '',
        issuerOrganization: issuerInfo['O'] ?? '',
        issuerCountry: issuerInfo['C'] ?? '',
        notBefore: notBefore,
        notAfter: notAfter,
        serialNumber: serialNumber,
        signatureAlgorithm: signatureAlgorithm,
        publicKeyAlgorithm: publicKeyAlgorithm,
        publicKeySize: publicKeySize,
        keyUsage: keyUsage,
        extendedKeyUsage: extendedKeyUsage,
        certificatePem: pem,
        certificateDer: derBytes,
        publicKey: publicKeyBytes,
        fingerprint: fingerprint,
      );
    } catch (e, stackTrace) {
      log.error('Error parsing certificate from DER: $e');
      log.error('Stack trace: $stackTrace');
      return null;
    }
  }

  static Map<String, String> _parseDistinguishedName(ASN1Sequence dnSeq) {
    final result = <String, String>{};
    
    for (final element in dnSeq.elements) {
      if (element is ASN1Set) {
        for (final setElement in element.elements) {
          if (setElement is ASN1Sequence && setElement.elements.length >= 2) {
            final oid = setElement.elements[0] as ASN1ObjectIdentifier;
            final value = setElement.elements[1];
            
            String? stringValue;
            if (value is ASN1UTF8String) {
              stringValue = value.utf8StringValue;
            } else if (value is ASN1PrintableString) {
              stringValue = value.stringValue;
            } else if (value is ASN1IA5String) {
              stringValue = value.stringValue;
            }
            
            if (stringValue != null) {
              final key = _oidToName(oid.identifier ?? '');
              result[key] = stringValue;
            }
          }
        }
      }
    }
    
    return result;
  }

  static String _oidToName(String oid) {
    const oidMap = {
      '2.5.4.3': 'CN',   // Common Name
      '2.5.4.10': 'O',   // Organization
      '2.5.4.11': 'OU',  // Organizational Unit
      '2.5.4.6': 'C',    // Country
      '2.5.4.8': 'ST',   // State
      '2.5.4.7': 'L',    // Locality
      '1.2.840.113549.1.9.1': 'E', // Email
    };
    return oidMap[oid] ?? oid;
  }

  static DateTime _parseTime(ASN1Object timeObj) {
    if (timeObj is ASN1GeneralizedTime) {
      return timeObj.dateTimeValue;
    }
    
    // Try to parse as string for UTCTime
    try {
      final bytes = timeObj.valueBytes();
      final timeStr = String.fromCharCodes(bytes);
      
      // Parse UTCTime format: YYMMDDHHMMSSZ
      if (timeStr.length >= 13) {
        final year = int.parse(timeStr.substring(0, 2));
        final fullYear = year >= 50 ? 1900 + year : 2000 + year;
        final month = int.parse(timeStr.substring(2, 4));
        final day = int.parse(timeStr.substring(4, 6));
        final hour = int.parse(timeStr.substring(6, 8));
        final minute = int.parse(timeStr.substring(8, 10));
        final second = int.parse(timeStr.substring(10, 12));
        
        return DateTime.utc(fullYear, month, day, hour, minute, second);
      }
    } catch (e) {
      print('Error parsing time: $e');
    }
    
    return DateTime.now();
  }

  static String _parseAlgorithmOid(ASN1Sequence algSeq) {
    final oid = algSeq.elements[0] as ASN1ObjectIdentifier;
    const algMap = {
      '1.2.840.113549.1.1.1': 'RSA',
      '1.2.840.113549.1.1.5': 'SHA-1 with RSA',
      '1.2.840.113549.1.1.11': 'SHA-256 with RSA',
      '1.2.840.113549.1.1.12': 'SHA-384 with RSA',
      '1.2.840.113549.1.1.13': 'SHA-512 with RSA',
      '1.2.840.10045.2.1': 'EC Public Key',
      '1.2.840.10045.4.3.2': 'ECDSA with SHA-256',
    };
    return algMap[oid.identifier ?? ''] ?? oid.identifier ?? 'Unknown';
  }

  static int _estimateKeySize(Uint8List publicKeyBytes) {
    // Rough estimation based on key length
    if (publicKeyBytes.length > 400) return 4096;
    if (publicKeyBytes.length > 200) return 2048;
    if (publicKeyBytes.length > 100) return 1024;
    return publicKeyBytes.length * 8;
  }

  static Map<String, List<String>> _parseExtensions(ASN1Sequence extensionsSeq) {
    final result = <String, List<String>>{};
    final log = LogService();
    
    log.debug('Parsing ${extensionsSeq.elements.length} extensions');
    
    for (final ext in extensionsSeq.elements) {
      if (ext is ASN1Sequence && ext.elements.isNotEmpty) {
        final oid = ext.elements[0] as ASN1ObjectIdentifier;
        final oidStr = oid.identifier ?? '';
        
        log.debug('Extension OID: $oidStr');
        
        // Key Usage: 2.5.29.15
        if (oidStr == '2.5.29.15') {
          result['keyUsage'] = _parseKeyUsage(ext);
          log.debug('Key Usage: ${result['keyUsage']}');
        }
        // Extended Key Usage: 2.5.29.37
        else if (oidStr == '2.5.29.37') {
          result['extendedKeyUsage'] = _parseExtendedKeyUsage(ext);
          log.debug('Extended Key Usage: ${result['extendedKeyUsage']}');
        }
      }
    }
    
    return result;
  }
  
  /// Parse Key Usage extension (OID 2.5.29.15)
  /// Key Usage is a BIT STRING where each bit represents a specific usage
  static List<String> _parseKeyUsage(ASN1Sequence extSeq) {
    final usages = <String>[];
    
    try {
      // Extension structure: SEQUENCE { OID, [critical], OCTET STRING { BIT STRING } }
      // Find the OCTET STRING containing the actual value
      ASN1OctetString? octetString;
      for (final element in extSeq.elements) {
        if (element is ASN1OctetString) {
          octetString = element;
          break;
        }
      }
      
      if (octetString == null) return usages;
      
      // Parse the BIT STRING inside the OCTET STRING
      final innerParser = ASN1Parser(octetString.valueBytes());
      final bitString = innerParser.nextObject();
      
      if (bitString is ASN1BitString) {
        // Get the raw encoded bytes (includes unused bits count as first byte)
        final rawBytes = bitString.encodedBytes;
        LogService().debug('Key Usage raw bytes: ${rawBytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}');
        
        // BIT STRING encoding: tag (03) + length + unused_bits_count + actual_bits
        // valueBytes() returns just the content after tag+length, so first byte is unused bits count
        final contentBytes = bitString.valueBytes();
        LogService().debug('Key Usage content bytes: ${contentBytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}');
        
        if (contentBytes.length >= 2) {
          // First byte is the number of unused bits in the last byte
          final unusedBits = contentBytes[0];
          // Second byte contains the actual key usage bits
          final keyUsageByte = contentBytes[1];
          
          LogService().debug('Key Usage: unusedBits=$unusedBits, keyUsageByte=0x${keyUsageByte.toRadixString(16)}');
          
          // Key Usage bits (from RFC 5280) - bit 0 is MSB:
          // Bit 0 (0x80): digitalSignature
          // Bit 1 (0x40): nonRepudiation (contentCommitment)
          // Bit 2 (0x20): keyEncipherment
          // Bit 3 (0x10): dataEncipherment
          // Bit 4 (0x08): keyAgreement
          // Bit 5 (0x04): keyCertSign
          // Bit 6 (0x02): cRLSign
          // Bit 7 (0x01): encipherOnly
          
          if (keyUsageByte & 0x80 != 0) usages.add('Digital Signature');
          if (keyUsageByte & 0x40 != 0) usages.add('Non Repudiation');
          if (keyUsageByte & 0x20 != 0) usages.add('Key Encipherment');
          if (keyUsageByte & 0x10 != 0) usages.add('Data Encipherment');
          if (keyUsageByte & 0x08 != 0) usages.add('Key Agreement');
          if (keyUsageByte & 0x04 != 0) usages.add('Key Cert Sign');
          if (keyUsageByte & 0x02 != 0) usages.add('CRL Sign');
          if (keyUsageByte & 0x01 != 0) usages.add('Encipher Only');
          
          // Bit 8 (decipherOnly) is in the second byte if present
          if (contentBytes.length > 2) {
            final byte2 = contentBytes[2];
            if (byte2 & 0x80 != 0) usages.add('Decipher Only');
          }
        }
      }
    } catch (e) {
      LogService().error('Error parsing Key Usage: $e');
    }
    
    return usages;
  }
  
  /// Parse Extended Key Usage extension (OID 2.5.29.37)
  static List<String> _parseExtendedKeyUsage(ASN1Sequence extSeq) {
    final usages = <String>[];
    
    // Extended Key Usage OID mappings
    const ekuOidMap = {
      '1.3.6.1.5.5.7.3.1': 'Server Authentication',
      '1.3.6.1.5.5.7.3.2': 'Client Authentication',
      '1.3.6.1.5.5.7.3.3': 'Code Signing',
      '1.3.6.1.5.5.7.3.4': 'Email Protection',
      '1.3.6.1.5.5.7.3.8': 'Time Stamping',
      '1.3.6.1.5.5.7.3.9': 'OCSP Signing',
      '1.3.6.1.4.1.311.10.3.4': 'Document Signing',
      '2.16.840.1.113730.4.1': 'Netscape SGC',
      '1.3.6.1.4.1.311.10.3.3': 'Microsoft SGC',
      '1.3.6.1.4.1.311.20.2.2': 'Smart Card Logon',
      '1.2.840.113583.1.1.5': 'Adobe PDF Signing',
    };
    
    try {
      // Find the OCTET STRING containing the actual value
      ASN1OctetString? octetString;
      for (final element in extSeq.elements) {
        if (element is ASN1OctetString) {
          octetString = element;
          break;
        }
      }
      
      if (octetString == null) return usages;
      
      // Parse the SEQUENCE of OIDs inside the OCTET STRING
      final innerParser = ASN1Parser(octetString.valueBytes());
      final ekuSeq = innerParser.nextObject();
      
      if (ekuSeq is ASN1Sequence) {
        for (final element in ekuSeq.elements) {
          if (element is ASN1ObjectIdentifier) {
            final oidStr = element.identifier ?? '';
            final usage = ekuOidMap[oidStr] ?? oidStr;
            usages.add(usage);
          }
        }
      }
    } catch (e) {
      LogService().error('Error parsing Extended Key Usage: $e');
    }
    
    return usages;
  }

  static String _computeFingerprint(Uint8List derBytes) {
    // Simple hex representation of first 16 bytes
    final preview = derBytes.take(16).map((b) => b.toRadixString(16).padLeft(2, '0')).join(':').toUpperCase();
    return preview;
  }

  static String _splitIntoLines(String text, int lineLength) {
    final buffer = StringBuffer();
    for (int i = 0; i < text.length; i += lineLength) {
      final end = (i + lineLength < text.length) ? i + lineLength : text.length;
      buffer.writeln(text.substring(i, end));
    }
    return buffer.toString().trim();
  }
  
  /// Convert raw Base64 to PEM format
  static String toPemFormat(String base64Cert) {
    // Remove any existing PEM headers
    String cleanBase64 = base64Cert
        .replaceAll('-----BEGIN CERTIFICATE-----', '')
        .replaceAll('-----END CERTIFICATE-----', '')
        .replaceAll('\n', '')
        .replaceAll('\r', '')
        .replaceAll(' ', '')
        .trim();
    
    // Split into 64-character lines
    return '-----BEGIN CERTIFICATE-----\n${_splitIntoLines(cleanBase64, 64)}\n-----END CERTIFICATE-----';
  }
}
