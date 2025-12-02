import 'package:flutter/material.dart';
import '../models/certificate_info.dart';
import 'certificate_details_screen.dart';
import 'pdf_signing_screen.dart';

class CertificateSelectionScreen extends StatelessWidget {
  final List<CertificateInfo> certificates;
  final Function(CertificateInfo)? onCertificateSelected;

  const CertificateSelectionScreen({
    super.key,
    required this.certificates,
    this.onCertificateSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Certificate'),
        backgroundColor: Colors.blue,
      ),
      body: certificates.isEmpty
          ? _buildEmptyState()
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: certificates.length,
              itemBuilder: (context, index) {
                final cert = certificates[index];
                return _buildCertificateCard(context, cert, index);
              },
            ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.card_membership, size: 80, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            'No Certificates Found',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'Please connect a token with certificates',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildCertificateCard(BuildContext context, CertificateInfo cert, int index) {
    final isValid = cert.isValid;
    final statusColor = isValid ? Colors.green : Colors.red;
    final canSign = cert.keyUsage.any((usage) => 
        usage.toLowerCase().contains('digital signature') ||
        usage.toLowerCase().contains('non repudiation'));

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      child: InkWell(
        onTap: canSign && isValid
            ? () => onCertificateSelected?.call(cert)
            : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with status
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: statusColor),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isValid ? Icons.check_circle : Icons.error,
                          size: 16,
                          color: statusColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          cert.validityStatus,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Certificate ${index + 1}',
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              // Common Name
              Text(
                cert.commonName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              
              // Organization
              if (cert.organization.isNotEmpty)
                Row(
                  children: [
                    const Icon(Icons.business, size: 16, color: Colors.grey),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        cert.organization,
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 4),
              
              // Issuer
              Row(
                children: [
                  const Icon(Icons.verified, size: 16, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Issued by: ${cert.issuerCommonName}',
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              
              // Validity
              Row(
                children: [
                  const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                  const SizedBox(width: 8),
                  Text(
                    'Valid until: ${_formatDate(cert.notAfter)}',
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  if (isValid && cert.daysUntilExpiry < 30)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Text(
                        '(${cert.daysUntilExpiry} days left)',
                        style: const TextStyle(
                          color: Colors.orange,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              
              // Key Info
              Row(
                children: [
                  const Icon(Icons.key, size: 16, color: Colors.grey),
                  const SizedBox(width: 8),
                  Text(
                    '${cert.publicKeyAlgorithm} ${cert.publicKeySize} bits',
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              // Key Usage Tags
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ...cert.keyUsage.map((usage) => _buildUsageChip(usage, canSign)),
                ],
              ),
              const SizedBox(height: 12),
              
              // Actions
              Row(
                children: [
                  if (canSign && isValid)
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          // Navigate to PDF signing with the certificate
                          final result = await Navigator.push<Map<String, dynamic>>(
                            context,
                            MaterialPageRoute(
                              builder: (context) => PdfSigningScreen(certificate: cert),
                            ),
                          );
                          
                          // If PDF was selected, return to home with both cert and PDF info
                          if (result != null && context.mounted) {
                            Navigator.of(context).pop({
                              'certificate': cert,
                              'pdfFile': result['pdfFile'],
                              'signerName': result['signerName'],
                            });
                          }
                        },
                        icon: const Icon(Icons.edit),
                        label: const Text('Use for Signing'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: null,
                        icon: const Icon(Icons.block),
                        label: Text(
                          isValid ? 'Cannot Sign' : 'Expired',
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CertificateDetailsScreen(
                            certificate: cert,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.info_outline),
                    label: const Text('Details'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUsageChip(String usage, bool canSign) {
    final isSigningUsage = usage.toLowerCase().contains('digital signature') ||
        usage.toLowerCase().contains('non repudiation');
    
    return Chip(
      label: Text(
        usage,
        style: const TextStyle(fontSize: 11),
      ),
      backgroundColor: isSigningUsage
          ? Colors.green.shade50
          : Colors.grey.shade100,
      side: BorderSide(
        color: isSigningUsage ? Colors.green : Colors.grey,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
