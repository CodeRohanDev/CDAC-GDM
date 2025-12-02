// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import '../services/gdm_service.dart';
import '../services/token_service.dart';
import '../services/log_service.dart';
import '../services/pdf_signing_service.dart';
import '../main.dart';
import '../models/gdm_error.dart';
import '../widgets/pin_entry_dialog.dart';
import '../widgets/error_dialog.dart';
import '../widgets/key_pair_handles_dialog.dart';
import 'token_selection_screen.dart';
import 'log_viewer_screen.dart';
import '../models/certificate_info.dart';
import '../utils/base64_sanitizer.dart';
import '../utils/asn1_certificate_decoder.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _dataController = TextEditingController();
  String _selectedOperation = 'sign';
  bool _requireConfirmation = false;
  String _dataInputMethod = 'random'; // 'random' or 'custom'
  String _algorithm = 'rsa'; // 'rsa' or 'ecc'
  String? _lastResult;
  String? _lastError;
  bool _isProcessing = false;
  String? _signedPdfPath;
  List<int>? _originalDataBytes; // Store original data for display

  // PDF signing state
  File? _pdfToSign;
  String? _pdfSignerName;
  bool _isPdfSigning = false;

  // Certificate state
  List<Map<String, dynamic>>? _certificates;
  bool _isLoadingCertificates = false;

  // PIN verification state
  bool _isVerifyingPin = false;
  bool? _pinVerified; // null = not verified, true = verified, false = failed

  // Token structure state
  bool _isLoadingStructure = false;
  Map<String, dynamic>? _tokenStructure;

  @override
  void initState() {
    super.initState();
    // Register result handler
    globalResultHandler = handleResult;
    // Load certificates
    _loadCertificates();
  }

  Future<void> _loadCertificates() async {
    if (TokenService().selectedToken == null) {
      LogService().warning('⚠️ No token selected, skipping certificate load');
      return;
    }

    setState(() {
      _isLoadingCertificates = true;
    });

    LogService().info('📜 Loading certificates from token...');
    LogService().info('Token: ${TokenService().selectedToken!.name}');

    try {
      final success = await GDMService.getCertificates();
      if (!success) {
        LogService().error(
          '❌ Failed to call GDM for certificates - GDM app may not be installed',
        );
        setState(() {
          _isLoadingCertificates = false;
        });
      } else {
        LogService().success('✅ GDM call successful, waiting for response...');
      }
      // Result will be handled in handleResult callback
    } catch (e, stackTrace) {
      LogService().error('❌ Error loading certificates: $e');
      LogService().error('Stack trace: $stackTrace');
      setState(() {
        _isLoadingCertificates = false;
      });
    }
  }

  @override
  void dispose() {
    _dataController.dispose();
    // Only clear handler if it's still ours
    if (globalResultHandler == handleResult) {
      globalResultHandler = null;
    }
    super.dispose();
  }

  // Restore handler when returning to this screen
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Restore our handler when screen becomes active again
    globalResultHandler = handleResult;
  }

  void handleResult(Uri uri) {
    // Check if widget is still mounted
    if (!mounted) {
      LogService().warning('⚠️ Home screen not mounted, ignoring result');
      return;
    }

    final status = uri.queryParameters['status'];
    final resultData = uri.queryParameters['resultData'];
    final errorCode = uri.queryParameters['errorCode'];
    final errorMsg = uri.queryParameters['errorMsg'];

    // Check if this is a PIN verification response
    if (_isVerifyingPin) {
      _handlePinVerificationResult(uri);
      return;
    }

    // Check if this is a certificate response
    if (_isLoadingCertificates) {
      _handleCertificateResult(uri);
      return;
    }

    // Check if this is a token structure response
    if (_isLoadingStructure) {
      _handleTokenStructureResult(uri);
      return;
    }

    // Check if this is a PDF signing operation
    if (_isPdfSigning && _pdfToSign != null) {
      _handlePdfSigningResult(uri);
      return;
    }

    setState(() {
      _isProcessing = false;
      if (status == 'ok' && resultData != null) {
        // Convert base64url back to base64
        // First, remove any whitespace that might have been introduced
        var cleanedData = resultData.replaceAll(RegExp(r'\s+'), '');

        // Replace - with +, _ with /, and add = padding
        var base64String = cleanedData
            .replaceAll('-', '+')
            .replaceAll('_', '/');

        // Add padding if needed
        while (base64String.length % 4 != 0) {
          base64String += '=';
        }

        _lastResult = base64String;
        _lastError = null;

        LogService().debug('Received signature: ${base64String.length} chars');
      } else {
        _lastResult = null;
        _lastError = errorMsg ?? errorCode ?? 'Unknown error';

        // Show error dialog with GDM error
        final error = GDMError.fromUri(uri);
        if (mounted) {
          ErrorSnackbar.show(context, error);
        }
      }
    });

    // Close loading dialog if open
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _handleCertificateResult(Uri uri) {
    if (!mounted) return;

    LogService().debug('📥 Certificate result received');
    LogService().debug('URI: $uri');

    final status = uri.queryParameters['status'];
    final certificatesParam = uri.queryParameters['certificates'];
    final errorCode = uri.queryParameters['errorCode'];
    final debugLog = uri.queryParameters['debugLog'];

    // Log debug information from GDM
    if (debugLog != null && debugLog.isNotEmpty) {
      LogService().info('🔍 GDM Debug Log:');
      final logs = debugLog.split(' | ');
      for (final log in logs) {
        if (log.isNotEmpty) {
          LogService().info('  $log');
        }
      }
    }

    setState(() {
      _isLoadingCertificates = false;
    });

    if (status == 'ok' && certificatesParam != null) {
      try {
        LogService().debug('Parsing certificates JSON...');
        // Parse the JSON string directly (it's URL-encoded, not base64)
        final data = jsonDecode(certificatesParam);

        if (data is List) {
          setState(() {
            _certificates = List<Map<String, dynamic>>.from(data);
          });
          LogService().success(
            '✅ Loaded ${_certificates!.length} certificates',
          );

          // Log certificate details (raw, without parsing)
          for (var i = 0; i < _certificates!.length; i++) {
            final cert = _certificates![i];
            final label = cert['label'] ?? 'Unknown';
            final fileId = cert['fileId'] ?? cert['id'] ?? 'Unknown';
            final size = cert['size'] ?? 0;
            LogService().info(
              'Certificate ${i + 1}: $label - File: $fileId - Size: $size bytes',
            );
          }
        } else {
          LogService().error(
            '❌ Invalid certificate data format - expected List, got ${data.runtimeType}',
          );
        }
      } catch (e, stackTrace) {
        LogService().error('❌ Error parsing certificates: $e');
        LogService().error('Stack trace: $stackTrace');
      }
    } else {
      final error = GDMError.fromUri(uri);
      LogService().error('❌ Failed to load certificates: ${error.message}');
      LogService().debug(
        'Status: $status, certificatesParam: $certificatesParam',
      );

      // Check if PIN verification is required
      if (errorCode == 'PIN_REQUIRED' || error.message.contains('PIN')) {
        LogService().info('🔑 PIN verification required, prompting user...');
        _promptForPinAndLoadCertificates();
      } else if (mounted) {
        ErrorSnackbar.show(context, error);
      }
    }
  }

  Future<void> _promptForPinAndLoadCertificates() async {
    if (!mounted) return;

    final pin = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const PinEntryDialog(),
    );

    if (pin == null) {
      LogService().info('❌ User cancelled PIN entry');
      return;
    }

    setState(() {
      _isLoadingCertificates = true;
    });

    LogService().info('🔑 Loading certificates with PIN...');

    try {
      final success = await GDMService.getCertificates(pin: pin);
      if (!success) {
        LogService().error('❌ Failed to call GDM for certificates');
        setState(() {
          _isLoadingCertificates = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to communicate with GDM')),
          );
        }
      }
      // Result will be handled in handleResult callback
    } catch (e) {
      LogService().error('❌ Error loading certificates: $e');
      setState(() {
        _isLoadingCertificates = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _handleTokenStructureResult(Uri uri) {
    if (!mounted) return;

    LogService().debug('📥 Token structure result received');

    final status = uri.queryParameters['status'];
    final structureParam = uri.queryParameters['structure'];

    setState(() {
      _isLoadingStructure = false;
    });

    if (status == 'ok' && structureParam != null) {
      try {
        final data = jsonDecode(structureParam);
        setState(() {
          _tokenStructure = data as Map<String, dynamic>;
        });
        LogService().success('✅ Token structure loaded');

        // Show structure dialog
        if (mounted) {
          _showTokenStructureDialog();
        }
      } catch (e) {
        LogService().error('❌ Error parsing token structure: $e');
      }
    } else {
      final error = GDMError.fromUri(uri);
      LogService().error('❌ Failed to load token structure: ${error.message}');

      if (mounted) {
        ErrorSnackbar.show(context, error);
      }
    }
  }

  Future<void> _loadTokenStructure() async {
    if (!mounted) return;

    final pin = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const PinEntryDialog(),
    );

    if (pin == null) {
      LogService().info('❌ User cancelled PIN entry');
      return;
    }

    setState(() {
      _isLoadingStructure = true;
    });

    LogService().info('🔍 Loading token structure...');

    try {
      final success = await GDMService.getTokenStructure(pin: pin);
      if (!success) {
        LogService().error('❌ Failed to call GDM for token structure');
        setState(() {
          _isLoadingStructure = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to communicate with GDM')),
          );
        }
      }
    } catch (e) {
      LogService().error('❌ Error loading token structure: $e');
      setState(() {
        _isLoadingStructure = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _showTokenStructureDialog() {
    if (_tokenStructure == null) return;

    final jsonString = const JsonEncoder.withIndent('  ').convert(_tokenStructure);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.account_tree, color: Colors.blue),
            SizedBox(width: 8),
            Text('Token Structure'),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: SelectableText(
                    jsonString,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: jsonString));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('✅ Token structure copied to clipboard'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            icon: const Icon(Icons.copy),
            label: const Text('Copy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _handlePinVerificationResult(Uri uri) {
    if (!mounted) return;

    LogService().debug('📥 PIN verification result received');
    LogService().debug('URI: $uri');
    LogService().debug('Query params: ${uri.queryParameters}');

    final status = uri.queryParameters['status'];
    final errorMsg = uri.queryParameters['errorMsg'];
    final errorCode = uri.queryParameters['errorCode'];

    setState(() {
      _isVerifyingPin = false;
    });

    // Close loading dialog if open
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }

    if (status == 'ok') {
      setState(() {
        _pinVerified = true;
      });
      LogService().success('✅ PIN verified successfully');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ PIN verified successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else {
      setState(() {
        _pinVerified = false;
      });

      final error = GDMError.fromUri(uri);
      LogService().error('❌ PIN verification failed');
      LogService().error('Error code: ${error.code}');
      LogService().error('Error message: ${error.message}');

      if (mounted) {
        ErrorDialog.show(
          context,
          error,
          onRetry: error.isRecoverable ? _verifyPinStandalone : null,
        );
      }
    }
  }

  Future<void> _verifyPinStandalone() async {
    if (!mounted) return;

    final pin = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const PinEntryDialog(),
    );

    if (pin == null) {
      LogService().info('❌ User cancelled PIN entry');
      return;
    }

    setState(() {
      _isVerifyingPin = true;
      _pinVerified = null;
    });

    LogService().info('🔑 Verifying PIN with token...');

    // Show loading dialog
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Verifying PIN with token...'),
                ],
              ),
            ),
          ),
        ),
      );
    }

    try {
      final success = await GDMService.verifyPIN(pin);
      if (!success) {
        LogService().error('❌ Failed to call GDM for PIN verification');
        setState(() {
          _isVerifyingPin = false;
        });
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to communicate with GDM')),
        );
        return;
      }

      // Wait for callback with timeout
      LogService().info('⏳ Waiting for PIN verification response...');
      await Future.delayed(const Duration(seconds: 10));

      // Check if we got a response
      if (_isVerifyingPin) {
        // Timeout - no response received
        LogService().error(
          '⏱️ PIN verification timeout - no response from GDM',
        );
        setState(() {
          _isVerifyingPin = false;
          _pinVerified = false;
        });

        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                '⏱️ Timeout: No response from GDM. Check Console.app for errors.',
              ),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 5),
            ),
          );
        }
      }
    } catch (e) {
      LogService().error('❌ Error verifying PIN: $e');
      setState(() {
        _isVerifyingPin = false;
      });
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void _handlePdfSigningResult(Uri uri) {
    if (!mounted) return;

    final status = uri.queryParameters['status'];
    final resultData = uri.queryParameters['resultData'];

    setState(() {
      _isProcessing = false;
    });

    // Close loading dialog if open
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }

    if (status == 'ok' && resultData != null) {
      LogService().success('✅ Signature received from token');
      _embedPdfSignature(resultData);
    } else {
      LogService().error('❌ PDF signing failed');
      setState(() {
        _isPdfSigning = false;
        _pdfToSign = null;
        _pdfSignerName = null;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('PDF signing failed')));
    }
  }

  Future<void> _embedPdfSignature(String signatureBase64) async {
    if (!mounted || _pdfToSign == null) return;

    try {
      final pdfBytes = await _pdfToSign!.readAsBytes();
      final hash = PdfSigningService.computePdfHash(pdfBytes);

      LogService().info('📝 Embedding signature in PDF...');

      final signedPdf = await PdfSigningService.addSignatureAnnotation(
        originalPdfBytes: pdfBytes,
        signatureBase64: signatureBase64,
        signerName: _pdfSignerName ?? 'Unknown',
        pdfHash: hash,
      );

      if (!mounted) return;

      setState(() {
        _signedPdfPath = signedPdf.path;
        _isPdfSigning = false;
        _pdfToSign = null;
        _pdfSignerName = null;
      });

      LogService().success('🎉 PDF signed successfully!');
    } catch (e) {
      LogService().error('❌ Error embedding signature: $e');

      if (!mounted) return;

      setState(() {
        _isPdfSigning = false;
        _pdfToSign = null;
        _pdfSignerName = null;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _startPdfSigning() async {
    // Check if certificates are loaded
    if (_certificates == null || _certificates!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please wait for certificates to load')),
      );
      return;
    }

    // Show certificates bottom sheet to select certificate first
    _showCertificatesBottomSheet();
  }

  /// Handle PDF signing when initiated from certificate selection
  Future<void> _handlePdfSigningFromCertificate(
    Map<String, dynamic> result,
    CertificateInfo cert,
  ) async {
    final pdfFile = result['pdfFile'] as File;
    final signerName = result['signerName'] as String;

    // Ask for PIN and verify before signing
    if (mounted) {
      final pin = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (context) => const PinEntryDialog(),
      );

      if (pin == null) {
        LogService().info('❌ User cancelled PIN entry');
        return;
      }

      LogService().info('🔑 Verifying PIN with token...');

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Verifying PIN...'),
                ],
              ),
            ),
          ),
        ),
      );

      setState(() {
        _isVerifyingPin = true;
      });

      bool pinVerified = false;
      try {
        final success = await GDMService.verifyPIN(pin);
        if (success) {
          // Wait up to 10 seconds for PIN verification response
          await Future.delayed(const Duration(seconds: 10));
          pinVerified = _pinVerified == true;
        }
      } catch (e) {
        LogService().error('❌ Error verifying PIN: $e');
      }

      setState(() {
        _isVerifyingPin = false;
      });

      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }

      if (!pinVerified) {
        LogService().error('❌ PIN verification failed, aborting signing');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ PIN verification failed. Please try again.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
        return;
      }

      LogService().success(
        '✅ PIN verified, proceeding with signing using certificate: ${cert.commonName}',
      );
    }

    setState(() {
      _pdfToSign = pdfFile;
      _pdfSignerName = signerName;
      _isPdfSigning = true;
      _isProcessing = true;
      _signedPdfPath = null;
    });

    try {
      LogService().info('📄 Reading PDF file...');
      final pdfBytes = await pdfFile.readAsBytes();
      LogService().info('PDF size: ${pdfBytes.length} bytes');

      final hash = PdfSigningService.computePdfHash(pdfBytes);
      LogService().info(
        'Hash: ${hash.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}',
      );

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(20.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Signing PDF with token...'),
                  ],
                ),
              ),
            ),
          ),
        );
      }

      LogService().info('🔐 Sending hash to GDM for signing...');
      final success = await GDMService.openGDM(
        operation: 'sign',
        dataBytes: hash,
        requireConfirmation: false,
      );

      if (!success) {
        throw Exception('Failed to open GDM');
      }
    } catch (e) {
      LogService().error('❌ Error: $e');

      if (mounted) {
        setState(() {
          _isProcessing = false;
          _isPdfSigning = false;
          _pdfToSign = null;
          _pdfSignerName = null;
        });

        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  /// Show raw certificates - NO PARSING, just display raw Base64 data
  List<CertificateInfo> _parseCertificates() {
    if (_certificates == null) return [];

    LogService().info(
      '📜 Showing ${_certificates!.length} raw certificate files...',
    );

    final rawCerts = <CertificateInfo>[];

    for (var i = 0; i < _certificates!.length; i++) {
      final cert = _certificates![i];
      final certValue =
          (cert['certificateData'] ?? cert['certValue']) as String?;

      if (certValue == null) {
        LogService().warning('Certificate file $i has no certValue');
        continue;
      }

      final fileId = cert['fileId'] ?? 'Unknown';
      final size = cert['size'] ?? certValue.length;
      final keyUsage = cert['keyUsage'] ?? 'Unknown';

      // Sanitize the Base64 data (safety net - iOS should already do this)
      final sanitizedCertValue = Base64Sanitizer.sanitize(certValue);

      // Log sanitization stats
      final stats = Base64Sanitizer.getStats(certValue);
      if (stats['removedChars'] > 0) {
        LogService().warning(
          'Certificate $i: Removed ${stats['removedChars']} invalid characters',
        );
      }

      LogService().info(
        'Certificate $i: File $fileId, Size: $size bytes, Type: $keyUsage',
      );

      // Create a CertificateInfo with minimal data for raw display
      final rawCert = CertificateInfo(
        commonName: 'Certificate $i (File $fileId)',
        organization: 'Raw Certificate Data',
        organizationalUnit: '',
        country: keyUsage,
        state: '',
        locality: '',
        emailAddress: '',
        issuerCommonName: 'Size: $size bytes',
        issuerOrganization: '',
        issuerCountry: '',
        notBefore: DateTime.now(),
        notAfter: DateTime.now().add(const Duration(days: 365)),
        serialNumber: fileId,
        signatureAlgorithm: 'Unknown',
        publicKeyAlgorithm: 'Unknown',
        publicKeySize: 0,
        keyUsage: ['Tap to view raw Base64 data'],
        extendedKeyUsage: [],
        certificatePem: Base64Sanitizer.toPEM(sanitizedCertValue),
        certificateDer: Uint8List(0),
        publicKey: Uint8List(0),
        fingerprint: '',
        rawCertificateData: sanitizedCertValue, // Store sanitized Base64
      );

      rawCerts.add(rawCert);
      LogService().success('✅ Certificate $i: $fileId ($size bytes)');
    }

    LogService().info('📜 Total certificates: ${rawCerts.length}');
    return rawCerts;
  }

  /// Show key pair handles dialog
  void _showKeyPairHandles() {
    if (_certificates == null || _certificates!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No certificates loaded. Load certificates first.')),
      );
      return;
    }

    LogService().info('🔑 Showing key pair handles for ${_certificates!.length} certificate(s)');
    KeyPairHandlesDialog.show(context, _certificates!);
  }

  /// Show certificates in a bottom sheet - RAW DATA from Swift
  void _showCertificatesBottomSheet() {
    if (_certificates == null || _certificates!.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No certificates loaded')));
      return;
    }

    LogService().info(
      '📜 Showing ${_certificates!.length} RAW certificates from Swift',
    );

    // Log raw certificate data
    for (var i = 0; i < _certificates!.length; i++) {
      final cert = _certificates![i];
      LogService().info(
        'Certificate $i: ${cert['subject']} - ${cert['size']} bytes - File: ${cert['fileId']}',
      );
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Title
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'RAW Certificates (${_certificates!.length} files)',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Divider(height: 1),
              // Certificate list - RAW DATA
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: _certificates!.length,
                  itemBuilder: (context, index) {
                    final rawCert = _certificates![index];
                    return _buildRawCertificateCard(rawCert, index);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build a RAW certificate card - shows data directly from Swift without Dart parsing
  Widget _buildRawCertificateCard(Map<String, dynamic> rawCert, int index) {
    final subject = rawCert['subject'] as String? ?? 'Unknown';
    final fileId = rawCert['fileId'] as String? ?? 'Unknown';
    final size = rawCert['size'] as int? ?? 0;
    final keyUsage = rawCert['keyUsage'] as String? ?? 'Unknown';
    final certValue = rawCert['certValue'] as String? ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // File ID badge
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.blue),
                  ),
                  child: Text(
                    fileId,
                    style: const TextStyle(
                      color: Colors.blue,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.green),
                  ),
                  child: Text(
                    '$size bytes',
                    style: const TextStyle(color: Colors.green, fontSize: 12),
                  ),
                ),
                const Spacer(),
                Text(
                  'File ${index + 1}',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Type
            Text(
              keyUsage,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            // Subject from Swift
            Text(
              'Subject: $subject',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),
            const SizedBox(height: 4),
            // Base64 preview
            Text(
              'Base64: ${certValue.length > 50 ? '${certValue.substring(0, 50)}...' : certValue}',
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 11,
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: 12),
            // Action buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      // Try to parse and sign
                      _tryParseAndSign(rawCert);
                    },
                    icon: const Icon(Icons.edit, size: 18),
                    label: const Text('Sign PDF'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => _showRawCertDetails(rawCert),
                  icon: const Icon(Icons.info_outline, size: 18),
                  label: const Text('Details'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Try to parse certificate and start signing
  void _tryParseAndSign(Map<String, dynamic> rawCert) {
    final certValue = rawCert['certValue'] as String?;
    final certPem = rawCert['certPem'] as String?; // PEM format from backend

    if (certValue == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No certificate data')));
      return;
    }

    try {
      final parsed = CertificateInfo.fromBase64(certValue, pemFormat: certPem);
      if (parsed != null) {
        _selectPdfAndSign(parsed);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to parse certificate')),
        );
      }
    } catch (e) {
      LogService().error('❌ Parse error: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Parse error: $e')));
    }
  }

  /// Show raw certificate details with ASN.1 parsed data
  void _showRawCertDetails(Map<String, dynamic> rawCert) {
    final certValue = rawCert['certValue'] as String? ?? '';

    // Step 1: Clean the Base64 string
    final cleanBase64 = Base64Sanitizer.sanitize(certValue);
    LogService().debug(
      'Base64 length: ${cleanBase64.length}, first 20 chars: ${cleanBase64.substring(0, cleanBase64.length > 20 ? 20 : cleanBase64.length)}',
    );

    // Step 2: Convert Base64 to DER bytes
    Uint8List? derBytes;
    try {
      derBytes = Uint8List.fromList(base64Decode(cleanBase64));
      LogService().debug(
        'DER bytes: ${derBytes.length}, first 10 bytes: ${derBytes.take(10).map((b) => '0x${b.toRadixString(16).padLeft(2, '0')}').join(' ')}',
      );

      // Remove trailing null bytes (padding from token)
      int actualLength = derBytes.length;
      while (actualLength > 0 && derBytes[actualLength - 1] == 0x00) {
        actualLength--;
      }
      if (actualLength < derBytes.length) {
        LogService().debug(
          'Trimmed ${derBytes.length - actualLength} trailing null bytes',
        );
        derBytes = derBytes.sublist(0, actualLength);
      }
    } catch (e) {
      LogService().error('Failed to decode Base64 to DER: $e');
    }

    // Step 3: Parse DER bytes using ASN.1 decoder
    ASN1DecodedCertificate? decoded;
    if (derBytes != null && derBytes.isNotEmpty) {
      LogService().debug(
        'Parsing DER: ${derBytes.length} bytes, tag: 0x${derBytes[0].toRadixString(16)}',
      );
      decoded = ASN1CertificateDecoder.decodeFromDer(derBytes);
      if (decoded != null) {
        LogService().success(
          'ASN.1 parsing successful: ${decoded.subject.commonName}',
        );
      } else {
        LogService().error('ASN.1 parsing failed for ${derBytes.length} bytes');
      }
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


    // Step 4: Format as PEM for display
    final certPem = _formatAsPem(certValue);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Certificate Details'),
        content: SizedBox(
          width: double.maxFinite,
          child: DefaultTabController(
            length: 3, // Changed from 2 to 3
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const TabBar(
                  tabs: [
                    Tab(text: 'Parsed Data'),
                    Tab(text: 'PEM Format'),
                    Tab(text: 'DER Format'), // Added third tab
                  ],
                ),
                SizedBox(
                  height: 400,
                  child: TabBarView(
                    children: [
                      // Tab 1: Parsed ASN.1 Data
                      SingleChildScrollView(
                        padding: const EdgeInsets.all(8),
                        child: decoded != null
                            ? _buildParsedCertView(decoded)
                            : _buildRawCertView(rawCert),
                      ),

                      // Tab 2: PEM Format
                      SingleChildScrollView(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: SelectableText(
                                certPem,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: certPem));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('PEM copied to clipboard'),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.copy, size: 16),
                              label: const Text('Copy PEM'),
                            ),
                          ],
                        ),
                      ),

                      // Tab 3: DER Format (NEW)
                      SingleChildScrollView(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'DER Format (Binary)',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Size: ${derBytes?.length ?? 0} bytes',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade900,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: SelectableText(
                                derBytes != null ? _formatHexDump(derBytes) : 'No DER data available',
                                style: const TextStyle(
                                  fontSize: 9,
                                  fontFamily: 'monospace',
                                  color: Colors.cyanAccent,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: () {
                                // Get DER bytes from the certificate
                                final certValue = rawCert['certValue'] as String? ?? '';
                                if (certValue.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('No certificate data available'),
                                    ),
                                  );
                                  return;
                                }
                                
                                try {
                                  final cleanBase64 = Base64Sanitizer.sanitize(certValue);
                                  final derBytes = base64Decode(cleanBase64);
                                  final hex = derBytes
                                      .map((b) => b.toRadixString(16).padLeft(2, '0'))
                                      .join('');
                                  
                                  Clipboard.setData(ClipboardData(text: hex));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('DER hex copied to clipboard'),
                                    ),
                                  );
                                } catch (e) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Error: $e'),
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(Icons.copy, size: 16),
                              label: const Text('Copy DER Hex'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  /// Build parsed certificate view from ASN.1 decoded data
  Widget _buildParsedCertView(ASN1DecodedCertificate cert) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Subject
        _buildCertSection('Subject', [
          if (cert.subject.commonName.isNotEmpty)
            _buildCertInfoRow('Common Name (CN)', cert.subject.commonName),
          if (cert.subject.organization.isNotEmpty)
            _buildCertInfoRow('Organization (O)', cert.subject.organization),
          if (cert.subject.organizationalUnit.isNotEmpty)
            _buildCertInfoRow('Org Unit (OU)', cert.subject.organizationalUnit),
          if (cert.subject.country.isNotEmpty)
            _buildCertInfoRow('Country (C)', cert.subject.country),
          if (cert.subject.state.isNotEmpty)
            _buildCertInfoRow('State (ST)', cert.subject.state),
          if (cert.subject.locality.isNotEmpty)
            _buildCertInfoRow('Locality (L)', cert.subject.locality),
        ]),

        // Issuer
        _buildCertSection('Issuer', [
          if (cert.issuer.commonName.isNotEmpty)
            _buildCertInfoRow('Common Name (CN)', cert.issuer.commonName),
          if (cert.issuer.organization.isNotEmpty)
            _buildCertInfoRow('Organization (O)', cert.issuer.organization),
          if (cert.issuer.country.isNotEmpty)
            _buildCertInfoRow('Country (C)', cert.issuer.country),
        ]),

        // Validity
        _buildCertSection('Validity', [
          _buildCertInfoRow(
            'Not Before',
            _formatCertDateTime(cert.validity.notBefore),
          ),
          _buildCertInfoRow(
            'Not After',
            _formatCertDateTime(cert.validity.notAfter),
          ),
          _buildCertInfoRow(
            'Status',
            cert.isValid
                ? '✅ Valid'
                : '❌ ${cert.isExpired ? "Expired" : "Not Yet Valid"}',
          ),
          _buildCertInfoRow(
            'Days Until Expiry',
            '${cert.daysUntilExpiry} days',
          ),
        ]),

        // Certificate Info
        _buildCertSection('Certificate Info', [
          _buildCertInfoRow('Version', 'v${cert.version}'),
          _buildCertInfoRow('Serial Number', cert.serialNumber),
          _buildCertInfoRow('Signature Algorithm', cert.signatureAlgorithm),
        ]),

        // Public Key
        _buildCertSection('Public Key', [
          _buildCertInfoRow('Algorithm', cert.publicKeyInfo.algorithmName),
          _buildCertInfoRow('Key Size', '${cert.publicKeyInfo.keySize} bits'),
          if (cert.publicKeyInfo.curveName != null)
            _buildCertInfoRow('Curve', cert.publicKeyInfo.curveName!),
        ]),

        // Key Usage
        if (cert.keyUsage.isNotEmpty)
          _buildCertSection('Key Usage', [
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: cert.keyUsage
                  .map(
                    (u) => Chip(
                      label: Text(u, style: const TextStyle(fontSize: 10)),
                      padding: EdgeInsets.zero,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  )
                  .toList(),
            ),
          ]),

        // Extended Key Usage
        if (cert.extendedKeyUsage.isNotEmpty)
          _buildCertSection('Extended Key Usage', [
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: cert.extendedKeyUsage
                  .map(
                    (u) => Chip(
                      label: Text(u, style: const TextStyle(fontSize: 10)),
                      padding: EdgeInsets.zero,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  )
                  .toList(),
            ),
          ]),
      ],
    );
  }

  /// Build raw certificate view (fallback when ASN.1 parsing fails)
  Widget _buildRawCertView(Map<String, dynamic> rawCert) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '⚠️ Could not parse certificate ASN.1 structure',
          style: TextStyle(color: Colors.orange),
        ),
        const SizedBox(height: 8),
        _buildCertInfoRow(
          'File ID',
          rawCert['fileId']?.toString() ?? 'Unknown',
        ),
        _buildCertInfoRow('Size', '${rawCert['size']} bytes'),
        _buildCertInfoRow('Type', rawCert['keyUsage']?.toString() ?? 'Unknown'),
        _buildCertInfoRow(
          'Subject',
          rawCert['subject']?.toString() ?? 'Unknown',
        ),
      ],
    );
  }

  Widget _buildCertSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: Colors.blue,
          ),
        ),
        const Divider(height: 8),
        ...children,
      ],
    );
  }

  Widget _buildCertInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
          Expanded(
            child: SelectableText(value, style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  String _formatCertDateTime(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  /// Format Base64 certificate as PEM with proper headers
  String _formatAsPem(String base64Cert) {
    if (base64Cert.isEmpty) return 'No certificate data';

    // Use Base64Sanitizer to clean the input (removes PEM headers, whitespace, invalid chars)
    final cleaned = Base64Sanitizer.sanitize(base64Cert);

    if (cleaned.isEmpty) return 'No valid Base64 data';

    // Split into 64-character lines with explicit newlines
    final lines = <String>[];
    lines.add('-----BEGIN CERTIFICATE-----');
    for (int i = 0; i < cleaned.length; i += 64) {
      final end = (i + 64 < cleaned.length) ? i + 64 : cleaned.length;
      lines.add(cleaned.substring(i, end));
    }
    lines.add('-----END CERTIFICATE-----');

    return lines.join('\n');
  }

  /// Build a certificate card for the bottom sheet
  Widget _buildCertificateCard(CertificateInfo cert, int index) {
    final isValid = cert.isValid;
    final statusColor = isValid ? Colors.green : Colors.red;
    final canSign = cert.keyUsage.any(
      (usage) =>
          usage.toLowerCase().contains('digital signature') ||
          usage.toLowerCase().contains('non repudiation'),
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status badge
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: statusColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isValid ? Icons.check_circle : Icons.error,
                        size: 14,
                        color: statusColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        cert.validityStatus,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  'Certificate ${index + 1}',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Common Name
            Text(
              cert.commonName,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            // Organization
            if (cert.organization.isNotEmpty)
              Text(
                cert.organization,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
              ),
            const SizedBox(height: 4),
            // Validity
            Text(
              'Valid until: ${cert.notAfter.day}/${cert.notAfter.month}/${cert.notAfter.year}',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
            const SizedBox(height: 12),
            // Action buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: canSign && isValid
                        ? () {
                            Navigator.pop(context); // Close bottom sheet
                            _selectPdfAndSign(cert);
                          }
                        : null,
                    icon: const Icon(Icons.edit, size: 18),
                    label: const Text('Sign PDF'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => _showCertificateDetails(cert),
                  icon: const Icon(Icons.info_outline, size: 18),
                  label: const Text('Details'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Show certificate details in a dialog
  void _showCertificateDetails(CertificateInfo cert) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.badge, color: Colors.blue),
            const SizedBox(width: 8),
            const Expanded(child: Text('Certificate Details')),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDetailSection('Subject', [
                  _buildDetailRow('Common Name', cert.commonName),
                  _buildDetailRow('Organization', cert.organization),
                  if (cert.organizationalUnit.isNotEmpty)
                    _buildDetailRow('Org Unit', cert.organizationalUnit),
                  _buildDetailRow('Country', cert.country),
                ]),
                const Divider(),
                _buildDetailSection('Issuer', [
                  _buildDetailRow('Common Name', cert.issuerCommonName),
                  _buildDetailRow('Organization', cert.issuerOrganization),
                ]),
                const Divider(),
                _buildDetailSection('Validity', [
                  _buildDetailRow(
                    'Valid From',
                    '${cert.notBefore.day}/${cert.notBefore.month}/${cert.notBefore.year}',
                  ),
                  _buildDetailRow(
                    'Valid Until',
                    '${cert.notAfter.day}/${cert.notAfter.month}/${cert.notAfter.year}',
                  ),
                  _buildDetailRow('Days Left', '${cert.daysUntilExpiry} days'),
                ]),
                const Divider(),
                _buildDetailSection('Key Info', [
                  _buildDetailRow('Algorithm', cert.publicKeyAlgorithm),
                  _buildDetailRow('Key Size', '${cert.publicKeySize} bits'),
                  _buildDetailRow('Signature', cert.signatureAlgorithm),
                ]),
                if (cert.keyUsage.isNotEmpty) ...[
                  const Divider(),
                  _buildDetailSection('Key Usage', [
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: cert.keyUsage
                          .map(
                            (u) => Chip(
                              label: Text(
                                u,
                                style: const TextStyle(fontSize: 10),
                              ),
                              padding: EdgeInsets.zero,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                            ),
                          )
                          .toList(),
                    ),
                  ]),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.blue,
          ),
        ),
        const SizedBox(height: 8),
        ...children,
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  /// Select PDF and start signing with the given certificate
  Future<void> _selectPdfAndSign(CertificateInfo cert) async {
    // Pick PDF file
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result == null || result.files.single.path == null) {
        return;
      }

      final pdfFile = File(result.files.single.path!);
      LogService().success('✅ PDF selected: ${result.files.single.name}');

      // Start signing with the certificate's common name as signer
      _handlePdfSigningFromCertificate({
        'pdfFile': pdfFile,
        'signerName': cert.commonName,
      }, cert);
    } catch (e) {
      LogService().error('❌ Error picking PDF: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _saveToLocation(String signedPdfPath) async {
    try {
      LogService().info('📁 Opening folder picker...');

      // Check if file exists
      final signedFile = File(signedPdfPath);

      if (!await signedFile.exists()) {
        LogService().error('❌ Signed PDF not found');
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Signed PDF not found')));
        }
        return;
      }

      // Let user pick a directory
      String? selectedDirectory = await FilePicker.platform.getDirectoryPath(
        dialogTitle: 'Select folder to save signed PDF',
      );

      if (selectedDirectory == null) {
        LogService().info('📁 User cancelled folder selection');
        return;
      }

      LogService().info('📁 Selected directory: $selectedDirectory');

      // Get filename from path
      final filename = signedPdfPath.split('/').last;

      // Copy file to selected directory
      final newPath = '$selectedDirectory/$filename';
      await signedFile.copy(newPath);

      LogService().success('✅ Saved: $filename');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Signed PDF saved to:\n$selectedDirectory'),
            duration: const Duration(seconds: 3),
          ),
        );
      }

      LogService().success('✅ Signed PDF saved successfully!');
    } catch (e, stackTrace) {
      LogService().error('❌ Error saving PDF: $e');
      LogService().error('Stack trace: $stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error saving: $e')));
      }
    }
  }

  Future<void> _sharePdf(String signedPdfPath) async {
    try {
      LogService().info('📤 Preparing to share signed PDF...');

      // Check if signed PDF exists
      final signedFile = File(signedPdfPath);
      if (!await signedFile.exists()) {
        LogService().error('❌ Signed PDF not found at: $signedPdfPath');
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Signed PDF not found')));
        }
        return;
      }

      LogService().success('✅ Found signed PDF');
      LogService().info('📤 Sharing signed PDF...');

      // Get the screen size for sharePositionOrigin (required on iPad)
      final box = context.findRenderObject() as RenderBox?;
      final sharePositionOrigin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : null;

      final result = await Share.shareXFiles(
        [XFile(signedPdfPath)],
        subject: 'Digitally Signed PDF',
        text: 'PDF document with digital signature on every page',
        sharePositionOrigin: sharePositionOrigin,
      );

      LogService().success('✅ Share dialog opened - ${result.status}');
      LogService().info(
        '💡 Tip: Use "Save to Files" to save to Downloads folder',
      );
    } catch (e, stackTrace) {
      LogService().error('❌ Error sharing PDF: $e');
      LogService().error('Stack trace: $stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error sharing: $e')));
      }
    }
  }

  Widget _buildTokenInfoCard() {
    final token = TokenService().selectedToken!;

    return InkWell(
      onTap: () {
        // Tapping the card refreshes certificate count
        if (!_isLoadingCertificates) {
          _loadCertificates();
        }
      },
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: token.isConnected
                        ? Colors.green.shade100
                        : Colors.red.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.usb,
                    color: token.isConnected
                        ? Colors.green.shade700
                        : Colors.red.shade700,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        token.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        token.manufacturer,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Colors.grey.shade400,
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),
            _buildInfoRow(
              icon: Icons.circle,
              iconColor: token.isConnected ? Colors.green : Colors.red,
              label: 'Status',
              value: token.isConnected ? 'Connected' : 'Disconnected',
              valueColor: token.isConnected ? Colors.green : Colors.red,
            ),
            const SizedBox(height: 12),
            _buildInfoRow(
              icon: Icons.tag,
              iconColor: Colors.blue,
              label: 'Serial Number',
              value: token.serialNumber,
            ),
            const SizedBox(height: 12),
            _buildInfoRow(
              icon: Icons.cable,
              iconColor: Colors.orange,
              label: 'Connection Type',
              value: token.connectionType.toUpperCase(),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _certificates != null && _certificates!.isNotEmpty
                  ? () => _showCertificatesBottomSheet()
                  : null,
              child: _buildInfoRow(
                icon: Icons.badge,
                iconColor: Colors.purple,
                label: 'Certificates',
                value: _isLoadingCertificates
                    ? 'Loading...'
                    : _certificates != null
                    ? '${_certificates!.length} found${_certificates!.isNotEmpty ? ' (tap)' : ''}'
                    : 'Not loaded',
                valueColor: _isLoadingCertificates
                    ? Colors.orange
                    : _certificates != null
                    ? (_certificates!.isEmpty ? Colors.red : Colors.purple)
                    : Colors.grey,
              ),
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final result = await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const TokenSelectionScreen(),
                        ),
                      );
                      if (result == true && mounted) {
                        setState(() {});
                        // Reload certificates when token changes
                        _loadCertificates();
                      }
                    },
                    icon: const Icon(Icons.swap_horiz, size: 18),
                    label: const Text('Change Token'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.purple,
                      side: BorderSide(color: Colors.purple.shade300),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isLoadingCertificates
                        ? null
                        : _loadCertificates,
                    icon: _isLoadingCertificates
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : const Icon(Icons.refresh, size: 18),
                    label: const Text('Refresh Certs'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Key Pair Handles Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: (_certificates != null && _certificates!.isNotEmpty)
                    ? _showKeyPairHandles
                    : null,
                icon: const Icon(Icons.vpn_key, size: 18),
                label: const Text('View Key Pair Handles'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade700,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  disabledBackgroundColor: Colors.grey.shade300,
                  disabledForegroundColor: Colors.grey.shade600,
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoadingStructure ? null : _loadTokenStructure,
                icon: _isLoadingStructure
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : const Icon(Icons.account_tree, size: 18),
                label: const Text('Explore Token Structure'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isVerifyingPin ? null : _verifyPinStandalone,
                icon: _isVerifyingPin
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : Icon(
                        _pinVerified == true
                            ? Icons.check_circle
                            : _pinVerified == false
                            ? Icons.error
                            : Icons.lock,
                        size: 18,
                      ),
                label: Text(
                  _pinVerified == true
                      ? 'PIN Verified ✓'
                      : _pinVerified == false
                      ? 'PIN Failed - Try Again'
                      : 'Verify PIN',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _pinVerified == true
                      ? Colors.green
                      : _pinVerified == false
                      ? Colors.red
                      : Colors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(width: 8),
        Text(
          '$label:',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade700,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: valueColor ?? Colors.black87,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  Future<void> _callGDM() async {
    LogService().info('🚀 Starting operation: $_selectedOperation');
    LogService().info('Algorithm: ${_algorithm.toUpperCase()}');
    LogService().info('Data method: $_dataInputMethod');

    List<int> dataBytes;

    if (_dataInputMethod == 'random') {
      // Generate 32 random bytes
      dataBytes = List.generate(
        32,
        (index) => DateTime.now().millisecondsSinceEpoch % 256,
      );
      LogService().debug('Generated 32 random bytes');
    } else {
      // Use custom data
      final data = _dataController.text;
      if (data.isEmpty) {
        LogService().warning('No data entered');
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Please enter some data')));
        return;
      }
      dataBytes = utf8.encode(data);
      LogService().debug('Using custom data: ${dataBytes.length} bytes');
    }

    // Show processing overlay for background mode
    if (!_requireConfirmation && mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text('Processing with GDM...'),
                  const SizedBox(height: 8),
                  Text(
                    'Algorithm: ${_algorithm.toUpperCase()}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  Text(
                    'Data: ${_dataInputMethod == "random" ? "32 random bytes" : "${dataBytes.length} bytes"}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // Auto-close after 10 seconds if no response
      Future.delayed(const Duration(seconds: 10), () {
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Timeout: No response from GDM. Check Console.app for errors.',
              ),
              duration: Duration(seconds: 5),
            ),
          );
        }
      });
    }

    setState(() {
      _isProcessing = true;
      _lastResult = null;
      _lastError = null;
      _originalDataBytes = dataBytes; // Store for display
    });

    LogService().info('📞 Calling GDM...');

    final success = await GDMService.openGDM(
      operation: _selectedOperation,
      dataBytes: dataBytes,
      requireConfirmation: _requireConfirmation,
    );

    if (!success && mounted) {
      LogService().error('❌ GDM app not installed or failed to open');
      setState(() {
        _isProcessing = false;
        _lastError = 'GDM app not installed';
      });
      Navigator.of(context).pop(); // Close loading dialog
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('GDM app not installed')));
    } else {
      LogService().success('✅ GDM opened successfully');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Frontend App'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.article_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const LogViewerScreen(),
                ),
              );
            },
            tooltip: 'View Logs',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'GDM Integration Demo',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const Text(
              'This app demonstrates calling GDM for crypto operations',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 20),
            Card(
              elevation: 4,
              child: TokenService().selectedToken != null
                  ? _buildTokenInfoCard()
                  : ListTile(
                      leading: const Icon(Icons.usb, color: Colors.grey),
                      title: const Text(
                        'No token selected',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Text('Tap to select a USB token'),
                      trailing: const Icon(Icons.arrow_forward_ios),
                      onTap: () async {
                        final result = await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => const TokenSelectionScreen(),
                          ),
                        );
                        if (result == true && mounted) {
                          setState(() {});
                        }
                      },
                    ),
            ),
            if (_certificates != null && _certificates!.isEmpty) ...[
              const SizedBox(height: 12),
              Card(
                color: Colors.orange.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.orange.shade700),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'No Certificates Found',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.orange.shade900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'The token may not have certificates installed, or they may be in a different location.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.orange.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (_certificates != null && _certificates!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                color: Colors.green.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: Colors.green.shade700,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${_certificates!.length} Certificate${_certificates!.length > 1 ? 's' : ''} Found',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...(_certificates!
                          .take(3)
                          .map(
                            (cert) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.badge,
                                    size: 16,
                                    color: Colors.green.shade600,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      cert['subject'] ?? 'Unknown',
                                      style: const TextStyle(fontSize: 12),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )),
                      if (_certificates!.length > 3)
                        Text(
                          '... and ${_certificates!.length - 3} more',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _showCertificatesBottomSheet(),
                          icon: const Icon(Icons.info_outline, size: 18),
                          label: const Text('View Certificates'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green.shade700,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _isProcessing ? null : _startPdfSigning,
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text('Sign PDF Document'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            if (_signedPdfPath != null) ...[
              const SizedBox(height: 20),
              Card(
                color: Colors.orange.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.check_circle,
                        size: 48,
                        color: Colors.orange,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        '🎉 PDF Signed Successfully!',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Signature added to all pages at bottom left',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _saveToLocation(_signedPdfPath!),
                          icon: const Icon(Icons.folder_open, size: 24),
                          label: const Text(
                            'SAVE TO LOCATION',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            elevation: 4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => _sharePdf(_signedPdfPath!),
                          icon: const Icon(Icons.ios_share, size: 20),
                          label: const Text(
                            'SHARE',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.orange,
                            side: const BorderSide(
                              color: Colors.orange,
                              width: 2,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: const Column(
                          children: [
                            Text(
                              '�  Two Ways to Save:',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              '📁 Save to Location: Pick a folder directly\n'
                              '📤 Share: Use iOS share sheet',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 30),
            const Divider(),
            const SizedBox(height: 10),
            const Text(
              'Or Test Raw Crypto Operations:',
              style: TextStyle(fontSize: 14, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            const Text(
              'Select Operation:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'sign', label: Text('Sign')),
                ButtonSegment(value: 'encrypt', label: Text('Encrypt')),
                ButtonSegment(value: 'decrypt', label: Text('Decrypt')),
              ],
              selected: {_selectedOperation},
              onSelectionChanged: (Set<String> newSelection) {
                setState(() {
                  _selectedOperation = newSelection.first;
                });
              },
            ),
            const SizedBox(height: 20),
            const Text(
              'Algorithm:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'rsa',
                  label: Text('RSA'),
                  icon: Icon(Icons.lock),
                ),
                ButtonSegment(
                  value: 'ecc',
                  label: Text('ECC'),
                  icon: Icon(Icons.key),
                ),
              ],
              selected: {_algorithm},
              onSelectionChanged: (Set<String> newSelection) {
                setState(() {
                  _algorithm = newSelection.first;
                });
              },
            ),
            const SizedBox(height: 20),
            const Text(
              'Data Input:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'random',
                  label: Text('Random (32 bytes)'),
                  icon: Icon(Icons.shuffle),
                ),
                ButtonSegment(
                  value: 'custom',
                  label: Text('Custom'),
                  icon: Icon(Icons.edit),
                ),
              ],
              selected: {_dataInputMethod},
              onSelectionChanged: (Set<String> newSelection) {
                setState(() {
                  _dataInputMethod = newSelection.first;
                });
              },
            ),
            const SizedBox(height: 20),
            SwitchListTile(
              title: const Text('Require User Confirmation'),
              subtitle: Text(
                _requireConfirmation
                    ? 'GDM will show confirmation UI'
                    : 'GDM will process in background',
                style: const TextStyle(fontSize: 12),
              ),
              value: _requireConfirmation,
              onChanged: (value) {
                setState(() {
                  _requireConfirmation = value;
                });
              },
            ),
            if (_dataInputMethod == 'custom') ...[
              const SizedBox(height: 20),
              const Text(
                'Enter Data:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _dataController,
                maxLines: 3,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Enter text to process...',
                  helperText: 'Will be padded/truncated to 32 bytes',
                ),
              ),
            ] else ...[
              const SizedBox(height: 20),
              const Card(
                color: Colors.green,
                child: Padding(
                  padding: EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.white),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Random 32-byte data will be generated automatically',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isProcessing ? null : _callGDM,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(
                _isProcessing ? 'Processing...' : 'Send to GDM',
                style: const TextStyle(fontSize: 18),
              ),
            ),
            const SizedBox(height: 20),
            if (_lastResult != null) ...[
              Card(
                color: Colors.green.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green),
                          SizedBox(width: 8),
                          Text(
                            'Result',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Original Data Section
                      if (_originalDataBytes != null) ...[
                        const Text(
                          '📝 Original Data (32 bytes):',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.blue.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Hex:',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue,
                                ),
                              ),
                              const SizedBox(height: 4),
                              SelectableText(
                                _originalDataBytes!
                                    .map(
                                      (b) =>
                                          b.toRadixString(16).padLeft(2, '0'),
                                    )
                                    .join(' '),
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 10,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Base64:',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue,
                                ),
                              ),
                              const SizedBox(height: 4),
                              SelectableText(
                                base64Encode(_originalDataBytes!),
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Signature Section
                      const Text(
                        '🔐 Signature (Base64 Encoded):',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green.shade200),
                        ),
                        child: SelectableText(
                          _lastResult!,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 10,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Length: ${_lastResult!.length} characters',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Decoded Signature Section
                      // const Text(
                      //   '🔓 Signature (Decoded to Hex):',
                      //   style: TextStyle(
                      //     fontSize: 14,
                      //     fontWeight: FontWeight.bold,
                      //     color: Colors.orange,
                      //   ),
                      // ),
                      // const SizedBox(height: 8),
                      // Builder(
                      //   builder: (context) {
                      //     try {
                      //       // Clean the base64 string - remove any whitespace and newlines
                      //       final cleanedBase64 = _lastResult!.replaceAll(RegExp(r'\s+'), '');

                      //       // Validate base64 characters
                      //       if (!RegExp(r'^[A-Za-z0-9+/]*={0,2}$').hasMatch(cleanedBase64)) {
                      //         throw FormatException('Invalid Base64 characters detected');
                      //       }

                      //       final decodedBytes = base64Decode(cleanedBase64);
                      //       final hexString = decodedBytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
                      //       return Column(
                      //         crossAxisAlignment: CrossAxisAlignment.start,
                      //         children: [
                      //           Container(
                      //             padding: const EdgeInsets.all(12),
                      //             decoration: BoxDecoration(
                      //               color: Colors.orange.shade50,
                      //               borderRadius: BorderRadius.circular(8),
                      //               border: Border.all(color: Colors.orange.shade200),
                      //             ),
                      //             child: SelectableText(
                      //               hexString,
                      //               style: const TextStyle(
                      //                 fontFamily: 'monospace',
                      //                 fontSize: 10,
                      //               ),
                      //             ),
                      //           ),
                      //           const SizedBox(height: 4),
                      //           Text(
                      //             'Size: ${decodedBytes.length} bytes',
                      //             style: const TextStyle(
                      //               fontSize: 11,
                      //               color: Colors.grey,
                      //             ),
                      //           ),
                      //         ],
                      //       );
                      //     } catch (e) {
                      //       // Show detailed error information
                      //       final errorStr = e.toString();
                      //       final preview = _lastResult!.substring(0, _lastResult!.length > 100 ? 100 : _lastResult!.length);

                      //       // Find invalid characters
                      //       final invalidChars = <String>[];
                      //       for (int i = 0; i < _lastResult!.length; i++) {
                      //         final char = _lastResult![i];
                      //         if (!RegExp(r'[A-Za-z0-9+/=]').hasMatch(char)) {
                      //           invalidChars.add('Pos $i: "$char" (${char.codeUnitAt(0)})');
                      //         }
                      //       }

                      //       return Container(
                      //         padding: const EdgeInsets.all(12),
                      //         decoration: BoxDecoration(
                      //           color: Colors.red.shade50,
                      //           borderRadius: BorderRadius.circular(8),
                      //           border: Border.all(color: Colors.red.shade200),
                      //         ),
                      //         child: SelectableText(
                      //           'Error decoding: $errorStr\n\n'
                      //           'Length: ${_lastResult!.length} chars\n\n'
                      //           '${invalidChars.isNotEmpty ? "Invalid chars found:\n${invalidChars.take(5).join("\n")}\n\n" : ""}'
                      //           'Preview (first 100 chars):\n$preview',
                      //           style: const TextStyle(
                      //             fontSize: 10,
                      //             color: Colors.red,
                      //             fontFamily: 'monospace',
                      //           ),
                      //         ),
                      //       );
                      //     }
                      //   },
                      // ),
                    ],
                  ),
                ),
              ),
            ],
            if (_lastError != null) ...[
              Card(
                color: Colors.red.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.error, color: Colors.red),
                          SizedBox(width: 8),
                          Text(
                            'Error',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(_lastError!, style: const TextStyle(fontSize: 14)),
                    ],
                  ),
                ),
              ),
            ],
            // const SizedBox(height: 20),
            // Card(
            //   color: _requireConfirmation ? Colors.orange : Colors.green,
            //   child: Padding(
            //     padding: const EdgeInsets.all(12.0),
            //     child: Column(
            //       children: [
            //         Icon(
            //           _requireConfirmation ? Icons.security : Icons.flash_on,
            //           color: Colors.white,
            //         ),
            //         const SizedBox(height: 8),
            //         // Text(
            //         //   _requireConfirmation
            //         //       ? 'GDM will open and ask for confirmation.\nYou will see the GDM app briefly.'
            //         //       : 'GDM will process in background.\nYou will stay in this app!',
            //         //   textAlign: TextAlign.center,
            //         //   style: const TextStyle(
            //         //     color: Colors.white,
            //         //     fontWeight: FontWeight.bold,
            //         //   ),
            //         // ),
            //       ],
            //     ),
            //   ),
            // ),
          ],
        ),
      ),
    );
  }
}
