import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/certificate_info.dart';
import '../utils/asn1_certificate_decoder.dart';

class CertificateDetailsScreen extends StatefulWidget {
  final CertificateInfo certificate;

  const CertificateDetailsScreen({
    super.key,
    required this.certificate,
  });

  @override
  State<CertificateDetailsScreen> createState() => _CertificateDetailsScreenState();
}

class _CertificateDetailsScreenState extends State<CertificateDetailsScreen> {
  ASN1DecodedCertificate? _decodedCert;
  int _selectedView = 0; // 0 = Details, 1 = Parsed Data, 2 = PEM/DER
  
  CertificateInfo get certificate => widget.certificate;

  @override
  void initState() {
    super.initState();
    _decodeASN1();
  }
  
  void _decodeASN1() {
    // Decode the certificate using ASN.1 decoder
    // Note: This may fail for certificate chains or non-standard formats
    // The basic certificate info is already parsed and shown in the Details tab
    try {
      print('Decoding certificate DER: ${certificate.certificateDer.length} bytes');
      print('First 10 bytes: ${certificate.certificateDer.take(10).map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}');
      
      _decodedCert = ASN1CertificateDecoder.decodeFromDer(certificate.certificateDer);
      
      if (_decodedCert == null) {
        print('ASN1CertificateDecoder.decodeFromDer returned null');
        // Try decoding from PEM
        print('Trying to decode from PEM format...');
        _decodedCert = ASN1CertificateDecoder.decode(certificate.certificatePem);
      }
      
      if (_decodedCert != null) {
        print('Successfully decoded certificate: ${_decodedCert!.subject.commonName}');
      } else {
        print('Failed to decode certificate with both DER and PEM methods');
        print('This is normal for certificate chains or non-standard formats');
      }
    } catch (e, stack) {
      print('Error in _decodeASN1: $e');
      print('Stack: $stack');
      _decodedCert = null;
    }
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Certificate Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.copy),
            onPressed: () => _copyPemToClipboard(context),
            tooltip: 'Copy PEM',
          ),
        ],
      ),
      body: Column(
        children: [
          // Button navigation
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade300),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildViewButton(
                    icon: Icons.info_outline,
                    label: 'Details',
                    index: 0,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildViewButton(
                    icon: Icons.account_tree,
                    label: 'Parsed Data',
                    index: 1,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildViewButton(
                    icon: Icons.code,
                    label: 'PEM/DER',
                    index: 2,
                  ),
                ),
              ],
            ),
          ),
          // Content
          Expanded(
            child: _buildCurrentView(),
          ),
        ],
      ),
    );
  }
  
  Widget _buildViewButton({
    required IconData icon,
    required String label,
    required int index,
  }) {
    final isSelected = _selectedView == index;
    return ElevatedButton(
      onPressed: () {
        setState(() {
          _selectedView = index;
        });
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? Colors.blue : Colors.white,
        foregroundColor: isSelected ? Colors.white : Colors.black87,
        elevation: isSelected ? 2 : 0,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: isSelected ? Colors.blue : Colors.grey.shade300,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 11),
          ),
        ],
      ),
    );
  }
  
  Widget _buildCurrentView() {
    switch (_selectedView) {
      case 0:
        return _buildDetailsTab();
      case 1:
        return _buildASN1Tab();
      case 2:
        return _buildPemDerTab();
      default:
        return _buildDetailsTab();
    }
  }
  
  Widget _buildDetailsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStatusCard(),
          const SizedBox(height: 16),
          _buildSubjectCard(),
          const SizedBox(height: 16),
          _buildIssuerCard(),
          const SizedBox(height: 16),
          _buildValidityCard(),
          const SizedBox(height: 16),
          _buildPublicKeyCard(),
          const SizedBox(height: 16),
          _buildKeyUsageCard(),
          const SizedBox(height: 16),
          _buildFingerprintCard(),
        ],
      ),
    );
  }

  Widget _buildStatusCard() {
    final isValid = certificate.isValid;
    final color = isValid ? Colors.green : Colors.red;
    final icon = isValid ? Icons.check_circle : Icons.error;
    
    return Card(
      color: isValid ? Colors.green.shade50 : Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: color, size: 40),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    certificate.validityStatus,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  if (isValid)
                    Text(
                      'Expires in ${certificate.daysUntilExpiry} days',
                      style: const TextStyle(fontSize: 14),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.person, color: Colors.blue),
                SizedBox(width: 8),
                Text(
                  'Subject (Certificate Owner)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(),
            _buildInfoRow('Common Name', certificate.commonName),
            _buildInfoRow('Organization', certificate.organization),
            if (certificate.organizationalUnit.isNotEmpty)
              _buildInfoRow('Organizational Unit', certificate.organizationalUnit),
            _buildInfoRow('Country', certificate.country),
            if (certificate.state.isNotEmpty)
              _buildInfoRow('State', certificate.state),
            if (certificate.locality.isNotEmpty)
              _buildInfoRow('Locality', certificate.locality),
            if (certificate.emailAddress.isNotEmpty)
              _buildInfoRow('Email', certificate.emailAddress),
          ],
        ),
      ),
    );
  }

  Widget _buildIssuerCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.business, color: Colors.orange),
                SizedBox(width: 8),
                Text(
                  'Issuer (Certificate Authority)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(),
            _buildInfoRow('Common Name', certificate.issuerCommonName),
            _buildInfoRow('Organization', certificate.issuerOrganization),
            _buildInfoRow('Country', certificate.issuerCountry),
          ],
        ),
      ),
    );
  }

  Widget _buildValidityCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.calendar_today, color: Colors.purple),
                SizedBox(width: 8),
                Text(
                  'Validity Period',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(),
            _buildInfoRow('Valid From', _formatDate(certificate.notBefore)),
            _buildInfoRow('Valid Until', _formatDate(certificate.notAfter)),
            _buildInfoRow('Days Remaining', '${certificate.daysUntilExpiry} days'),
            _buildInfoRow('Serial Number', certificate.serialNumber),
          ],
        ),
      ),
    );
  }

  Widget _buildPublicKeyCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.key, color: Colors.teal),
                SizedBox(width: 8),
                Text(
                  'Public Key Information',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(),
            _buildInfoRow('Algorithm', certificate.publicKeyAlgorithm),
            _buildInfoRow('Key Size', '${certificate.publicKeySize} bits'),
            _buildInfoRow('Signature Algorithm', certificate.signatureAlgorithm),
          ],
        ),
      ),
    );
  }

  Widget _buildKeyUsageCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.security, color: Colors.indigo),
                SizedBox(width: 8),
                Text(
                  'Key Usage',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(),
            if (certificate.keyUsage.isNotEmpty) ...[
              const Text('Key Usage:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...certificate.keyUsage.map((usage) => Padding(
                    padding: const EdgeInsets.only(left: 16, bottom: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.check, size: 16, color: Colors.green),
                        const SizedBox(width: 8),
                        Text(usage),
                      ],
                    ),
                  )),
            ],
            if (certificate.extendedKeyUsage.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Extended Key Usage:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...certificate.extendedKeyUsage.map((usage) => Padding(
                    padding: const EdgeInsets.only(left: 16, bottom: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.check, size: 16, color: Colors.green),
                        const SizedBox(width: 8),
                        Text(usage),
                      ],
                    ),
                  )),
            ],
            if (certificate.keyUsage.isEmpty && certificate.extendedKeyUsage.isEmpty)
              const Text('No key usage information available'),
          ],
        ),
      ),
    );
  }

  Widget _buildFingerprintCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.fingerprint, color: Colors.brown),
                SizedBox(width: 8),
                Text(
                  'Fingerprint',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(),
            SelectableText(
              certificate.fingerprint,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPemCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.code, color: Colors.grey),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Certificate (PEM Format)',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                Builder(
                  builder: (context) => IconButton(
                    icon: const Icon(Icons.copy, size: 20),
                    onPressed: () => _copyPemToClipboard(context),
                    tooltip: 'Copy PEM',
                  ),
                ),
              ],
            ),
            const Divider(),
            const Text(
              'Standard PEM format - can be used with OpenSSL, browsers, and certificate tools',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.grey.shade300),
              ),
              constraints: const BoxConstraints(maxHeight: 300),
              child: SingleChildScrollView(
                child: SelectableText(
                  certificate.pemFormatted,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Verify with OpenSSL:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const SelectableText(
                'openssl x509 -in cert.pem -text -noout',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                  color: Colors.greenAccent,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Or decode online:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              '• https://www.sslshopper.com/certificate-decoder.html',
              style: TextStyle(fontSize: 11, color: Colors.blue),
            ),
            const Text(
              '• https://lapo.it/asn1js/',
              style: TextStyle(fontSize: 11, color: Colors.blue),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: SelectableText(value),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  void _copyPemToClipboard(BuildContext? context) {
    Clipboard.setData(ClipboardData(text: certificate.certificatePem));
    if (context != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Certificate PEM copied to clipboard')),
      );
    }
  }

  // ASN.1 Structure Tab - Shows parsed data
  Widget _buildASN1Tab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildParsedDataCard(),
          const SizedBox(height: 16),
          if (_decodedCert != null) ...[
            _buildASN1TreeCard(),
            const SizedBox(height: 16),
          ],
          _buildExtensionsCard(),
        ],
      ),
    );
  }
  
  Widget _buildParsedDataCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.account_tree, color: Colors.deepPurple),
                SizedBox(width: 8),
                Text(
                  'Parsed Certificate Data',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            const Text('Subject:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Padding(
              padding: const EdgeInsets.only(left: 16, top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow('Common Name (CN)', certificate.commonName),
                  _buildInfoRow('Organization (O)', certificate.organization),
                  if (certificate.organizationalUnit.isNotEmpty)
                    _buildInfoRow('Organizational Unit (OU)', certificate.organizationalUnit),
                  _buildInfoRow('Country (C)', certificate.country),
                  if (certificate.state.isNotEmpty)
                    _buildInfoRow('State (ST)', certificate.state),
                  if (certificate.locality.isNotEmpty)
                    _buildInfoRow('Locality (L)', certificate.locality),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text('Issuer:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Padding(
              padding: const EdgeInsets.only(left: 16, top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow('Common Name (CN)', certificate.issuerCommonName),
                  _buildInfoRow('Organization (O)', certificate.issuerOrganization),
                  _buildInfoRow('Country (C)', certificate.issuerCountry),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text('Validity:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Padding(
              padding: const EdgeInsets.only(left: 16, top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow('Not Before', _formatDate(certificate.notBefore)),
                  _buildInfoRow('Not After', _formatDate(certificate.notAfter)),
                  _buildInfoRow('Status', certificate.validityStatus),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text('Public Key:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Padding(
              padding: const EdgeInsets.only(left: 16, top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow('Algorithm', certificate.publicKeyAlgorithm),
                  _buildInfoRow('Key Size', '${certificate.publicKeySize} bits'),
                  _buildInfoRow('Signature Algorithm', certificate.signatureAlgorithm),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text('Identifiers:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Padding(
              padding: const EdgeInsets.only(left: 16, top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow('Serial Number', certificate.serialNumber),
                  _buildInfoRow('Fingerprint', certificate.fingerprint),
                ],
              ),
            ),
            if (_decodedCert == null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue.shade700, size: 20),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Deep ASN.1 tree parsing is not available for this certificate format. '
                        'This is normal for certificate chains.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
  

  Widget _buildASN1TreeCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.data_object, color: Colors.teal),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Raw ASN.1 Tree',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, size: 20),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _decodedCert!.asn1TreeString));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('ASN.1 tree copied to clipboard')),
                    );
                  },
                  tooltip: 'Copy ASN.1 Tree',
                ),
              ],
            ),
            const Divider(),
            const Text(
              'Hierarchical view of the certificate\'s ASN.1 structure',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade900,
                borderRadius: BorderRadius.circular(4),
              ),
              constraints: const BoxConstraints(maxHeight: 400),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SingleChildScrollView(
                  child: SelectableText(
                    _decodedCert!.asn1TreeString,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      height: 1.4,
                      color: Colors.lightGreenAccent,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildExtensionsCard() {
    if (_decodedCert!.extensions.isEmpty) {
      return const SizedBox.shrink();
    }
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.extension, color: Colors.orange),
                SizedBox(width: 8),
                Text(
                  'X.509 Extensions',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(),
            ..._decodedCert!.extensions.map((ext) => _buildExtensionItem(ext)),
          ],
        ),
      ),
    );
  }
  
  Widget _buildExtensionItem(ASN1Extension ext) {
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Row(
        children: [
          if (ext.critical)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: Colors.red.shade100,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'CRITICAL',
                style: TextStyle(fontSize: 10, color: Colors.red, fontWeight: FontWeight.bold),
              ),
            ),
          Expanded(
            child: Text(
              ext.name,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
      subtitle: Text(
        ext.oid,
        style: const TextStyle(fontSize: 11, color: Colors.grey, fontFamily: 'monospace'),
      ),
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(4),
          ),
          child: SelectableText(
            _formatExtensionValue(ext.parsedValue),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
      ],
    );
  }
  
  String _formatExtensionValue(dynamic value) {
    if (value is List<String>) {
      return value.join('\n');
    } else if (value is Map) {
      return value.entries.map((e) => '${e.key}: ${e.value}').join('\n');
    }
    return value.toString();
  }
  
  // PEM/DER Tab
  Widget _buildPemDerTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPemCard(),
          const SizedBox(height: 16),
          _buildDerCard(),
        ],
      ),
    );
  }
  
  Widget _buildDerCard() {
    final derBytes = certificate.certificateDer;
    final hexDump = _formatHexDump(derBytes);
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.memory, color: Colors.blueGrey),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'DER Format (Binary)',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, size: 20),
                  onPressed: () {
                    // Copy as hex string
                    final hex = derBytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join('');
                    Clipboard.setData(ClipboardData(text: hex));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('DER hex copied to clipboard')),
                    );
                  },
                  tooltip: 'Copy DER Hex',
                ),
              ],
            ),
            const Divider(),
            Text(
              'Size: ${derBytes.length} bytes',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade900,
                borderRadius: BorderRadius.circular(4),
              ),
              constraints: const BoxConstraints(maxHeight: 300),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SingleChildScrollView(
                  child: SelectableText(
                    hexDump,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      height: 1.4,
                      color: Colors.cyanAccent,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  String _formatHexDump(List<int> bytes) {
    final buffer = StringBuffer();
    for (int i = 0; i < bytes.length; i += 16) {
      // Address
      buffer.write(i.toRadixString(16).padLeft(8, '0'));
      buffer.write('  ');
      
      // Hex bytes
      for (int j = 0; j < 16; j++) {
        if (i + j < bytes.length) {
          buffer.write(bytes[i + j].toRadixString(16).padLeft(2, '0'));
          buffer.write(' ');
        } else {
          buffer.write('   ');
        }
        if (j == 7) buffer.write(' ');
      }
      
      buffer.write(' |');
      
      // ASCII
      for (int j = 0; j < 16 && i + j < bytes.length; j++) {
        final b = bytes[i + j];
        buffer.write(b >= 32 && b < 127 ? String.fromCharCode(b) : '.');
      }
      
      buffer.write('|\n');
    }
    return buffer.toString();
  }
}
