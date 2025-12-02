# Project Structure - Clean PKCS#11 Implementation

## Current Active Files

### PKCS#11 Native Implementation (iOS)

#### Core Implementation
```
gdm/ios/Runner/
├── PKCS11Native.h                 # C header with PKCS#11 definitions
├── PKCS11Wrapper.swift            # Low-level Swift wrapper
├── PKCS11ObjectManager.swift      # Certificate/key discovery
├── PKCS11CryptoManager.swift      # Signing/decryption operations
├── PKCS11Service.swift            # High-level service API
└── PKCS11NativeTest.swift         # Comprehensive test suite
```

#### Supporting Files (Keep)
```
gdm/ios/Runner/
├── AppDelegate.swift              # App entry point
├── ASN1CertificateDecoder.swift   # Certificate parsing utilities
├── GDMErrors.swift                # Error definitions
├── WebSocketServer.swift          # WebSocket server
├── WebSocketHandler.swift         # WebSocket message handler
├── WebSocketConnection.swift      # WebSocket connection manager
├── Runner-Bridging-Header.h       # Objective-C bridge
└── Info.plist                     # App configuration
```

### Documentation (Active)

#### PKCS#11 Documentation
```
├── PKCS11_README.md                        # Main README
├── PKCS11_NATIVE_IMPLEMENTATION_GUIDE.md   # Complete implementation guide
├── PKCS11_QUICK_START.md                   # Quick reference
├── PKCS11_WEBSOCKET_INTEGRATION.md         # WebSocket integration
├── PKCS11_IMPLEMENTATION_CHECKLIST.md      # Implementation checklist
└── PKCS11_NATIVE_PIVOT_SUMMARY.md          # Project summary
```

#### General Documentation (Keep)
```
├── README.md                      # Project README
├── QUICK_START.md                 # General quick start
├── ARCHITECTURE_FLOW.md           # Architecture overview
├── GDM_INTEGRATION_GUIDE.md       # GDM integration
├── HYBRID_MODE_GUIDE.md           # Hybrid mode guide
├── IMPLEMENTATION_ROADMAP.md      # Implementation roadmap
├── REAL_DEVICE_TESTING_GUIDE.md   # Testing guide
├── ERROR_CODES_REFERENCE.md       # Error codes
├── FRONTEND_ERROR_HANDLING.md     # Frontend error handling
├── FRONTEND_WEBSOCKET_GUIDE.md    # Frontend WebSocket guide
├── WEBSOCKET_IMPLEMENTATION_GUIDE.md # WebSocket implementation
├── iOS_BACKGROUND_LIMITATIONS.md  # iOS limitations
├── TECHNICAL_LIMITATION.md        # Technical limitations
├── TESTING_GUIDE.md               # Testing guide
├── SETUP_GUIDE.md                 # Setup guide
└── GDM_API_Version_1.5.md         # GDM API reference
```

#### PDF Signing Documentation (Keep)
```
├── PDF_SIGNING_GUIDE.md           # PDF signing guide
├── PDF_SIGNING_COMPLETE.md        # PDF signing completion
├── PDF_SIGNING_TEST_CHECKLIST.md  # PDF signing tests
├── PDF_SIGNING_WITH_TOKEN_GUIDE.md # PDF signing with token
├── QUICK_REFERENCE_PDF_SIGNING.md # PDF signing quick ref
└── X509_CERTIFICATE_SIGNING_GUIDE.md # X.509 signing guide
```

### Flutter Application (thirdpartyapp)

#### Screens
```
thirdpartyapp/lib/screens/
├── home_screen.dart                    # Home screen
├── certificate_selection_screen.dart   # Certificate selection
├── certificate_details_screen.dart     # Certificate details
├── websocket_connection_screen.dart    # WebSocket connection
├── pdf_signing_screen.dart             # PDF signing
└── log_viewer_screen.dart              # Log viewer
```

#### Services
```
thirdpartyapp/lib/services/
├── token_service.dart              # Token service interface
├── websocket_token_service.dart    # WebSocket token service
└── pdf_signing_service.dart        # PDF signing service
```

#### Models
```
thirdpartyapp/lib/models/
├── certificate_info.dart           # Certificate model
└── gdm_error.dart                  # Error model
```

#### Utilities
```
thirdpartyapp/lib/utils/
├── asn1_certificate_decoder.dart   # ASN.1 decoder
├── base64_sanitizer.dart           # Base64 sanitizer
└── certificate_parser.dart         # Certificate parser
```

#### Widgets
```
thirdpartyapp/lib/widgets/
├── pin_entry_dialog.dart           # PIN entry dialog
└── error_dialog.dart               # Error dialog
```

#### Theme
```
thirdpartyapp/lib/theme/
└── app_theme.dart                  # App theme
```

### GDM Application

```
gdm/lib/
└── main.dart                       # GDM app entry point
```

## Files Deleted (52 total)

### Old APDU Implementation
- ❌ APDU_COMMANDS_GUIDE.md
- ❌ APDU_IMPLEMENTATION_GUIDE.md
- ❌ apdu.md
- ❌ CCIDTokenService.swift
- ❌ UsbTokenService.swift
- ❌ TokenDetectionService.swift
- ❌ CCID_SETUP_GUIDE.md
- ❌ TOKEN_DETECTION_GUIDE.md
- ❌ FRESH_START_TOKEN_DETECTION.md

### Old PKCS#11 Implementation
- ❌ PKCS11TokenInterface.swift
- ❌ PKCS11Test.swift
- ❌ PKCS11Example.swift
- ❌ PKCS11_ABSTRACTION_GUIDE.md
- ❌ PKCS11_COMPLETE_WORKFLOW.md
- ❌ PKCS11_COMPLETION_REPORT.md
- ❌ PKCS11_IMPLEMENTATION_SUMMARY.md
- ❌ PKCS11_INTEGRATION_CHECKLIST.md
- ❌ PKCS11_QUICK_REFERENCE.md

### TLV Protocol (No longer needed)
- ❌ TLVProtocol.swift
- ❌ TLVEncoder.swift
- ❌ TLVParser.swift
- ❌ TLV_PROTOCOL_GUIDE.md
- ❌ TLVProtocolTests.swift

### Old Certificate Parsing
- ❌ CertificateParser.swift
- ❌ CertificateParserExample.swift
- ❌ CertificateParserTests.swift
- ❌ CERTIFICATE_PARSER_SWIFT_GUIDE.md
- ❌ CERTIFICATE_PARSER_INTEGRATION_COMPLETE.md
- ❌ CERTIFICATE_PARSING_FIX.md
- ❌ CERTIFICATE_READING_FIX.md
- ❌ CERTIFICATE_DISCOVERY_UPDATE.md
- ❌ CERTIFICATE_DECODER_GUIDE.md
- ❌ CERTIFICATE_CHAIN_PARSER.md
- ❌ CERTIFICATE_CHAIN_SPLITTING_COMPLETE.md
- ❌ RAW_CERTIFICATE_DISPLAY_GUIDE.md

### Phase Documentation (Superseded)
- ❌ PHASE_1_COMPLETE.md
- ❌ PHASE_2_COMPLETE.md
- ❌ PHASE_2_COMPLETE_SUMMARY.md
- ❌ PHASE_2_PROGRESS.md
- ❌ STEP_2_3_INTEGRATION_GUIDE.md
- ❌ TODAY_PROGRESS_2025-11-27.md
- ❌ TODAY_SUMMARY_PHASE_2.md
- ❌ QUICK_REFERENCE_PHASE_2.md

### Miscellaneous (No longer relevant)
- ❌ BASE64_SANITIZATION_UPDATE.md
- ❌ FRONTEND_BASE64_SANITIZATION.md
- ❌ FRONTEND_UPDATE_COMPLETE.md
- ❌ BUTTON_NAVIGATION_UPDATE.md
- ❌ TAB_VISIBILITY_FIX.md
- ❌ PIN_VERIFICATION_DEBUG_GUIDE.md
- ❌ BACKGROUND_IMPLEMENTATION.md
- ❌ UI_IMPLEMENTATION_GUIDE.md
- ❌ IMPLEMENTATION_PROGRESS.md

## Next Steps

### 1. Add PKCS#11 Library
```bash
# Copy library to project
cp libtrustokenP11Lib_iOS_V3.1.a gdm/ios/Runner/

# Open Xcode
open gdm/ios/Runner.xcworkspace
```

### 2. Configure Xcode
- Add library to project
- Set Library Search Paths: `$(PROJECT_DIR)/Runner`
- Set Other Linker Flags: `-ltrustokenP11Lib_iOS_V3.1`

### 3. Build and Test
```bash
cd gdm
flutter clean
flutter build ios --debug
```

### 4. Run Tests
```swift
// In AppDelegate.swift
if #available(iOS 16.0, *) {
    PKCS11NativeTest.runAllTests(pin: "123456")
}
```

### 5. Integrate with WebSocket
- Create PKCS11WebSocketHandler.swift
- Update WebSocketHandler.swift
- Test message flow

### 6. Update Flutter App
- Create PKCS11TokenService.dart
- Update UI components
- Test end-to-end

## Summary

**Cleaned up:** 52 obsolete files removed
**Active PKCS#11 files:** 6 core implementation + 6 documentation
**Supporting files:** Preserved WebSocket, error handling, and utilities
**Flutter app:** All files preserved and ready for integration

The project is now clean and focused on the new PKCS#11 native implementation. All old APDU-based code and redundant documentation has been removed.
