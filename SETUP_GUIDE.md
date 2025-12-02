# GDM & FrontendApp - Setup Guide

## ✅ Implementation Complete

Both apps have been successfully created with all required functionality:

### App 1: GDM (Token Service)
- ✅ Flutter UI with URL scheme handling
- ✅ Native Swift USB token service (simulated)
- ✅ Method channel for Flutter-Swift communication
- ✅ URL scheme registration: `gdm://`
- ✅ Operation confirmation UI
- ✅ Callback URL system
- ✅ Support for sign, encrypt, decrypt operations

### App 2: FrontendApp (Third-party Demo)
- ✅ Flutter UI for testing GDM integration
- ✅ URL scheme registration: `frontendapp://`
- ✅ Deep link callback handler
- ✅ Result display screen
- ✅ GDM service integration

## 🚀 Running the Apps

### Run GDM App
```bash
cd gdm
flutter run
```

### Run FrontendApp
```bash
cd thirdpartyapp
flutter run
```

## 📱 Testing the Integration

1. Start both apps on iOS simulator or device
2. In FrontendApp:
   - Enter some text data
   - Select an operation (sign/encrypt/decrypt)
   - Tap "Send to GDM"
3. GDM will open automatically showing:
   - Operation type
   - Request details
   - Confirmation buttons
4. Confirm or cancel the operation
5. FrontendApp will receive the result and display it

## 🔧 Key Files Created

### GDM App
- `lib/main.dart` - App entry point with deep link handling
- `lib/models/operation_request.dart` - Request data model
- `lib/services/url_handler_service.dart` - URL parsing and callback building
- `lib/services/token_service.dart` - Flutter-Swift bridge
- `lib/screens/home_screen.dart` - Main screen
- `lib/screens/operation_confirm_screen.dart` - Operation confirmation UI
- `ios/Runner/UsbTokenService.swift` - Native token operations (simulated)
- `ios/Runner/AppDelegate.swift` - Method channel handler
- `ios/Runner/Info.plist` - URL scheme configuration

### FrontendApp
- `lib/main.dart` - App entry point with deep link handling
- `lib/services/gdm_service.dart` - GDM integration service
- `lib/screens/home_screen.dart` - Main screen with operation UI
- `lib/screens/result_screen.dart` - Result display
- `ios/Runner/Info.plist` - URL scheme configuration

## 🔐 URL Scheme Communication

### Request Format (FrontendApp → GDM)
```
gdm://v1/perform?op=sign&requestId=123&callback=frontendapp%3A%2F%2Fgdm-result&data=BASE64DATA
```

### Response Format (GDM → FrontendApp)
Success:
```
frontendapp://gdm-result?status=ok&requestId=123&resultData=BASE64&gdmVersion=1.0.0
```

Error:
```
frontendapp://gdm-result?status=error&requestId=123&errorCode=TOKEN_NOT_CONNECTED&errorMsg=...
```

## 📝 Notes

- The USB token service is currently simulated in Swift
- For production, replace `UsbTokenService.swift` with actual hardware integration
- Both apps use `uni_links` for deep link handling
- URL schemes are registered in iOS Info.plist files
- No App Groups or shared containers - pure URL-based communication

## 🎯 Next Steps

To integrate real USB token hardware:
1. Update `ios/Runner/UsbTokenService.swift` with actual USB/Lightning APIs
2. Add necessary iOS entitlements for hardware access
3. Implement proper cryptographic operations
4. Add authentication/authorization between apps (v2 features)
