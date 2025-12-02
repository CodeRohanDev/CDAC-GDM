import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Dialog to display certificate-key pair handles
class KeyPairHandlesDialog extends StatelessWidget {
  final List<Map<String, dynamic>> keyPairs;

  const KeyPairHandlesDialog({
    super.key,
    required this.keyPairs,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade700,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.vpn_key, color: Colors.white),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Certificate-Key Pair Handles',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Content
            Expanded(
              child: keyPairs.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 64,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 16),
                            Text(
                              'No key pairs found',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: keyPairs.length,
                      itemBuilder: (context, index) {
                        return _buildKeyPairCard(context, keyPairs[index], index);
                      },
                    ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                border: Border(top: BorderSide(color: Colors.grey.shade300)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${keyPairs.length} pair(s) found',
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _copyAllHandles(context),
                    icon: const Icon(Icons.copy_all, size: 18),
                    label: const Text('Copy All'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKeyPairCard(
    BuildContext context,
    Map<String, dynamic> pair,
    int index,
  ) {
    final label = pair['label'] as String? ?? 'Unknown';
    final certHandle = pair['handle']?.toString() ?? 'N/A';
    final privateKeyHandle = pair['privateKeyHandle']?.toString() ?? 'N/A';
    final keyType = pair['keyType'] as String? ?? 'Unknown';
    final keySize = pair['keySize'] as int? ?? 0;
    final hasPrivateKey = pair['privateKeyHandle'] != null;
    final certSize = pair['size'] as int? ?? 0;
    
    // Check if this is APDU data (no handles)
    final isApduData = certHandle == 'N/A' && privateKeyHandle == 'N/A';
    final fileId = pair['fileId'] as String? ?? pair['id'] as String? ?? 'N/A';

    // Get ID as hex string
    String idHex = 'N/A';
    if (pair['id'] != null) {
      try {
        final idData = pair['id'];
        if (idData is List) {
          idHex = idData.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ').toUpperCase();
        } else if (idData is String) {
          idHex = idData;
        }
      } catch (e) {
        // Ignore
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: isApduData 
              ? Colors.blue.shade100 
              : (hasPrivateKey ? Colors.green.shade100 : Colors.orange.shade100),
          child: Icon(
            isApduData 
                ? Icons.info 
                : (hasPrivateKey ? Icons.check_circle : Icons.warning),
            color: isApduData 
                ? Colors.blue.shade700 
                : (hasPrivateKey ? Colors.green.shade700 : Colors.orange.shade700),
          ),
        ),
        title: Text(
          'Pair ${index + 1}: $label',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          isApduData
              ? 'APDU data - No PKCS#11 handles available'
              : (hasPrivateKey
                  ? '$keyType ($keySize bits) - Private key found'
                  : 'Certificate only - No private key'),
          style: TextStyle(
            color: isApduData 
                ? Colors.blue.shade700 
                : (hasPrivateKey ? Colors.green.shade700 : Colors.orange.shade700),
            fontSize: 12,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Show APDU warning if no handles
                if (isApduData) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info, color: Colors.blue.shade700, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'APDU Method Used',
                                style: TextStyle(
                                  color: Colors.blue.shade900,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'PKCS#11 key pair finder not available. Add PKCS11KeyPairFinder.swift to Xcode project to get private key handles.',
                                style: TextStyle(
                                  color: Colors.blue.shade800,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                
                // Certificate Info
                _buildSectionHeader('📜 Certificate'),
                const SizedBox(height: 8),
                if (!isApduData) _buildInfoRow('Handle', certHandle, context),
                _buildInfoRow('File ID', fileId, context),
                _buildInfoRow('Size', '$certSize bytes', context),
                if (!isApduData) _buildInfoRow('ID', idHex, context),
                
                if (hasPrivateKey) ...[
                  const SizedBox(height: 16),
                  _buildSectionHeader('🔐 Private Key'),
                  const SizedBox(height: 8),
                  _buildInfoRow('Handle', privateKeyHandle, context, highlight: true),
                  _buildInfoRow('Type', keyType, context),
                  _buildInfoRow('Size', '$keySize bits', context),
                  _buildInfoRow('Can Sign', '✅ Yes', context),
                  
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _copyPrivateKeyHandle(context, privateKeyHandle),
                      icon: const Icon(Icons.copy, size: 18),
                      label: const Text('Copy Private Key Handle'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade700,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.warning, color: Colors.orange.shade700, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'No private key found. Cannot use for signing.',
                            style: TextStyle(
                              color: Colors.orange.shade900,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
    );
  }

  Widget _buildInfoRow(
    String label,
    String value,
    BuildContext context, {
    bool highlight = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => _copyToClipboard(context, value),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: highlight ? Colors.green.shade50 : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: highlight ? Colors.green.shade200 : Colors.grey.shade300,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        value,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          color: highlight ? Colors.green.shade900 : Colors.black87,
                          fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.copy,
                      size: 14,
                      color: Colors.grey.shade600,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _copyToClipboard(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ Copied: $text'),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _copyPrivateKeyHandle(BuildContext context, String handle) {
    Clipboard.setData(ClipboardData(text: handle));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✅ Private key handle copied to clipboard'),
        duration: Duration(seconds: 2),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _copyAllHandles(BuildContext context) {
    final buffer = StringBuffer();
    buffer.writeln('Certificate-Key Pair Handles');
    buffer.writeln('=' * 50);
    buffer.writeln();

    for (var i = 0; i < keyPairs.length; i++) {
      final pair = keyPairs[i];
      final label = pair['label'] ?? 'Unknown';
      final certHandle = pair['handle']?.toString() ?? 'N/A';
      final privateKeyHandle = pair['privateKeyHandle']?.toString() ?? 'N/A';
      final keyType = pair['keyType'] ?? 'Unknown';
      final keySize = pair['keySize'] ?? 0;

      buffer.writeln('Pair ${i + 1}: $label');
      buffer.writeln('  Certificate Handle: $certHandle');
      buffer.writeln('  Private Key Handle: $privateKeyHandle');
      buffer.writeln('  Key Type: $keyType ($keySize bits)');
      buffer.writeln();
    }

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ Copied ${keyPairs.length} key pair handle(s)'),
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.blue,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static void show(BuildContext context, List<Map<String, dynamic>> keyPairs) {
    showDialog(
      context: context,
      builder: (context) => KeyPairHandlesDialog(keyPairs: keyPairs),
    );
  }
}
