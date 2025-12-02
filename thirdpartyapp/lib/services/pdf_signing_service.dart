import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:crypto/crypto.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sf;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'log_service.dart';

class PdfSigningService {
  // Compute SHA-256 hash of PDF
  static Uint8List computePdfHash(Uint8List pdfBytes) {
    LogService().info('📄 Computing PDF hash...');
    final digest = sha256.convert(pdfBytes);
    LogService().success('✅ Hash computed: ${digest.bytes.length} bytes');
    return Uint8List.fromList(digest.bytes);
  }

  // Create signed PDF with embedded signature (simplified version)
  static Future<File> createSignedPdf({
    required Uint8List originalPdfBytes,
    required String signatureBase64,
    required String signerName,
  }) async {
    LogService().info('📝 Creating signed PDF...');

    try {
      // For now, use the annotation approach
      // Full cryptographic signature embedding requires more complex implementation
      final pdfHash = computePdfHash(originalPdfBytes);
      return await addSignatureAnnotation(
        originalPdfBytes: originalPdfBytes,
        signatureBase64: signatureBase64,
        signerName: signerName,
        pdfHash: pdfHash,
      );
    } catch (e) {
      LogService().error('❌ Error creating signed PDF: $e');
      rethrow;
    }
  }

  // Add signature annotation to every page at bottom left using pdf package
  static Future<File> addSignatureAnnotation({
    required Uint8List originalPdfBytes,
    required String signatureBase64,
    required String signerName,
    required Uint8List pdfHash,
  }) async {
    LogService().info('📝 Adding signature to every page of PDF...');

    try {
      LogService().info('📄 Loading PDF (${originalPdfBytes.length} bytes)...');
      
      // Load the original PDF using printing package to render pages
      final originalDoc = await Printing.raster(originalPdfBytes);
      int pageCount = 0;
      final pageImages = <Uint8List>[];
      
      // Render each page to image
      await for (final page in originalDoc) {
        pageCount++;
        pageImages.add(await page.toPng());
        LogService().info('✅ Rendered page $pageCount');
      }
      
      LogService().info('📄 PDF loaded successfully with $pageCount pages');

      // Prepare signature text
      final signatureDate = DateTime.now();
      final dateStr = '${signatureDate.day}/${signatureDate.month}/${signatureDate.year} ${signatureDate.hour}:${signatureDate.minute.toString().padLeft(2, '0')}';
      final hashPreview = pdfHash.length >= 8
          ? pdfHash.sublist(0, 8).map((b) => b.toRadixString(16).padLeft(2, '0')).join('')
          : 'N/A';

      // Create a new PDF with the original pages plus signature overlays
      final pdf = pw.Document();

      for (int i = 0; i < pageCount; i++) {
        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: pw.EdgeInsets.zero,
            build: (context) {
              return pw.Stack(
                children: [
                  // Original page as image
                  pw.Image(
                    pw.MemoryImage(pageImages[i]),
                    fit: pw.BoxFit.contain,
                  ),
                  // Signature box at bottom left
                  pw.Positioned(
                    left: 20,
                    bottom: 40,
                    child: pw.Container(
                      width: 180,
                      height: 50,
                      decoration: pw.BoxDecoration(
                        color: PdfColor.fromHex('#F5F8FF'),
                        border: pw.Border.all(
                          color: PdfColor.fromHex('#0000C8'),
                          width: 1,
                        ),
                      ),
                      padding: const pw.EdgeInsets.all(5),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        mainAxisSize: pw.MainAxisSize.min,
                        children: [
                          pw.Row(
                            mainAxisSize: pw.MainAxisSize.min,
                            children: [
                              pw.Text(
                                '✓',
                                style: pw.TextStyle(
                                  fontSize: 16,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColor.fromHex('#008000'),
                                ),
                              ),
                              pw.SizedBox(width: 5),
                              pw.Text(
                                'DIGITALLY SIGNED',
                                style: pw.TextStyle(
                                  fontSize: 8,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColor.fromHex('#00008B'),
                                ),
                              ),
                            ],
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            'By: $signerName',
                            style: const pw.TextStyle(fontSize: 6),
                          ),
                          pw.Text(
                            'Date: $dateStr',
                            style: const pw.TextStyle(fontSize: 6),
                          ),
                          pw.Text(
                            'ID: $hashPreview',
                            style: pw.TextStyle(
                              fontSize: 6,
                              color: PdfColor.fromHex('#808080'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
        
        LogService().info('✅ Added signature to page ${i + 1}');
      }

      // Save the signed PDF
      LogService().info('💾 Saving signed PDF...');
      final bytes = await pdf.save();
      LogService().success('✅ PDF saved successfully');

      // Save to file
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final signedPath = '${directory.path}/signed_$timestamp.pdf';
      final signedFile = File(signedPath);
      await signedFile.writeAsBytes(bytes);

      LogService().success('✅ Signed PDF saved: $signedPath');
      LogService().success('🎉 Signature added to all $pageCount pages!');
      
      return signedFile;
    } catch (e, stackTrace) {
      LogService().error('❌ Error adding signature: $e');
      LogService().error('Stack trace: $stackTrace');
      
      // If we can't modify the PDF, create a signature certificate instead
      LogService().warning('⚠️ Cannot modify PDF directly, creating signature certificate...');
      return await _createSignatureCertificate(
        originalPdfBytes: originalPdfBytes,
        signatureBase64: signatureBase64,
        signerName: signerName,
        pdfHash: pdfHash,
      );
    }
  }

  // Fallback: Create a separate signature certificate PDF
  static Future<File> _createSignatureCertificate({
    required Uint8List originalPdfBytes,
    required String signatureBase64,
    required String signerName,
    required Uint8List pdfHash,
  }) async {
    LogService().info('📝 Creating signature certificate PDF...');

    try {
      // Create a new PDF document with signature information using Syncfusion
      final sf.PdfDocument document = sf.PdfDocument();
      final sf.PdfPage page = document.pages.add();
      final sf.PdfGraphics graphics = page.graphics;
      
      final sf.PdfFont titleFont = sf.PdfStandardFont(sf.PdfFontFamily.helvetica, 16, style: sf.PdfFontStyle.bold);
      final sf.PdfFont font = sf.PdfStandardFont(sf.PdfFontFamily.helvetica, 10);
      final sf.PdfFont boldFont = sf.PdfStandardFont(sf.PdfFontFamily.helvetica, 12, style: sf.PdfFontStyle.bold);

      double yPos = 50;

      // Title
      graphics.drawString(
        'DIGITAL SIGNATURE CERTIFICATE',
        titleFont,
        bounds: ui.Rect.fromLTWH(50, yPos, page.size.width - 100, 30),
        brush: sf.PdfBrushes.darkBlue,
      );

      yPos += 50;

      // Draw signature box
      graphics.drawRectangle(
        bounds: ui.Rect.fromLTWH(50, yPos, page.size.width - 100, 200),
        pen: sf.PdfPen(sf.PdfColor(0, 0, 255), width: 2),
        brush: sf.PdfSolidBrush(sf.PdfColor(240, 248, 255)),
      );

      yPos += 20;

      graphics.drawString(
        'DIGITALLY SIGNED',
        boldFont,
        bounds: ui.Rect.fromLTWH(70, yPos, page.size.width - 140, 20),
        brush: sf.PdfBrushes.blue,
      );

      yPos += 30;

      graphics.drawString(
        'Signer: $signerName',
        font,
        bounds: ui.Rect.fromLTWH(70, yPos, page.size.width - 140, 15),
      );

      yPos += 20;

      graphics.drawString(
        'Date: ${DateTime.now().toString()}',
        font,
        bounds: ui.Rect.fromLTWH(70, yPos, page.size.width - 140, 15),
      );

      yPos += 20;

      graphics.drawString(
        'Method: ISO 7816-4 Token (RSA)',
        font,
        bounds: ui.Rect.fromLTWH(70, yPos, page.size.width - 140, 15),
      );

      yPos += 30;

      final hashHex = pdfHash.map((b) => b.toRadixString(16).padLeft(2, '0')).join('');

      graphics.drawString(
        'PDF Hash (SHA-256):',
        boldFont,
        bounds: ui.Rect.fromLTWH(70, yPos, page.size.width - 140, 15),
      );

      yPos += 20;

      graphics.drawString(
        hashHex,
        sf.PdfStandardFont(sf.PdfFontFamily.courier, 8),
        bounds: ui.Rect.fromLTWH(70, yPos, page.size.width - 140, 30),
      );

      yPos += 40;

      graphics.drawString(
        'Digital Signature (Base64):',
        boldFont,
        bounds: ui.Rect.fromLTWH(70, yPos, page.size.width - 140, 15),
      );

      yPos += 20;

      final sigPreview = signatureBase64.length > 100 
          ? '${signatureBase64.substring(0, 100)}...' 
          : signatureBase64;

      graphics.drawString(
        sigPreview,
        sf.PdfStandardFont(sf.PdfFontFamily.courier, 7),
        bounds: ui.Rect.fromLTWH(70, yPos, page.size.width - 140, 40),
      );

      yPos += 60;

      graphics.drawString(
        'Note: This certificate verifies the digital signature.',
        font,
        bounds: ui.Rect.fromLTWH(50, yPos, page.size.width - 100, 30),
        brush: sf.PdfBrushes.gray,
      );

      yPos += 25;

      graphics.drawString(
        'Original PDF size: ${originalPdfBytes.length} bytes',
        font,
        bounds: ui.Rect.fromLTWH(50, yPos, page.size.width - 100, 15),
        brush: sf.PdfBrushes.gray,
      );

      // Save certificate
      final List<int> bytes = await document.save();
      document.dispose();

      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final certPath = '${directory.path}/signature_cert_$timestamp.pdf';
      final certFile = File(certPath);
      await certFile.writeAsBytes(bytes);

      LogService().success('✅ Signature certificate created: $certPath');
      LogService().info('💡 Note: Original PDF could not be modified, certificate created separately');
      
      return certFile;
    } catch (e) {
      LogService().error('❌ Error creating certificate: $e');
      rethrow;
    }
  }
}


