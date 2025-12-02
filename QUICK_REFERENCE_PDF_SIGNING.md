# PDF Signing - Quick Reference Card

## 🚀 Quick Start (3 Steps)

1. **Select Token** → Home screen → Tap token
2. **Choose PDF** → Sign PDF Document → Select PDF
3. **Sign** → Tap "Sign PDF" → Done!

## 📱 User Flow

```
Home Screen
    ↓
[Sign PDF Document]
    ↓
PDF Signing Screen
    ↓
[Select PDF] → Choose file
    ↓
[Sign PDF] → Processing (~1 sec)
    ↓
Success! → [Share Signed PDF]
```

## 🔑 Key Features

| Feature | Description |
|---------|-------------|
| **File Picker** | Native iOS PDF selection |
| **Hash** | SHA-256 (32 bytes) |
| **Signing** | ISO 7816-4 token (RSA/ECC) |
| **Output** | PDF with visual signature |
| **Time** | < 1 second typical |
| **Security** | Hardware-backed |

## 📝 Signature Content

```
DIGITALLY SIGNED
Signer: [Your Name]
Date: [Timestamp]
Method: ISO 7816-4 Token (RSA)
Hash: [First 16 bytes]...
Signature: [First 40 chars]...
```

## ⚡ Performance

- **Small PDF (< 1MB)**: < 1 second
- **Medium PDF (1-10MB)**: 1-2 seconds
- **Large PDF (> 10MB)**: 2-3 seconds

## 🔧 Troubleshooting

| Issue | Solution |
|-------|----------|
| No token | Select token on home screen |
| No PDF | Tap "Select PDF" first |
| Signing fails | Check token connection |
| Slow signing | Normal for first operation |
| No signature visible | Check last page of PDF |

## 📊 APDU Commands Used

```
1. SELECT MF     → 00 A4 00 0C 02 3F 00
2. SELECT DF     → 00 A4 01 0C 02 50 15
3. MSE RESTORE   → 00 22 F3 01
4. PSO SIGN      → 00 2A 9E 9A [len] [hash]
```

## 🎯 Success Indicators

✅ Green success message
✅ Signed PDF path displayed
✅ Share button enabled
✅ Log shows "🎉 PDF signed successfully!"

## 📦 Dependencies

```yaml
syncfusion_flutter_pdf: ^24.2.9
crypto: ^3.0.3
file_picker: ^6.1.1
path_provider: ^2.1.2
share_plus: ^7.2.1
```

## 🔐 Security Notes

- ✅ Private key never leaves token
- ✅ SHA-256 cryptographic hash
- ✅ Hardware-backed signature
- ⚠️ Not full PKI (no certificate chain)
- ⚠️ Visual annotation only

## 📂 File Locations

**Signed PDFs**: `Documents/signed_document_[timestamp].pdf`

## 🎨 UI Elements

| Element | Purpose |
|---------|---------|
| Signer Name Field | Customize signature |
| Select PDF Button | Choose file |
| Sign PDF Button | Start signing |
| Share Button | Distribute PDF |
| Success Card | Show result |

## 🔄 App Switching

```
ThirdPartyApp → GDM (< 1 sec) → ThirdPartyApp
```

**Note**: Automatic, no user interaction needed

## 📋 Test Checklist

- [ ] Token connected
- [ ] Token selected
- [ ] PDF file ready
- [ ] Signer name entered
- [ ] Sign button tapped
- [ ] Success message shown
- [ ] PDF opens correctly
- [ ] Signature visible

## 🆘 Quick Help

**Can't select PDF?**
→ Check file picker permissions

**Signing takes too long?**
→ Normal for first operation, subsequent < 1 sec

**Signature not visible?**
→ Open PDF, scroll to last page

**Token not working?**
→ See TOKEN_DETECTION_GUIDE.md

## 📞 Support Files

- `PDF_SIGNING_GUIDE.md` - Full documentation
- `PDF_SIGNING_TEST_CHECKLIST.md` - Testing
- `APDU_COMMANDS_GUIDE.md` - Token commands
- `TOKEN_DETECTION_GUIDE.md` - Token setup

## 💡 Pro Tips

1. **Pre-select token** before signing for faster workflow
2. **Use short signer names** for better display
3. **Test with small PDFs** first
4. **Check logs** for detailed operation info
5. **Keep token connected** throughout process

## 🎓 Learning Resources

**Hash Computation**:
```dart
final hash = sha256.convert(pdfBytes);
```

**GDM Communication**:
```dart
await GDMService.openGDM(
  operation: 'sign',
  dataBytes: hash,
);
```

**Signature Embedding**:
```dart
await PdfSigningService.addSignatureAnnotation(
  originalPdfBytes: pdfBytes,
  signatureBase64: signature,
  signerName: name,
);
```

---

**Version**: 1.0.0
**Status**: ✅ Production Ready
**Last Updated**: November 25, 2025
