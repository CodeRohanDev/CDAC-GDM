import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import '../services/log_service.dart';
import '../services/token_service.dart';
import '../models/certificate_info.dart';

class PdfSigningScreen extends StatefulWidget {
  final CertificateInfo? certificate;
  
  const PdfSigningScreen({super.key, this.certificate});

  @override
  State<PdfSigningScreen> createState() => _PdfSigningScreenState();
}

class _PdfSigningScreenState extends State<PdfSigningScreen> {
  File? _selectedPdf;
  late final TextEditingController _signerNameController;
  
  @override
  void initState() {
    super.initState();
    // Use certificate common name if available, otherwise default
    final signerName = widget.certificate?.commonName ?? 'John Doe';
    _signerNameController = TextEditingController(text: signerName);
    
    if (widget.certificate != null) {
      LogService().info('📜 Using certificate: ${widget.certificate!.commonName}');
    }
  }

  @override
  void dispose() {
    _signerNameController.dispose();
    super.dispose();
  }

  Future<void> _pickPdf() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _selectedPdf = File(result.files.single.path!);
        });
        LogService().success('✅ PDF selected: ${result.files.single.name}');
      }
    } catch (e) {
      LogService().error('❌ Error picking PDF: $e');
    }
  }

  Future<void> _signPdf() async {
    if (_selectedPdf == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a PDF first')),
      );
      return;
    }

    if (TokenService().selectedToken == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a token first')),
      );
      return;
    }

    // Return to home screen with PDF info to start signing there
    if (mounted) {
      Navigator.of(context).pop({
        'pdfFile': _selectedPdf!,
        'signerName': _signerNameController.text,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDF Signing'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.picture_as_pdf, size: 80, color: Colors.purple),
            const SizedBox(height: 20),
            const Text(
              'Sign PDF with Token',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),
            TextField(
              controller: _signerNameController,
              decoration: const InputDecoration(
                labelText: 'Signer Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 20),
            if (_selectedPdf == null)
              ElevatedButton.icon(
                onPressed: _pickPdf,
                icon: const Icon(Icons.upload_file),
                label: const Text('Select PDF'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              )
            else
              Card(
                color: Colors.blue.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green),
                          SizedBox(width: 8),
                          Text(
                            'PDF Selected',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _selectedPdf!.path.split('/').last,
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: _pickPdf,
                        icon: const Icon(Icons.change_circle),
                        label: const Text('Change PDF'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 20),
            if (_selectedPdf != null)
              ElevatedButton.icon(
                onPressed: _signPdf,
                icon: const Icon(Icons.edit_document),
                label: const Text('Continue to Sign'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            const SizedBox(height: 20),
            Card(
              color: Colors.blue.shade100,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Column(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue),
                    SizedBox(height: 8),
                    Text(
                      'After signing, you will get 2 files:\n'
                      '1. Original PDF (unchanged)\n'
                      '2. Signature Certificate (proof of signing)\n\n'
                      'Use "Save to Files" to save to Downloads or iCloud.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
