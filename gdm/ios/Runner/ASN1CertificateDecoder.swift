import Foundation
import Security

/// ASN.1 Certificate Decoder
/// Converts PEM to DER and decodes X.509 certificate structure using Security framework
class ASN1CertificateDecoder {
    
    // MARK: - PEM/DER Conversion
    
    /// Convert PEM format to DER bytes
    static func pemToDer(_ pem: String) -> Data? {
        // Filter out header/footer lines and join Base64 content
        let lines = pem
            .components(separatedBy: .newlines)
            .filter { !$0.contains("-----BEGIN") && !$0.contains("-----END") && !$0.isEmpty }
            .joined()
        
        // Clean any whitespace
        let cleanBase64 = lines.replacingOccurrences(of: " ", with: "")
        
        return Data(base64Encoded: cleanBase64)
    }
    
    /// Convert DER bytes to PEM format
    static func derToPem(_ der: Data) -> String {
        let base64 = der.base64EncodedString()
        var lines: [String] = []
        
        // Split into 64-character lines
        var index = base64.startIndex
        while index < base64.endIndex {
            let endIndex = base64.index(index, offsetBy: 64, limitedBy: base64.endIndex) ?? base64.endIndex
            lines.append(String(base64[index..<endIndex]))
            index = endIndex
        }
        
        return "-----BEGIN CERTIFICATE-----\n\(lines.joined(separator: "\n"))\n-----END CERTIFICATE-----"
    }
    
    // MARK: - Certificate Parsing
    
    /// Parse certificate from PEM string
    static func parse(_ pem: String) -> ParsedCertificate? {
        guard let der = pemToDer(pem) else {
            print("ASN1CertificateDecoder: Failed to convert PEM to DER")
            return nil
        }
        return parseFromDer(der)
    }
    
    /// Parse certificate from Base64 string (without PEM headers)
    static func parseFromBase64(_ base64: String) -> ParsedCertificate? {
        let cleanBase64 = base64
            .replacingOccurrences(of: "\n", with: "")
            .replacingOccurrences(of: "\r", with: "")
            .replacingOccurrences(of: " ", with: "")
        
        guard let der = Data(base64Encoded: cleanBase64) else {
            print("ASN1CertificateDecoder: Failed to decode Base64")
            return nil
        }
        return parseFromDer(der)
    }
    
    /// Parse certificate from DER data using Security framework + ASN.1 manual parsing
    static func parseFromDer(_ der: Data) -> ParsedCertificate? {
        // Create SecCertificate for high-level info
        guard let secCert = SecCertificateCreateWithData(nil, der as CFData) else {
            print("ASN1CertificateDecoder: Failed to create SecCertificate")
            return nil
        }
        
        // Get summary (usually the CN)
        let summary = SecCertificateCopySubjectSummary(secCert) as String? ?? ""
        
        // Parse ASN.1 structure manually for detailed info
        let bytes = [UInt8](der)
        guard let asn1Info = parseASN1Certificate(bytes) else {
            print("ASN1CertificateDecoder: Failed to parse ASN.1 structure")
            return nil
        }
        
        return ParsedCertificate(
            derData: der,
            pemFormat: derToPem(der),
            version: asn1Info.version,
            serialNumber: asn1Info.serialNumber,
            signatureAlgorithm: asn1Info.signatureAlgorithm,
            signatureAlgorithmOid: asn1Info.signatureAlgorithmOid,
            issuer: asn1Info.issuer,
            subject: asn1Info.subject,
            notBefore: asn1Info.notBefore,
            notAfter: asn1Info.notAfter,
            publicKeyInfo: asn1Info.publicKeyInfo,
            extensions: asn1Info.extensions,
            summary: summary
        )
    }
    
    // MARK: - ASN.1 Manual Parsing
    
    private static func parseASN1Certificate(_ bytes: [UInt8]) -> ASN1CertInfo? {
        var offset = 0
        
        // Certificate SEQUENCE
        guard bytes[offset] == 0x30 else { return nil }
        guard let certLen = parseTLVLength(bytes, offset: offset + 1) else { return nil }
        offset = certLen.nextOffset
        
        // TBSCertificate SEQUENCE
        guard bytes[offset] == 0x30 else { return nil }
        guard let tbsLen = parseTLVLength(bytes, offset: offset + 1) else { return nil }
        let tbsStart = offset
        let tbsEnd = tbsLen.nextOffset + tbsLen.length
        offset = tbsLen.nextOffset
        
        // Version (optional, context-specific [0])
        var version = 1
        if bytes[offset] == 0xA0 {
            guard let vLen = parseTLVLength(bytes, offset: offset + 1) else { return nil }
            let vOffset = vLen.nextOffset
            if bytes[vOffset] == 0x02 { // INTEGER
                guard let intLen = parseTLVLength(bytes, offset: vOffset + 1) else { return nil }
                version = Int(bytes[intLen.nextOffset]) + 1
            }
            offset = vLen.nextOffset + vLen.length
        }
        
        // Serial Number
        guard bytes[offset] == 0x02 else { return nil }
        guard let serialLen = parseTLVLength(bytes, offset: offset + 1) else { return nil }
        let serialBytes = Array(bytes[serialLen.nextOffset..<(serialLen.nextOffset + serialLen.length)])
        let serialNumber = serialBytes.map { String(format: "%02X", $0) }.joined()
        offset = serialLen.nextOffset + serialLen.length
        
        // Signature Algorithm (in TBS) - skip
        guard bytes[offset] == 0x30 else { return nil }
        guard let sigAlgLen = parseTLVLength(bytes, offset: offset + 1) else { return nil }
        offset = sigAlgLen.nextOffset + sigAlgLen.length
        
        // Issuer
        guard bytes[offset] == 0x30 else { return nil }
        guard let issuerLen = parseTLVLength(bytes, offset: offset + 1) else { return nil }
        let issuerBytes = Array(bytes[offset..<(issuerLen.nextOffset + issuerLen.length)])
        let issuer = parseDistinguishedName(issuerBytes)
        offset = issuerLen.nextOffset + issuerLen.length
        
        // Validity
        guard bytes[offset] == 0x30 else { return nil }
        guard let validityLen = parseTLVLength(bytes, offset: offset + 1) else { return nil }
        let validityStart = validityLen.nextOffset
        let notBefore = parseTime(bytes, offset: validityStart)
        var notAfterOffset = validityStart
        if bytes[notAfterOffset] == 0x17 || bytes[notAfterOffset] == 0x18 {
            guard let nbLen = parseTLVLength(bytes, offset: notAfterOffset + 1) else { return nil }
            notAfterOffset = nbLen.nextOffset + nbLen.length
        }
        let notAfter = parseTime(bytes, offset: notAfterOffset)
        offset = validityLen.nextOffset + validityLen.length
        
        // Subject
        guard bytes[offset] == 0x30 else { return nil }
        guard let subjectLen = parseTLVLength(bytes, offset: offset + 1) else { return nil }
        let subjectBytes = Array(bytes[offset..<(subjectLen.nextOffset + subjectLen.length)])
        let subject = parseDistinguishedName(subjectBytes)
        offset = subjectLen.nextOffset + subjectLen.length
        
        // Subject Public Key Info
        guard bytes[offset] == 0x30 else { return nil }
        guard let pkiLen = parseTLVLength(bytes, offset: offset + 1) else { return nil }
        let pkiBytes = Array(bytes[offset..<(pkiLen.nextOffset + pkiLen.length)])
        let publicKeyInfo = parsePublicKeyInfo(pkiBytes)
        offset = pkiLen.nextOffset + pkiLen.length
        
        // Extensions (optional, context-specific [3])
        var extensions: [CertExtension] = []
        while offset < tbsEnd {
            if bytes[offset] == 0xA3 {
                guard let extLen = parseTLVLength(bytes, offset: offset + 1) else { break }
                let extBytes = Array(bytes[extLen.nextOffset..<(extLen.nextOffset + extLen.length)])
                extensions = parseExtensions(extBytes)
                break
            }
            offset += 1
        }
        
        // Signature Algorithm (after TBS)
        offset = tbsEnd
        var signatureAlgorithm = "Unknown"
        var signatureAlgorithmOid = ""
        if offset < bytes.count && bytes[offset] == 0x30 {
            guard let sigAlg2Len = parseTLVLength(bytes, offset: offset + 1) else { return nil }
            let sigAlgOid = parseOID(bytes, offset: sigAlg2Len.nextOffset)
            signatureAlgorithmOid = sigAlgOid
            signatureAlgorithm = oidToAlgorithmName(sigAlgOid)
        }
        
        return ASN1CertInfo(
            version: version,
            serialNumber: serialNumber,
            signatureAlgorithm: signatureAlgorithm,
            signatureAlgorithmOid: signatureAlgorithmOid,
            issuer: issuer,
            subject: subject,
            notBefore: notBefore,
            notAfter: notAfter,
            publicKeyInfo: publicKeyInfo,
            extensions: extensions
        )
    }
    
    // MARK: - TLV Parsing
    
    private static func parseTLVLength(_ bytes: [UInt8], offset: Int) -> (length: Int, nextOffset: Int)? {
        guard offset < bytes.count else { return nil }
        
        let firstByte = bytes[offset]
        
        if firstByte < 0x80 {
            return (Int(firstByte), offset + 1)
        } else if firstByte == 0x81 {
            guard offset + 1 < bytes.count else { return nil }
            return (Int(bytes[offset + 1]), offset + 2)
        } else if firstByte == 0x82 {
            guard offset + 2 < bytes.count else { return nil }
            let length = (Int(bytes[offset + 1]) << 8) | Int(bytes[offset + 2])
            return (length, offset + 3)
        } else if firstByte == 0x83 {
            guard offset + 3 < bytes.count else { return nil }
            let length = (Int(bytes[offset + 1]) << 16) | (Int(bytes[offset + 2]) << 8) | Int(bytes[offset + 3])
            return (length, offset + 4)
        }
        
        return nil
    }
    
    // MARK: - Distinguished Name Parsing
    
    private static func parseDistinguishedName(_ bytes: [UInt8]) -> DistinguishedNameInfo {
        var attributes: [String: String] = [:]
        var offset = 0
        
        guard bytes[offset] == 0x30 else { return DistinguishedNameInfo(attributes: [:]) }
        guard let outerLen = parseTLVLength(bytes, offset: offset + 1) else { return DistinguishedNameInfo(attributes: [:]) }
        offset = outerLen.nextOffset
        
        while offset < bytes.count {
            guard bytes[offset] == 0x31 else { break } // SET
            guard let setLen = parseTLVLength(bytes, offset: offset + 1) else { break }
            let setEnd = setLen.nextOffset + setLen.length
            var setOffset = setLen.nextOffset
            
            while setOffset < setEnd {
                guard bytes[setOffset] == 0x30 else { break } // SEQUENCE
                guard let seqLen = parseTLVLength(bytes, offset: setOffset + 1) else { break }
                let seqStart = seqLen.nextOffset
                
                // Parse OID
                guard bytes[seqStart] == 0x06 else { break }
                guard let oidLen = parseTLVLength(bytes, offset: seqStart + 1) else { break }
                let oidBytes = Array(bytes[oidLen.nextOffset..<(oidLen.nextOffset + oidLen.length)])
                let oid = decodeOID(oidBytes)
                
                // Parse value
                var valueOffset = oidLen.nextOffset + oidLen.length
                guard let valueLen = parseTLVLength(bytes, offset: valueOffset + 1) else { break }
                let valueBytes = Array(bytes[valueLen.nextOffset..<(valueLen.nextOffset + valueLen.length)])
                
                if let value = String(bytes: valueBytes, encoding: .utf8) {
                    let name = oidToAttributeName(oid)
                    attributes[name] = value
                }
                
                setOffset = seqLen.nextOffset + seqLen.length
            }
            
            offset = setEnd
        }
        
        return DistinguishedNameInfo(attributes: attributes)
    }

    
    // MARK: - Time Parsing
    
    private static func parseTime(_ bytes: [UInt8], offset: Int) -> Date {
        guard offset < bytes.count else { return Date() }
        
        let tag = bytes[offset]
        guard let length = parseTLVLength(bytes, offset: offset + 1) else { return Date() }
        let timeBytes = Array(bytes[length.nextOffset..<(length.nextOffset + length.length)])
        guard let timeStr = String(bytes: timeBytes, encoding: .ascii) else { return Date() }
        
        let formatter = DateFormatter()
        formatter.timeZone = TimeZone(identifier: "UTC")
        
        if tag == 0x17 { // UTCTime
            formatter.dateFormat = "yyMMddHHmmss'Z'"
        } else { // GeneralizedTime
            formatter.dateFormat = "yyyyMMddHHmmss'Z'"
        }
        
        return formatter.date(from: timeStr) ?? Date()
    }
    
    // MARK: - Public Key Info Parsing
    
    private static func parsePublicKeyInfo(_ bytes: [UInt8]) -> PublicKeyInformation {
        var offset = 0
        
        guard bytes[offset] == 0x30 else { return PublicKeyInformation(algorithmOid: "", algorithmName: "Unknown", keySize: 0) }
        guard let outerLen = parseTLVLength(bytes, offset: offset + 1) else { return PublicKeyInformation(algorithmOid: "", algorithmName: "Unknown", keySize: 0) }
        offset = outerLen.nextOffset
        
        // Algorithm SEQUENCE
        guard bytes[offset] == 0x30 else { return PublicKeyInformation(algorithmOid: "", algorithmName: "Unknown", keySize: 0) }
        guard let algLen = parseTLVLength(bytes, offset: offset + 1) else { return PublicKeyInformation(algorithmOid: "", algorithmName: "Unknown", keySize: 0) }
        
        let algOid = parseOID(bytes, offset: algLen.nextOffset)
        let algName = oidToAlgorithmName(algOid)
        
        // Skip to public key BIT STRING
        offset = algLen.nextOffset + algLen.length
        guard bytes[offset] == 0x03 else { return PublicKeyInformation(algorithmOid: algOid, algorithmName: algName, keySize: 0) }
        guard let keyLen = parseTLVLength(bytes, offset: offset + 1) else { return PublicKeyInformation(algorithmOid: algOid, algorithmName: algName, keySize: 0) }
        
        let keySize = estimateKeySize(algOid, keyLength: keyLen.length)
        
        return PublicKeyInformation(algorithmOid: algOid, algorithmName: algName, keySize: keySize)
    }
    
    // MARK: - OID Parsing
    
    private static func parseOID(_ bytes: [UInt8], offset: Int) -> String {
        guard offset < bytes.count, bytes[offset] == 0x06 else { return "" }
        guard let length = parseTLVLength(bytes, offset: offset + 1) else { return "" }
        let oidBytes = Array(bytes[length.nextOffset..<(length.nextOffset + length.length)])
        return decodeOID(oidBytes)
    }
    
    private static func decodeOID(_ bytes: [UInt8]) -> String {
        guard !bytes.isEmpty else { return "" }
        
        var components: [Int] = []
        components.append(Int(bytes[0]) / 40)
        components.append(Int(bytes[0]) % 40)
        
        var value = 0
        for i in 1..<bytes.count {
            value = (value << 7) | Int(bytes[i] & 0x7F)
            if bytes[i] & 0x80 == 0 {
                components.append(value)
                value = 0
            }
        }
        
        return components.map { String($0) }.joined(separator: ".")
    }
    
    // MARK: - Extensions Parsing
    
    private static func parseExtensions(_ bytes: [UInt8]) -> [CertExtension] {
        var extensions: [CertExtension] = []
        var offset = 0
        
        guard bytes[offset] == 0x30 else { return extensions }
        guard let outerLen = parseTLVLength(bytes, offset: offset + 1) else { return extensions }
        offset = outerLen.nextOffset
        
        while offset < bytes.count {
            guard bytes[offset] == 0x30 else { break }
            guard let extLen = parseTLVLength(bytes, offset: offset + 1) else { break }
            let extEnd = extLen.nextOffset + extLen.length
            var extOffset = extLen.nextOffset
            
            let oid = parseOID(bytes, offset: extOffset)
            guard let oidLen = parseTLVLength(bytes, offset: extOffset + 1) else { break }
            extOffset = oidLen.nextOffset + oidLen.length
            
            var critical = false
            if extOffset < extEnd && bytes[extOffset] == 0x01 {
                guard let boolLen = parseTLVLength(bytes, offset: extOffset + 1) else { break }
                critical = bytes[boolLen.nextOffset] != 0
                extOffset = boolLen.nextOffset + boolLen.length
            }
            
            var value: Any = ""
            if extOffset < extEnd && bytes[extOffset] == 0x04 {
                guard let valueLen = parseTLVLength(bytes, offset: extOffset + 1) else { break }
                let valueBytes = Array(bytes[valueLen.nextOffset..<(valueLen.nextOffset + valueLen.length)])
                value = parseExtensionValue(oid, bytes: valueBytes)
            }
            
            extensions.append(CertExtension(
                oid: oid,
                name: oidToExtensionName(oid),
                critical: critical,
                value: value
            ))
            
            offset = extEnd
        }
        
        return extensions
    }
    
    private static func parseExtensionValue(_ oid: String, bytes: [UInt8]) -> Any {
        switch oid {
        case "2.5.29.15": // Key Usage
            return parseKeyUsage(bytes)
        case "2.5.29.37": // Extended Key Usage
            return parseExtendedKeyUsage(bytes)
        case "2.5.29.19": // Basic Constraints
            return parseBasicConstraints(bytes)
        default:
            return bytes.map { String(format: "%02X", $0) }.joined(separator: " ")
        }
    }
    
    private static func parseKeyUsage(_ bytes: [UInt8]) -> [String] {
        var usages: [String] = []
        guard bytes.count >= 3, bytes[0] == 0x03 else { return usages }
        guard let length = parseTLVLength(bytes, offset: 1) else { return usages }
        
        let contentOffset = length.nextOffset
        guard contentOffset + 1 < bytes.count else { return usages }
        
        let keyUsageByte = bytes[contentOffset + 1]
        
        if keyUsageByte & 0x80 != 0 { usages.append("Digital Signature") }
        if keyUsageByte & 0x40 != 0 { usages.append("Non Repudiation") }
        if keyUsageByte & 0x20 != 0 { usages.append("Key Encipherment") }
        if keyUsageByte & 0x10 != 0 { usages.append("Data Encipherment") }
        if keyUsageByte & 0x08 != 0 { usages.append("Key Agreement") }
        if keyUsageByte & 0x04 != 0 { usages.append("Key Cert Sign") }
        if keyUsageByte & 0x02 != 0 { usages.append("CRL Sign") }
        if keyUsageByte & 0x01 != 0 { usages.append("Encipher Only") }
        
        return usages
    }
    
    private static func parseExtendedKeyUsage(_ bytes: [UInt8]) -> [String] {
        var usages: [String] = []
        var offset = 0
        
        guard bytes[offset] == 0x30 else { return usages }
        guard let length = parseTLVLength(bytes, offset: offset + 1) else { return usages }
        offset = length.nextOffset
        
        while offset < bytes.count {
            guard bytes[offset] == 0x06 else { break }
            guard let oidLen = parseTLVLength(bytes, offset: offset + 1) else { break }
            let oidBytes = Array(bytes[oidLen.nextOffset..<(oidLen.nextOffset + oidLen.length)])
            let oid = decodeOID(oidBytes)
            usages.append(oidToEkuName(oid))
            offset = oidLen.nextOffset + oidLen.length
        }
        
        return usages
    }
    
    private static func parseBasicConstraints(_ bytes: [UInt8]) -> [String: Any] {
        var result: [String: Any] = ["isCA": false]
        var offset = 0
        
        guard bytes[offset] == 0x30 else { return result }
        guard let length = parseTLVLength(bytes, offset: offset + 1) else { return result }
        offset = length.nextOffset
        
        if offset < bytes.count && bytes[offset] == 0x01 {
            guard let boolLen = parseTLVLength(bytes, offset: offset + 1) else { return result }
            result["isCA"] = bytes[boolLen.nextOffset] != 0
            offset = boolLen.nextOffset + boolLen.length
        }
        
        if offset < bytes.count && bytes[offset] == 0x02 {
            guard let intLen = parseTLVLength(bytes, offset: offset + 1) else { return result }
            result["pathLength"] = Int(bytes[intLen.nextOffset])
        }
        
        return result
    }
    
    // MARK: - OID Mappings
    
    private static func oidToAttributeName(_ oid: String) -> String {
        let map: [String: String] = [
            "2.5.4.3": "CN", "2.5.4.6": "C", "2.5.4.7": "L", "2.5.4.8": "ST",
            "2.5.4.10": "O", "2.5.4.11": "OU", "1.2.840.113549.1.9.1": "E",
            "2.5.4.5": "serialNumber", "2.5.4.4": "SN", "2.5.4.42": "GN"
        ]
        return map[oid] ?? oid
    }
    
    private static func oidToAlgorithmName(_ oid: String) -> String {
        let map: [String: String] = [
            "1.2.840.113549.1.1.1": "RSA",
            "1.2.840.113549.1.1.5": "SHA-1 with RSA",
            "1.2.840.113549.1.1.11": "SHA-256 with RSA",
            "1.2.840.113549.1.1.12": "SHA-384 with RSA",
            "1.2.840.113549.1.1.13": "SHA-512 with RSA",
            "1.2.840.10045.2.1": "EC Public Key",
            "1.2.840.10045.4.3.2": "ECDSA with SHA-256"
        ]
        return map[oid] ?? oid
    }
    
    private static func oidToExtensionName(_ oid: String) -> String {
        let map: [String: String] = [
            "2.5.29.14": "Subject Key Identifier",
            "2.5.29.15": "Key Usage",
            "2.5.29.17": "Subject Alternative Name",
            "2.5.29.19": "Basic Constraints",
            "2.5.29.31": "CRL Distribution Points",
            "2.5.29.35": "Authority Key Identifier",
            "2.5.29.37": "Extended Key Usage"
        ]
        return map[oid] ?? oid
    }
    
    private static func oidToEkuName(_ oid: String) -> String {
        let map: [String: String] = [
            "1.3.6.1.5.5.7.3.1": "Server Authentication",
            "1.3.6.1.5.5.7.3.2": "Client Authentication",
            "1.3.6.1.5.5.7.3.3": "Code Signing",
            "1.3.6.1.5.5.7.3.4": "Email Protection",
            "1.3.6.1.5.5.7.3.8": "Time Stamping",
            "1.3.6.1.4.1.311.10.3.4": "Document Signing",
            "1.2.840.113583.1.1.5": "Adobe PDF Signing"
        ]
        return map[oid] ?? oid
    }
    
    private static func estimateKeySize(_ algorithmOid: String, keyLength: Int) -> Int {
        if algorithmOid.contains("1.2.840.113549.1.1") {
            if keyLength > 400 { return 4096 }
            if keyLength > 200 { return 2048 }
            if keyLength > 100 { return 1024 }
            return 512
        } else if algorithmOid.contains("1.2.840.10045") {
            if keyLength > 90 { return 384 }
            if keyLength > 60 { return 256 }
            return 192
        }
        return keyLength * 8
    }
}

// MARK: - Data Models

private struct ASN1CertInfo {
    let version: Int
    let serialNumber: String
    let signatureAlgorithm: String
    let signatureAlgorithmOid: String
    let issuer: DistinguishedNameInfo
    let subject: DistinguishedNameInfo
    let notBefore: Date
    let notAfter: Date
    let publicKeyInfo: PublicKeyInformation
    let extensions: [CertExtension]
}

struct ParsedCertificate {
    let derData: Data
    let pemFormat: String
    let version: Int
    let serialNumber: String
    let signatureAlgorithm: String
    let signatureAlgorithmOid: String
    let issuer: DistinguishedNameInfo
    let subject: DistinguishedNameInfo
    let notBefore: Date
    let notAfter: Date
    let publicKeyInfo: PublicKeyInformation
    let extensions: [CertExtension]
    let summary: String
    
    var isValid: Bool {
        let now = Date()
        return now > notBefore && now < notAfter
    }
    
    var isExpired: Bool { Date() > notAfter }
    
    var daysUntilExpiry: Int {
        Calendar.current.dateComponents([.day], from: Date(), to: notAfter).day ?? 0
    }
    
    var keyUsage: [String] {
        extensions.first { $0.oid == "2.5.29.15" }?.value as? [String] ?? []
    }
    
    var extendedKeyUsage: [String] {
        extensions.first { $0.oid == "2.5.29.37" }?.value as? [String] ?? []
    }
    
    func toDictionary() -> [String: Any] {
        let df = ISO8601DateFormatter()
        return [
            "version": version, "serialNumber": serialNumber,
            "signatureAlgorithm": signatureAlgorithm,
            "issuer": issuer.toDictionary(), "subject": subject.toDictionary(),
            "notBefore": df.string(from: notBefore), "notAfter": df.string(from: notAfter),
            "publicKeyInfo": publicKeyInfo.toDictionary(),
            "extensions": extensions.map { $0.toDictionary() },
            "isValid": isValid, "daysUntilExpiry": daysUntilExpiry,
            "keyUsage": keyUsage, "extendedKeyUsage": extendedKeyUsage,
            "pemFormat": pemFormat, "summary": summary
        ]
    }
}

struct DistinguishedNameInfo {
    let attributes: [String: String]
    
    var commonName: String { attributes["CN"] ?? "" }
    var organization: String { attributes["O"] ?? "" }
    var organizationalUnit: String { attributes["OU"] ?? "" }
    var country: String { attributes["C"] ?? "" }
    var state: String { attributes["ST"] ?? "" }
    var locality: String { attributes["L"] ?? "" }
    var email: String { attributes["E"] ?? "" }
    
    func toDictionary() -> [String: String] { attributes }
    
    var description: String {
        var parts: [String] = []
        if !commonName.isEmpty { parts.append("CN=\(commonName)") }
        if !organization.isEmpty { parts.append("O=\(organization)") }
        if !country.isEmpty { parts.append("C=\(country)") }
        return parts.joined(separator: ", ")
    }
}

struct PublicKeyInformation {
    let algorithmOid: String
    let algorithmName: String
    let keySize: Int
    
    func toDictionary() -> [String: Any] {
        ["algorithmOid": algorithmOid, "algorithmName": algorithmName, "keySize": keySize]
    }
}

struct CertExtension {
    let oid: String
    let name: String
    let critical: Bool
    let value: Any
    
    func toDictionary() -> [String: Any] {
        var v: Any
        if let arr = value as? [String] { v = arr }
        else if let dict = value as? [String: Any] { v = dict }
        else { v = String(describing: value) }
        return ["oid": oid, "name": name, "critical": critical, "value": v]
    }
}
