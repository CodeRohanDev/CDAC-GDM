import 'dart:convert';
import 'dart:typed_data';
import 'package:asn1lib/asn1lib.dart';
import '../services/log_service.dart';

/// ASN.1 Certificate Decoder
/// Converts PEM to DER and decodes X.509 certificate structure
class ASN1CertificateDecoder {
  static final _log = LogService();
  
  /// Convert PEM format to DER bytes
  static Uint8List pemToDer(String pem) {
    // Remove PEM headers and whitespace
    String base64Content = pem
        .replaceAll('-----BEGIN CERTIFICATE-----', '')
        .replaceAll('-----END CERTIFICATE-----', '')
        .replaceAll('\n', '')
        .replaceAll('\r', '')
        .replaceAll(' ', '')
        .trim();
    
    print('pemToDer: base64 length = ${base64Content.length}');
    print('pemToDer: first 50 chars = ${base64Content.substring(0, base64Content.length > 50 ? 50 : base64Content.length)}');
    
    // Fix excessive padding (common issue with token-stored certificates)
    base64Content = base64Content.replaceAll(RegExp(r'=+$'), '');
    final remainder = base64Content.length % 4;
    if (remainder > 0) {
      base64Content += '=' * (4 - remainder);
    }
    
    // Decode Base64 to get DER bytes
    final derBytes = Uint8List.fromList(base64Decode(base64Content));
    print('pemToDer: DER bytes = ${derBytes.length}, first 10 bytes: ${derBytes.take(10).map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}');
    
    return derBytes;
  }
  
  /// Convert DER bytes to PEM format
  static String derToPem(Uint8List der) {
    final base64Content = base64Encode(der);
    final lines = <String>[];
    
    // Split into 64-character lines
    for (int i = 0; i < base64Content.length; i += 64) {
      final end = (i + 64 < base64Content.length) ? i + 64 : base64Content.length;
      lines.add(base64Content.substring(i, end));
    }
    
    return '-----BEGIN CERTIFICATE-----\n${lines.join('\n')}\n-----END CERTIFICATE-----';
  }
  
  /// Decode certificate and return structured ASN.1 tree
  static ASN1DecodedCertificate? decode(String pemOrBase64) {
    try {
      print('ASN1CertificateDecoder.decode: input length = ${pemOrBase64.length}');
      Uint8List derBytes;
      
      // Check if it's PEM format
      if (pemOrBase64.contains('-----BEGIN CERTIFICATE-----')) {
        print('ASN1CertificateDecoder.decode: Detected PEM format');
        
        // Clean up base64 content
        String base64Content = pemOrBase64
            .replaceAll('-----BEGIN CERTIFICATE-----', '')
            .replaceAll('-----END CERTIFICATE-----', '')
            .replaceAll('\n', '')
            .replaceAll('\r', '')
            .replaceAll(' ', '')
            .trim();
        
        // Fix excessive padding (common issue with token data)
        base64Content = base64Content.replaceAll(RegExp(r'=+$'), '');
        final remainder = base64Content.length % 4;
        if (remainder > 0) {
          base64Content += '=' * (4 - remainder);
        }
        
        derBytes = Uint8List.fromList(base64Decode(base64Content));
        print('ASN1CertificateDecoder.decode: Decoded ${derBytes.length} bytes from PEM');
      } else {
        print('ASN1CertificateDecoder.decode: Assuming raw base64');
        // Assume it's Base64 DER
        String cleanBase64 = pemOrBase64.replaceAll('\n', '').replaceAll('\r', '').replaceAll(' ', '').trim();
        
        // Fix excessive padding
        cleanBase64 = cleanBase64.replaceAll(RegExp(r'=+$'), '');
        final remainder = cleanBase64.length % 4;
        if (remainder > 0) {
          cleanBase64 += '=' * (4 - remainder);
        }
        
        derBytes = Uint8List.fromList(base64Decode(cleanBase64));
        print('ASN1CertificateDecoder.decode: Decoded ${derBytes.length} bytes from base64');
      }
      
      // Remove trailing null bytes (common padding from token storage)
      int actualLength = derBytes.length;
      while (actualLength > 0 && derBytes[actualLength - 1] == 0x00) {
        actualLength--;
      }
      if (actualLength < derBytes.length) {
        print('ASN1CertificateDecoder.decode: Trimmed ${derBytes.length - actualLength} trailing null bytes');
        derBytes = derBytes.sublist(0, actualLength);
      }
      
      return decodeFromDer(derBytes);
    } catch (e, stack) {
      print('ASN1CertificateDecoder.decode error: $e');
      print('Stack: $stack');
      return null;
    }
  }
  
  /// Decode certificate from DER bytes
  /// Handles both single certificates (starting with 0x30) and certificate chains (starting with 0x31)
  static ASN1DecodedCertificate? decodeFromDer(Uint8List derBytes) {
    try {
      _log.debug('decodeFromDer called with ${derBytes.length} bytes, first byte: 0x${derBytes.isNotEmpty ? derBytes[0].toRadixString(16) : "empty"}');
      print('ASN1CertificateDecoder.decodeFromDer: ${derBytes.length} bytes, first 20 bytes: ${derBytes.take(20).map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}');
      
      // Check if this is a certificate chain (starts with 0x31 = SET)
      if (derBytes.isNotEmpty && derBytes[0] == 0x31) {
        _log.info('Detected certificate chain (SET), extracting certificates...');
        print('ASN1CertificateDecoder: Detected certificate chain (0x31)');
        final extractedCert = _extractFirstCertificateFromChain(derBytes);
        if (extractedCert != null) {
          print('ASN1CertificateDecoder: Extracted certificate: ${extractedCert.length} bytes');
          return decodeFromDer(extractedCert); // Recursively decode the extracted certificate
        }
        print('ASN1CertificateDecoder: Failed to extract certificate from chain');
        return null;
      }
      
      // Standard certificate starts with 0x30 (SEQUENCE)
      if (derBytes.isEmpty || derBytes[0] != 0x30) {
        print('ASN1CertificateDecoder: Invalid certificate - expected SEQUENCE (0x30), got 0x${derBytes.isNotEmpty ? derBytes[0].toRadixString(16) : "empty"}');
        return null;
      }
      
      print('ASN1CertificateDecoder: Parsing standard certificate (0x30)');
      final parser = ASN1Parser(derBytes);
      final certificate = parser.nextObject() as ASN1Sequence;
      print('ASN1CertificateDecoder: Certificate sequence has ${certificate.elements.length} elements');
      
      // X.509 Certificate Structure:
      // Certificate ::= SEQUENCE {
      //   tbsCertificate       TBSCertificate,
      //   signatureAlgorithm   AlgorithmIdentifier,
      //   signatureValue       BIT STRING
      // }
      
      if (certificate.elements.length < 3) {
        print('ASN1CertificateDecoder: Invalid certificate structure - expected 3 elements, got ${certificate.elements.length}');
        return null;
      }
      
      final tbsCertificate = certificate.elements[0] as ASN1Sequence;
      final signatureAlgorithm = certificate.elements[1] as ASN1Sequence;
      final signatureValue = certificate.elements[2] as ASN1BitString;
      
      // Parse TBS Certificate
      final tbsDecoded = _decodeTBSCertificate(tbsCertificate);
      
      // Parse Signature Algorithm
      final sigAlgOid = (signatureAlgorithm.elements[0] as ASN1ObjectIdentifier).identifier ?? '';
      
      return ASN1DecodedCertificate(
        derBytes: derBytes,
        pemFormat: derToPem(derBytes),
        version: tbsDecoded.version,
        serialNumber: tbsDecoded.serialNumber,
        signatureAlgorithm: _oidToAlgorithmName(sigAlgOid),
        signatureAlgorithmOid: sigAlgOid,
        issuer: tbsDecoded.issuer,
        validity: tbsDecoded.validity,
        subject: tbsDecoded.subject,
        publicKeyInfo: tbsDecoded.publicKeyInfo,
        extensions: tbsDecoded.extensions,
        signatureValue: signatureValue.valueBytes(),
        rawASN1Tree: _buildASN1Tree(certificate, 0),
      );
    } catch (e, stack) {
      print('ASN1CertificateDecoder.decodeFromDer error: $e');
      print('Stack: $stack');
      return null;
    }
  }
  
  /// Decode TBS (To Be Signed) Certificate
  static _TBSCertificateDecoded _decodeTBSCertificate(ASN1Sequence tbs) {
    int idx = 0;
    int version = 1; // Default v1
    
    // Check for explicit version tag [0]
    if (tbs.elements[0].tag == 0xA0) {
      final versionParser = ASN1Parser(tbs.elements[0].valueBytes());
      final versionInt = versionParser.nextObject() as ASN1Integer;
      version = versionInt.intValue.toInt() + 1; // v1=0, v2=1, v3=2
      idx++;
    }
    
    // Serial Number
    final serialNumber = (tbs.elements[idx] as ASN1Integer).intValue.toRadixString(16).toUpperCase();
    idx++;
    
    // Signature Algorithm (in TBS)
    idx++;
    
    // Issuer
    final issuer = _parseDistinguishedName(tbs.elements[idx] as ASN1Sequence);
    idx++;
    
    // Validity
    final validitySeq = tbs.elements[idx] as ASN1Sequence;
    final notBefore = _parseTime(validitySeq.elements[0]);
    final notAfter = _parseTime(validitySeq.elements[1]);
    idx++;
    
    // Subject
    final subject = _parseDistinguishedName(tbs.elements[idx] as ASN1Sequence);
    idx++;
    
    // Subject Public Key Info
    final publicKeyInfo = _parsePublicKeyInfo(tbs.elements[idx] as ASN1Sequence);
    idx++;
    
    // Extensions (optional, v3 only)
    List<ASN1Extension> extensions = [];
    for (int i = idx; i < tbs.elements.length; i++) {
      if (tbs.elements[i].tag == 0xA3) {
        final extParser = ASN1Parser(tbs.elements[i].valueBytes());
        final extSeq = extParser.nextObject() as ASN1Sequence;
        extensions = _parseExtensions(extSeq);
        break;
      }
    }
    
    return _TBSCertificateDecoded(
      version: version,
      serialNumber: serialNumber,
      issuer: issuer,
      validity: ASN1Validity(notBefore: notBefore, notAfter: notAfter),
      subject: subject,
      publicKeyInfo: publicKeyInfo,
      extensions: extensions,
    );
  }

  /// Parse Distinguished Name (Issuer/Subject)
  static ASN1DistinguishedName _parseDistinguishedName(ASN1Sequence dnSeq) {
    final attributes = <String, String>{};
    final rawRdns = <ASN1RDN>[];
    
    for (final element in dnSeq.elements) {
      if (element is ASN1Set) {
        for (final setElement in element.elements) {
          if (setElement is ASN1Sequence && setElement.elements.length >= 2) {
            final oid = (setElement.elements[0] as ASN1ObjectIdentifier).identifier ?? '';
            final valueObj = setElement.elements[1];
            
            String value = '';
            if (valueObj is ASN1UTF8String) {
              value = valueObj.utf8StringValue;
            } else if (valueObj is ASN1PrintableString) {
              value = valueObj.stringValue;
            } else if (valueObj is ASN1IA5String) {
              value = valueObj.stringValue;
            } else {
              value = String.fromCharCodes(valueObj.valueBytes());
            }
            
            final name = _oidToAttributeName(oid);
            attributes[name] = value;
            rawRdns.add(ASN1RDN(oid: oid, name: name, value: value));
          }
        }
      }
    }
    
    return ASN1DistinguishedName(
      commonName: attributes['CN'] ?? '',
      organization: attributes['O'] ?? '',
      organizationalUnit: attributes['OU'] ?? '',
      country: attributes['C'] ?? '',
      state: attributes['ST'] ?? '',
      locality: attributes['L'] ?? '',
      email: attributes['E'] ?? '',
      rawRdns: rawRdns,
    );
  }
  
  /// Parse Public Key Info
  static ASN1PublicKeyInfo _parsePublicKeyInfo(ASN1Sequence pkiSeq) {
    final algorithmSeq = pkiSeq.elements[0] as ASN1Sequence;
    final publicKeyBits = pkiSeq.elements[1] as ASN1BitString;
    
    final algorithmOid = (algorithmSeq.elements[0] as ASN1ObjectIdentifier).identifier ?? '';
    String? curveOid;
    
    // For EC keys, second element is the curve OID
    if (algorithmSeq.elements.length > 1 && algorithmSeq.elements[1] is ASN1ObjectIdentifier) {
      curveOid = (algorithmSeq.elements[1] as ASN1ObjectIdentifier).identifier;
    }
    
    final publicKeyBytes = publicKeyBits.valueBytes();
    final keySize = _estimateKeySize(algorithmOid, publicKeyBytes);
    
    return ASN1PublicKeyInfo(
      algorithmOid: algorithmOid,
      algorithmName: _oidToAlgorithmName(algorithmOid),
      curveOid: curveOid,
      curveName: curveOid != null ? _oidToCurveName(curveOid) : null,
      keySize: keySize,
      publicKeyBytes: publicKeyBytes,
    );
  }
  
  /// Parse Extensions
  static List<ASN1Extension> _parseExtensions(ASN1Sequence extSeq) {
    final extensions = <ASN1Extension>[];
    
    for (final ext in extSeq.elements) {
      if (ext is ASN1Sequence && ext.elements.isNotEmpty) {
        final oid = (ext.elements[0] as ASN1ObjectIdentifier).identifier ?? '';
        bool critical = false;
        Uint8List valueBytes;
        
        if (ext.elements.length == 3) {
          // Has critical flag
          if (ext.elements[1] is ASN1Boolean) {
            critical = (ext.elements[1] as ASN1Boolean).booleanValue;
          }
          valueBytes = (ext.elements[2] as ASN1OctetString).valueBytes();
        } else {
          valueBytes = (ext.elements[1] as ASN1OctetString).valueBytes();
        }
        
        final parsedValue = _parseExtensionValue(oid, valueBytes);
        
        extensions.add(ASN1Extension(
          oid: oid,
          name: _oidToExtensionName(oid),
          critical: critical,
          valueBytes: valueBytes,
          parsedValue: parsedValue,
        ));
      }
    }
    
    return extensions;
  }
  
  /// Parse extension value based on OID
  static dynamic _parseExtensionValue(String oid, Uint8List valueBytes) {
    try {
      switch (oid) {
        case '2.5.29.15': // Key Usage
          return _parseKeyUsage(valueBytes);
        case '2.5.29.37': // Extended Key Usage
          return _parseExtendedKeyUsage(valueBytes);
        case '2.5.29.17': // Subject Alternative Name
          return _parseSubjectAltName(valueBytes);
        case '2.5.29.19': // Basic Constraints
          return _parseBasicConstraints(valueBytes);
        case '2.5.29.14': // Subject Key Identifier
          return _parseSubjectKeyIdentifier(valueBytes);
        case '2.5.29.35': // Authority Key Identifier
          return _parseAuthorityKeyIdentifier(valueBytes);
        default:
          return valueBytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
      }
    } catch (e) {
      return 'Parse error: $e';
    }
  }
  
  /// Parse Key Usage extension
  static List<String> _parseKeyUsage(Uint8List valueBytes) {
    final usages = <String>[];
    final parser = ASN1Parser(valueBytes);
    final bitString = parser.nextObject() as ASN1BitString;
    final bits = bitString.valueBytes();
    
    if (bits.length >= 2) {
      final keyUsageByte = bits[1];
      if (keyUsageByte & 0x80 != 0) usages.add('Digital Signature');
      if (keyUsageByte & 0x40 != 0) usages.add('Non Repudiation');
      if (keyUsageByte & 0x20 != 0) usages.add('Key Encipherment');
      if (keyUsageByte & 0x10 != 0) usages.add('Data Encipherment');
      if (keyUsageByte & 0x08 != 0) usages.add('Key Agreement');
      if (keyUsageByte & 0x04 != 0) usages.add('Key Cert Sign');
      if (keyUsageByte & 0x02 != 0) usages.add('CRL Sign');
      if (keyUsageByte & 0x01 != 0) usages.add('Encipher Only');
    }
    
    return usages;
  }
  
  /// Parse Extended Key Usage extension
  static List<String> _parseExtendedKeyUsage(Uint8List valueBytes) {
    final usages = <String>[];
    final parser = ASN1Parser(valueBytes);
    final seq = parser.nextObject() as ASN1Sequence;
    
    for (final element in seq.elements) {
      if (element is ASN1ObjectIdentifier) {
        usages.add(_oidToEkuName(element.identifier ?? ''));
      }
    }
    
    return usages;
  }
  
  /// Parse Subject Alternative Name
  static List<String> _parseSubjectAltName(Uint8List valueBytes) {
    final names = <String>[];
    final parser = ASN1Parser(valueBytes);
    final seq = parser.nextObject() as ASN1Sequence;
    
    for (final element in seq.elements) {
      final tag = element.tag & 0x1F;
      final value = String.fromCharCodes(element.valueBytes());
      
      switch (tag) {
        case 1: names.add('Email: $value'); break;
        case 2: names.add('DNS: $value'); break;
        case 6: names.add('URI: $value'); break;
        case 7: names.add('IP: ${_formatIP(element.valueBytes())}'); break;
        default: names.add('[$tag]: $value');
      }
    }
    
    return names;
  }
  
  /// Parse Basic Constraints
  static Map<String, dynamic> _parseBasicConstraints(Uint8List valueBytes) {
    final result = <String, dynamic>{'isCA': false};
    final parser = ASN1Parser(valueBytes);
    final seq = parser.nextObject() as ASN1Sequence;
    
    if (seq.elements.isNotEmpty && seq.elements[0] is ASN1Boolean) {
      result['isCA'] = (seq.elements[0] as ASN1Boolean).booleanValue;
    }
    if (seq.elements.length > 1 && seq.elements[1] is ASN1Integer) {
      result['pathLength'] = (seq.elements[1] as ASN1Integer).intValue.toInt();
    }
    
    return result;
  }
  
  /// Parse Subject Key Identifier
  static String _parseSubjectKeyIdentifier(Uint8List valueBytes) {
    final parser = ASN1Parser(valueBytes);
    final octetString = parser.nextObject() as ASN1OctetString;
    return octetString.valueBytes().map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase()).join(':');
  }
  
  /// Parse Authority Key Identifier
  static Map<String, String> _parseAuthorityKeyIdentifier(Uint8List valueBytes) {
    final result = <String, String>{};
    final parser = ASN1Parser(valueBytes);
    final seq = parser.nextObject() as ASN1Sequence;
    
    for (final element in seq.elements) {
      if (element.tag == 0x80) {
        result['keyIdentifier'] = element.valueBytes().map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase()).join(':');
      }
    }
    
    return result;
  }

  /// Build ASN.1 tree for display
  static ASN1Node _buildASN1Tree(ASN1Object obj, int depth) {
    final tag = obj.tag;
    final tagName = _getTagName(tag);
    final length = obj.valueBytes().length;
    
    if (obj is ASN1Sequence) {
      return ASN1Node(
        tag: tag,
        tagName: tagName,
        length: length,
        value: null,
        children: obj.elements.map((e) => _buildASN1Tree(e, depth + 1)).toList(),
      );
    } else if (obj is ASN1Set) {
      return ASN1Node(
        tag: tag,
        tagName: tagName,
        length: length,
        value: null,
        children: obj.elements.map((e) => _buildASN1Tree(e, depth + 1)).toList(),
      );
    } else {
      return ASN1Node(
        tag: tag,
        tagName: tagName,
        length: length,
        value: _formatValue(obj),
        children: [],
      );
    }
  }
  
  /// Extract the first/end-entity certificate from a certificate chain
  /// Certificate chains are wrapped in a SET (0x31) and contain multiple SEQUENCE (0x30) certificates
  static Uint8List? _extractFirstCertificateFromChain(Uint8List chainData) {
    try {
      _log.debug('Chain data length: ${chainData.length}');
      _log.debug('First 20 bytes: ${chainData.take(20).map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}');
      
      int offset = 0;
      
      // Skip the outer SET tag (0x31)
      if (chainData[offset] != 0x31) {
        _log.error('Not a SET, tag is 0x${chainData[offset].toRadixString(16)}');
        return null;
      }
      offset++;
      
      // Parse length of outer SET
      final outerLength = _parseTlvLength(chainData, offset);
      if (outerLength == null) {
        _log.error('Failed to parse outer SET length');
        return null;
      }
      _log.debug('Outer SET declared length: ${outerLength.length}, content starts at offset ${outerLength.nextOffset}');
      offset = outerLength.nextOffset;
      
      // Use actual data length (may be less than declared due to null trimming)
      final actualDataEnd = chainData.length;
      _log.debug('Actual data end: $actualDataEnd (declared would be ${outerLength.nextOffset + outerLength.length})');
      
      // The content might start with another wrapper or directly with certificates
      // Check what's at the current position
      _log.debug('Content starts with tag 0x${chainData[offset].toRadixString(16)}');
      
      // Collect all certificates in the chain
      List<Uint8List> certificates = [];
      
      // Look for certificates (SEQUENCE tag 0x30) within the chain
      // Use actual data length, not declared length (which may include padding)
      while (offset < actualDataEnd - 10) {
        final currentTag = chainData[offset];
        
        if (currentTag == 0x30) {
          final certStart = offset;
          offset++; // Move past the tag
          
          final certLength = _parseTlvLength(chainData, offset); // Parse length
          if (certLength == null) {
            _log.warning('Failed to parse cert length at offset $certStart');
            offset = certStart + 1;
            continue;
          }
          
          // Total length = tag (1 byte) + length encoding bytes + content length
          final lengthFieldSize = certLength.nextOffset - offset; // Size of length encoding
          final totalCertLength = 1 + lengthFieldSize + certLength.length; // tag + length_field + content
          final certEnd = certStart + totalCertLength;
          
          _log.debug('Found SEQUENCE at $certStart, content length: ${certLength.length}, length field: $lengthFieldSize bytes, total: $totalCertLength, certEnd: $certEnd');
          
          if (certEnd <= actualDataEnd) {
            final cert = chainData.sublist(certStart, certEnd);
            
            // Verify it looks like a valid certificate (has at least 3 elements in the sequence)
            if (cert.length > 100) {
              certificates.add(cert);
              _log.success('Added certificate #${certificates.length}, ${cert.length} bytes');
              _log.debug('Certificate first 20 bytes: ${cert.take(20).map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}');
            }
          } else {
            _log.warning('Certificate extends beyond data (certEnd=$certEnd > actualDataEnd=$actualDataEnd), stopping');
            break;
          }
          
          offset = certEnd;
        } else if (currentTag == 0x00) {
          // Skip null padding bytes
          offset++;
        } else {
          _log.debug('Skipping unknown tag 0x${currentTag.toRadixString(16)} at offset $offset');
          offset++;
        }
      }
      
      _log.info('Found ${certificates.length} certificates in chain');
      
      if (certificates.isEmpty) return null;
      
      // Return the last certificate (typically the end-entity certificate)
      // In certificate chains: Root CA -> Intermediate CA -> End Entity
      return certificates.last;
    } catch (e, stack) {
      _log.error('Error extracting certificate from chain: $e');
      _log.error('Stack: $stack');
      return null;
    }
  }
  
  /// Parse TLV length encoding
  static ({int length, int nextOffset})? _parseTlvLength(Uint8List data, int offset) {
    if (offset >= data.length) return null;
    
    final firstByte = data[offset];
    
    if (firstByte < 0x80) {
      return (length: firstByte, nextOffset: offset + 1);
    } else if (firstByte == 0x81) {
      if (offset + 1 >= data.length) return null;
      return (length: data[offset + 1], nextOffset: offset + 2);
    } else if (firstByte == 0x82) {
      if (offset + 2 >= data.length) return null;
      final length = (data[offset + 1] << 8) | data[offset + 2];
      return (length: length, nextOffset: offset + 3);
    } else if (firstByte == 0x83) {
      if (offset + 3 >= data.length) return null;
      final length = (data[offset + 1] << 16) | (data[offset + 2] << 8) | data[offset + 3];
      return (length: length, nextOffset: offset + 4);
    }
    
    return null;
  }
  
  static String _getTagName(int tag) {
    const tagNames = {
      0x01: 'BOOLEAN',
      0x02: 'INTEGER',
      0x03: 'BIT STRING',
      0x04: 'OCTET STRING',
      0x05: 'NULL',
      0x06: 'OBJECT IDENTIFIER',
      0x0C: 'UTF8String',
      0x13: 'PrintableString',
      0x14: 'T61String',
      0x16: 'IA5String',
      0x17: 'UTCTime',
      0x18: 'GeneralizedTime',
      0x30: 'SEQUENCE',
      0x31: 'SET',
      0xA0: '[0] (Version)',
      0xA3: '[3] (Extensions)',
    };
    return tagNames[tag] ?? 'Tag 0x${tag.toRadixString(16).toUpperCase()}';
  }
  
  static String _formatValue(ASN1Object obj) {
    if (obj is ASN1Integer) {
      final val = obj.intValue;
      if (val.bitLength > 32) {
        return '0x${val.toRadixString(16).toUpperCase()}';
      }
      return val.toString();
    } else if (obj is ASN1ObjectIdentifier) {
      final oid = obj.identifier ?? '';
      final name = _oidToAnyName(oid);
      return name != oid ? '$oid ($name)' : oid;
    } else if (obj is ASN1UTF8String) {
      return obj.utf8StringValue;
    } else if (obj is ASN1PrintableString) {
      return obj.stringValue;
    } else if (obj is ASN1IA5String) {
      return obj.stringValue;
    } else if (obj is ASN1Boolean) {
      return obj.booleanValue.toString();
    } else if (obj is ASN1BitString) {
      final bytes = obj.valueBytes();
      if (bytes.length <= 20) {
        return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
      }
      return '${bytes.length} bytes';
    } else if (obj is ASN1OctetString) {
      final bytes = obj.valueBytes();
      if (bytes.length <= 20) {
        return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
      }
      return '${bytes.length} bytes';
    } else {
      // Try to decode as string
      try {
        final bytes = obj.valueBytes();
        if (bytes.every((b) => b >= 32 && b < 127)) {
          return String.fromCharCodes(bytes);
        }
        if (bytes.length <= 20) {
          return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
        }
        return '${bytes.length} bytes';
      } catch (e) {
        return '${obj.valueBytes().length} bytes';
      }
    }
  }
  
  static DateTime _parseTime(ASN1Object timeObj) {
    try {
      final bytes = timeObj.valueBytes();
      final timeStr = String.fromCharCodes(bytes);
      
      if (timeObj.tag == 0x17) {
        // UTCTime: YYMMDDHHMMSSZ
        final year = int.parse(timeStr.substring(0, 2));
        final fullYear = year >= 50 ? 1900 + year : 2000 + year;
        return DateTime.utc(
          fullYear,
          int.parse(timeStr.substring(2, 4)),
          int.parse(timeStr.substring(4, 6)),
          int.parse(timeStr.substring(6, 8)),
          int.parse(timeStr.substring(8, 10)),
          int.parse(timeStr.substring(10, 12)),
        );
      } else {
        // GeneralizedTime: YYYYMMDDHHMMSSZ
        return DateTime.utc(
          int.parse(timeStr.substring(0, 4)),
          int.parse(timeStr.substring(4, 6)),
          int.parse(timeStr.substring(6, 8)),
          int.parse(timeStr.substring(8, 10)),
          int.parse(timeStr.substring(10, 12)),
          int.parse(timeStr.substring(12, 14)),
        );
      }
    } catch (e) {
      return DateTime.now();
    }
  }
  
  static int _estimateKeySize(String algorithmOid, Uint8List keyBytes) {
    if (algorithmOid == '1.2.840.113549.1.1.1') {
      // RSA
      if (keyBytes.length > 400) return 4096;
      if (keyBytes.length > 200) return 2048;
      if (keyBytes.length > 100) return 1024;
      return 512;
    } else if (algorithmOid == '1.2.840.10045.2.1') {
      // EC
      if (keyBytes.length > 90) return 384;
      if (keyBytes.length > 60) return 256;
      return 192;
    }
    return keyBytes.length * 8;
  }
  
  static String _formatIP(Uint8List bytes) {
    if (bytes.length == 4) {
      return bytes.join('.');
    } else if (bytes.length == 16) {
      final parts = <String>[];
      for (int i = 0; i < 16; i += 2) {
        parts.add(((bytes[i] << 8) | bytes[i + 1]).toRadixString(16));
      }
      return parts.join(':');
    }
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(':');
  }
  
  // OID Mappings
  static String _oidToAttributeName(String oid) {
    const map = {
      '2.5.4.3': 'CN',
      '2.5.4.6': 'C',
      '2.5.4.7': 'L',
      '2.5.4.8': 'ST',
      '2.5.4.10': 'O',
      '2.5.4.11': 'OU',
      '1.2.840.113549.1.9.1': 'E',
      '2.5.4.5': 'serialNumber',
      '2.5.4.4': 'SN',
      '2.5.4.42': 'GN',
    };
    return map[oid] ?? oid;
  }
  
  static String _oidToAlgorithmName(String oid) {
    const map = {
      '1.2.840.113549.1.1.1': 'RSA',
      '1.2.840.113549.1.1.5': 'SHA-1 with RSA',
      '1.2.840.113549.1.1.11': 'SHA-256 with RSA',
      '1.2.840.113549.1.1.12': 'SHA-384 with RSA',
      '1.2.840.113549.1.1.13': 'SHA-512 with RSA',
      '1.2.840.10045.2.1': 'EC Public Key',
      '1.2.840.10045.4.3.2': 'ECDSA with SHA-256',
      '1.2.840.10045.4.3.3': 'ECDSA with SHA-384',
      '1.2.840.10045.4.3.4': 'ECDSA with SHA-512',
    };
    return map[oid] ?? oid;
  }
  
  static String _oidToCurveName(String oid) {
    const map = {
      '1.2.840.10045.3.1.7': 'P-256 (secp256r1)',
      '1.3.132.0.34': 'P-384 (secp384r1)',
      '1.3.132.0.35': 'P-521 (secp521r1)',
    };
    return map[oid] ?? oid;
  }
  
  static String _oidToExtensionName(String oid) {
    const map = {
      '2.5.29.14': 'Subject Key Identifier',
      '2.5.29.15': 'Key Usage',
      '2.5.29.17': 'Subject Alternative Name',
      '2.5.29.19': 'Basic Constraints',
      '2.5.29.31': 'CRL Distribution Points',
      '2.5.29.32': 'Certificate Policies',
      '2.5.29.35': 'Authority Key Identifier',
      '2.5.29.37': 'Extended Key Usage',
      '1.3.6.1.5.5.7.1.1': 'Authority Info Access',
    };
    return map[oid] ?? oid;
  }
  
  static String _oidToEkuName(String oid) {
    const map = {
      '1.3.6.1.5.5.7.3.1': 'Server Authentication',
      '1.3.6.1.5.5.7.3.2': 'Client Authentication',
      '1.3.6.1.5.5.7.3.3': 'Code Signing',
      '1.3.6.1.5.5.7.3.4': 'Email Protection',
      '1.3.6.1.5.5.7.3.8': 'Time Stamping',
      '1.3.6.1.5.5.7.3.9': 'OCSP Signing',
      '1.3.6.1.4.1.311.10.3.4': 'Document Signing',
      '1.3.6.1.4.1.311.20.2.2': 'Smart Card Logon',
      '1.2.840.113583.1.1.5': 'Adobe PDF Signing',
    };
    return map[oid] ?? oid;
  }
  
  static String _oidToAnyName(String oid) {
    // Try all mappings
    var name = _oidToAlgorithmName(oid);
    if (name != oid) return name;
    name = _oidToExtensionName(oid);
    if (name != oid) return name;
    name = _oidToEkuName(oid);
    if (name != oid) return name;
    name = _oidToCurveName(oid);
    return name;
  }
}


// Data Classes

class _TBSCertificateDecoded {
  final int version;
  final String serialNumber;
  final ASN1DistinguishedName issuer;
  final ASN1Validity validity;
  final ASN1DistinguishedName subject;
  final ASN1PublicKeyInfo publicKeyInfo;
  final List<ASN1Extension> extensions;
  
  _TBSCertificateDecoded({
    required this.version,
    required this.serialNumber,
    required this.issuer,
    required this.validity,
    required this.subject,
    required this.publicKeyInfo,
    required this.extensions,
  });
}

/// Fully decoded X.509 certificate
class ASN1DecodedCertificate {
  final Uint8List derBytes;
  final String pemFormat;
  final int version;
  final String serialNumber;
  final String signatureAlgorithm;
  final String signatureAlgorithmOid;
  final ASN1DistinguishedName issuer;
  final ASN1Validity validity;
  final ASN1DistinguishedName subject;
  final ASN1PublicKeyInfo publicKeyInfo;
  final List<ASN1Extension> extensions;
  final Uint8List signatureValue;
  final ASN1Node rawASN1Tree;
  
  ASN1DecodedCertificate({
    required this.derBytes,
    required this.pemFormat,
    required this.version,
    required this.serialNumber,
    required this.signatureAlgorithm,
    required this.signatureAlgorithmOid,
    required this.issuer,
    required this.validity,
    required this.subject,
    required this.publicKeyInfo,
    required this.extensions,
    required this.signatureValue,
    required this.rawASN1Tree,
  });
  
  bool get isValid {
    final now = DateTime.now();
    return now.isAfter(validity.notBefore) && now.isBefore(validity.notAfter);
  }
  
  bool get isExpired => DateTime.now().isAfter(validity.notAfter);
  
  int get daysUntilExpiry => validity.notAfter.difference(DateTime.now()).inDays;
  
  List<String> get keyUsage {
    for (final ext in extensions) {
      if (ext.oid == '2.5.29.15' && ext.parsedValue is List<String>) {
        return ext.parsedValue as List<String>;
      }
    }
    return [];
  }
  
  List<String> get extendedKeyUsage {
    for (final ext in extensions) {
      if (ext.oid == '2.5.29.37' && ext.parsedValue is List<String>) {
        return ext.parsedValue as List<String>;
      }
    }
    return [];
  }
  
  /// Get formatted ASN.1 tree as string
  String get asn1TreeString => _formatNode(rawASN1Tree, 0);
  
  String _formatNode(ASN1Node node, int indent) {
    final buffer = StringBuffer();
    final prefix = '  ' * indent;
    
    buffer.write('$prefix${node.tagName} (${node.length} bytes)');
    if (node.value != null) {
      buffer.write(': ${node.value}');
    }
    buffer.writeln();
    
    for (final child in node.children) {
      buffer.write(_formatNode(child, indent + 1));
    }
    
    return buffer.toString();
  }
}

/// Distinguished Name (Subject/Issuer)
class ASN1DistinguishedName {
  final String commonName;
  final String organization;
  final String organizationalUnit;
  final String country;
  final String state;
  final String locality;
  final String email;
  final List<ASN1RDN> rawRdns;
  
  ASN1DistinguishedName({
    required this.commonName,
    required this.organization,
    required this.organizationalUnit,
    required this.country,
    required this.state,
    required this.locality,
    required this.email,
    required this.rawRdns,
  });
  
  @override
  String toString() {
    final parts = <String>[];
    if (commonName.isNotEmpty) parts.add('CN=$commonName');
    if (organization.isNotEmpty) parts.add('O=$organization');
    if (organizationalUnit.isNotEmpty) parts.add('OU=$organizationalUnit');
    if (country.isNotEmpty) parts.add('C=$country');
    if (state.isNotEmpty) parts.add('ST=$state');
    if (locality.isNotEmpty) parts.add('L=$locality');
    return parts.join(', ');
  }
}

/// Relative Distinguished Name
class ASN1RDN {
  final String oid;
  final String name;
  final String value;
  
  ASN1RDN({required this.oid, required this.name, required this.value});
}

/// Certificate Validity Period
class ASN1Validity {
  final DateTime notBefore;
  final DateTime notAfter;
  
  ASN1Validity({required this.notBefore, required this.notAfter});
}

/// Public Key Information
class ASN1PublicKeyInfo {
  final String algorithmOid;
  final String algorithmName;
  final String? curveOid;
  final String? curveName;
  final int keySize;
  final Uint8List publicKeyBytes;
  
  ASN1PublicKeyInfo({
    required this.algorithmOid,
    required this.algorithmName,
    this.curveOid,
    this.curveName,
    required this.keySize,
    required this.publicKeyBytes,
  });
}

/// Certificate Extension
class ASN1Extension {
  final String oid;
  final String name;
  final bool critical;
  final Uint8List valueBytes;
  final dynamic parsedValue;
  
  ASN1Extension({
    required this.oid,
    required this.name,
    required this.critical,
    required this.valueBytes,
    this.parsedValue,
  });
}

/// ASN.1 Tree Node for display
class ASN1Node {
  final int tag;
  final String tagName;
  final int length;
  final String? value;
  final List<ASN1Node> children;
  
  ASN1Node({
    required this.tag,
    required this.tagName,
    required this.length,
    this.value,
    required this.children,
  });
}
