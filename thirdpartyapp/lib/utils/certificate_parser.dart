import 'dart:convert';
import 'dart:typed_data';

/// Utility class to parse X.509 certificate chains
class CertificateParser {
  /// Extract individual certificates from a certificate chain (Base64)
  static List<String> splitCertificateChain(String base64Chain) {
    try {
      // Decode Base64 to bytes
      var bytes = base64.decode(base64Chain);
      
      // Trim trailing null bytes
      while (bytes.isNotEmpty && bytes.last == 0) {
        bytes = bytes.sublist(0, bytes.length - 1);
      }
      
      List<Uint8List> certificates;
      
      // Check if this is a SET structure (certificate chain)
      if (bytes.isNotEmpty && bytes[0] == 0x31) {
        certificates = _extractCertificatesFromSET(bytes);
      } else {
        // Regular DER sequence
        certificates = _extractCertificatesFromDER(bytes);
      }
      
      // Convert back to Base64
      return certificates.map((cert) => base64.encode(cert)).toList();
    } catch (e) {
      print('Error splitting certificate chain: $e');
      // If parsing fails, return the original as a single certificate
      return [base64Chain];
    }
  }
  
  /// Extract individual certificates from DER-encoded chain
  static List<Uint8List> _extractCertificatesFromDER(Uint8List chainData) {
    final certificates = <Uint8List>[];
    var offset = 0;
    
    while (offset < chainData.length) {
      // Check for certificate start (0x30 = SEQUENCE tag)
      if (offset >= chainData.length || chainData[offset] != 0x30) {
        break;
      }
      
      // Parse ASN.1 length
      final lengthInfo = _parseASN1Length(chainData, offset + 1);
      if (lengthInfo == null) {
        break;
      }
      
      final headerLength = lengthInfo['headerLength'] as int;
      final contentLength = lengthInfo['contentLength'] as int;
      final totalLength = headerLength + contentLength;
      
      // Extract certificate
      if (offset + totalLength > chainData.length) {
        break;
      }
      
      final certData = chainData.sublist(offset, offset + totalLength);
      certificates.add(certData);
      
      offset += totalLength;
      
      // Skip any padding (0x00 bytes)
      while (offset < chainData.length && chainData[offset] == 0x00) {
        offset++;
      }
    }
    
    return certificates;
  }
  
  /// Parse ASN.1 length encoding
  static Map<String, int>? _parseASN1Length(Uint8List data, int offset) {
    if (offset >= data.length) return null;
    
    final firstByte = data[offset];
    
    if (firstByte < 0x80) {
      // Short form: length is in the first byte
      return {
        'headerLength': 2, // Tag (1) + Length (1)
        'contentLength': firstByte,
      };
    } else {
      // Long form: first byte indicates number of length bytes
      final numLengthBytes = firstByte & 0x7F;
      
      if (offset + numLengthBytes >= data.length) return null;
      
      var contentLength = 0;
      for (var i = 0; i < numLengthBytes; i++) {
        contentLength = (contentLength << 8) | data[offset + 1 + i];
      }
      
      return {
        'headerLength': 1 + 1 + numLengthBytes, // Tag + Length byte + Length bytes
        'contentLength': contentLength,
      };
    }
  }
  
  /// Get basic certificate info from DER-encoded certificate
  static Map<String, String> getCertificateInfo(String base64Cert) {
    try {
      final bytes = base64.decode(base64Cert);
      
      // Trim trailing null bytes
      var trimmedBytes = bytes;
      while (trimmedBytes.isNotEmpty && trimmedBytes.last == 0) {
        trimmedBytes = trimmedBytes.sublist(0, trimmedBytes.length - 1);
      }
      
      // Check if this is a certificate chain (starts with SET tag 0x31)
      if (trimmedBytes.isNotEmpty && trimmedBytes[0] == 0x31) {
        // Extract first certificate from chain
        final certs = _extractCertificatesFromSET(trimmedBytes);
        if (certs.isNotEmpty) {
          trimmedBytes = certs[0];
        }
      }
      
      // Extract subject CN (Common Name)
      final subject = _extractSubjectCN(trimmedBytes);
      
      // Extract issuer CN
      final issuer = _extractIssuerCN(trimmedBytes);
      
      // Determine certificate type
      final type = _determineCertificateType(trimmedBytes);
      
      return {
        'subject': subject ?? 'Unknown',
        'issuer': issuer ?? 'Unknown',
        'type': type,
        'size': '${trimmedBytes.length} bytes',
      };
    } catch (e) {
      print('Error parsing certificate info: $e');
      return {
        'subject': 'Parse Error',
        'issuer': 'Unknown',
        'type': 'Unknown',
        'size': '0 bytes',
      };
    }
  }
  
  /// Extract certificates from SET structure (tag 0x31)
  static List<Uint8List> _extractCertificatesFromSET(Uint8List setData) {
    final certificates = <Uint8List>[];
    
    if (setData.isEmpty || setData[0] != 0x31) {
      return certificates;
    }
    
    // Parse SET length
    final lengthInfo = _parseASN1Length(setData, 1);
    if (lengthInfo == null) {
      return certificates;
    }
    
    final headerLength = lengthInfo['headerLength'] as int;
    var offset = headerLength;
    final setEndOffset = headerLength + (lengthInfo['contentLength'] as int);
    
    // Extract all SEQUENCE (0x30) structures from the SET
    while (offset < setData.length && offset < setEndOffset) {
      // Skip padding bytes
      while (offset < setData.length && setData[offset] == 0x00) {
        offset++;
      }
      
      if (offset >= setData.length || offset >= setEndOffset) {
        break;
      }
      
      if (setData[offset] == 0x30) {
        // Found a SEQUENCE (certificate)
        final certLengthInfo = _parseASN1Length(setData, offset + 1);
        if (certLengthInfo == null) break;
        
        final certHeaderLength = certLengthInfo['headerLength'] as int;
        final certContentLength = certLengthInfo['contentLength'] as int;
        final certTotalLength = certHeaderLength + certContentLength;
        
        if (offset + certTotalLength <= setData.length) {
          final cert = setData.sublist(offset, offset + certTotalLength);
          certificates.add(cert);
          print('📜 Extracted certificate ${certificates.length}: ${cert.length} bytes at offset $offset');
          offset += certTotalLength;
        } else {
          print('⚠️ Certificate extends beyond data boundary at offset $offset');
          break;
        }
      } else {
        // Unknown tag - try to skip it properly by parsing its length
        final unknownLengthInfo = _parseASN1Length(setData, offset + 1);
        if (unknownLengthInfo != null) {
          final skipLength = unknownLengthInfo['headerLength']! + unknownLengthInfo['contentLength']!;
          offset += skipLength;
        } else {
          // Can't parse length, skip single byte
          offset++;
        }
      }
    }
    
    print('✅ Total certificates extracted from SET: ${certificates.length}');
    return certificates;
  }
  
  /// Extract Common Name from Subject field
  static String? _extractSubjectCN(Uint8List certData) {
    // Look for CN= pattern in the certificate
    // OID for CN is 2.5.4.3 = 55 04 03
    final cnOID = [0x55, 0x04, 0x03];
    
    for (var i = 0; i < certData.length - 10; i++) {
      if (certData[i] == cnOID[0] &&
          certData[i + 1] == cnOID[1] &&
          certData[i + 2] == cnOID[2]) {
        // Found CN OID, extract the value
        // Skip OID and type tag
        var offset = i + 3;
        
        // Skip type tag (usually 0x0C for UTF8String or 0x13 for PrintableString)
        if (offset < certData.length) {
          offset++; // Skip type
          
          // Read length
          if (offset < certData.length) {
            final length = certData[offset];
            offset++;
            
            // Extract CN value
            if (offset + length <= certData.length) {
              final cnBytes = certData.sublist(offset, offset + length);
              return utf8.decode(cnBytes, allowMalformed: true);
            }
          }
        }
      }
    }
    
    return null;
  }
  
  /// Extract Common Name from Issuer field
  static String? _extractIssuerCN(Uint8List certData) {
    // Similar to subject, but look for the second occurrence
    final cnOID = [0x55, 0x04, 0x03];
    var foundCount = 0;
    
    for (var i = 0; i < certData.length - 10; i++) {
      if (certData[i] == cnOID[0] &&
          certData[i + 1] == cnOID[1] &&
          certData[i + 2] == cnOID[2]) {
        foundCount++;
        
        // Issuer is typically the first CN, Subject is the second
        // But this varies, so we'll just return the first one for issuer
        if (foundCount == 1) {
          var offset = i + 3;
          
          if (offset < certData.length) {
            offset++;
            
            if (offset < certData.length) {
              final length = certData[offset];
              offset++;
              
              if (offset + length <= certData.length) {
                final cnBytes = certData.sublist(offset, offset + length);
                return utf8.decode(cnBytes, allowMalformed: true);
              }
            }
          }
        }
      }
    }
    
    return null;
  }
  
  /// Determine certificate type (RSA/ECC)
  static String _determineCertificateType(Uint8List certData) {
    final certHex = certData.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    
    // RSA OID: 1.2.840.113549.1.1 = 2a864886f70d0101
    if (certHex.contains('2a864886f70d0101')) {
      if (certHex.contains('2a864886f70d01010b')) {
        return 'RSA SHA-256';
      } else if (certHex.contains('2a864886f70d010105')) {
        return 'RSA SHA-1';
      }
      return 'RSA';
    }
    
    // ECC OID: 1.2.840.10045 = 2a8648ce3d
    if (certHex.contains('2a8648ce3d')) {
      if (certHex.contains('2a8648ce3d030107')) {
        return 'ECC P-256';
      } else if (certHex.contains('2a8648ce3d030108')) {
        return 'ECC P-384';
      }
      return 'ECC';
    }
    
    return 'Unknown';
  }
  
  /// Check if a Base64 string contains multiple certificates
  static bool isChain(String base64Cert) {
    try {
      final bytes = base64.decode(base64Cert);
      final certs = _extractCertificatesFromDER(bytes);
      return certs.length > 1;
    } catch (e) {
      return false;
    }
  }
  
  /// Get certificate count in a chain
  static int getCertificateCount(String base64Cert) {
    try {
      final bytes = base64.decode(base64Cert);
      final certs = _extractCertificatesFromDER(bytes);
      return certs.length;
    } catch (e) {
      return 1;
    }
  }
}
