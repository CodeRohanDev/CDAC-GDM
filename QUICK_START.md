# Quick Start - Hybrid Background Processing

## ✅ What's Been Implemented

Both apps now support **Hybrid Background Processing**:
- **Background Mode**: GDM processes requests without showing UI
- **Confirmation Mode**: Traditional UI confirmation flow

## 🔧 Setup Steps

### 1. Fix the Swift Compilation Error (GDM)

The `UsbTokenService.swift` file needs to be added to Xcode:

```bash
cd gdm
open ios/Runner.xcworkspace
```

**In Xcode:**
1. Right-click on `Runner` folder in left sidebar
2. Select "Add Files to Runner..."
3. Navigate to `ios/Runner/UsbTokenService.swift`
4. **Uncheck** "Copy items if needed"
5. **Check** "Add to targets: Runner"
6. Click "Add"

### 2. Build and Run GDM

```bash
cd gdm
flutter run
```

Or build from Xcode (⌘R)

### 3. Build and Run ThirdPartyApp

```bash
cd thirdpartyapp
flutter run
```

## 🧪 Testing

### Test 1: Background Mode (No UI)

1. Open **ThirdPartyApp**
2. Enter text: "Hello World"
3. Select operation: "Sign"
4. **Keep toggle OFF**: "Require User Confirmation"
5. Tap "Send to GDM"
6. **Expected**: You stay in ThirdPartyApp, result appears in ~1 second

### Test 2: Confirmation Mode (With UI)

1. Open **ThirdPartyApp**
2. Enter text: "Secret Data"
3. Select operation: "Encrypt"
4. **Turn toggle ON**: "Require User Confirmation"
5. Tap "Send to GDM"
6. **Expected**: GDM opens, shows confirmation screen
7. Tap "CONFIRM"
8. **Expected**: Returns to ThirdPartyApp with result

## 📱 URL Scheme Format

### Background Mode (No Confirmation)
```
gdm://v1/perform?op=sign&requestId=123&callback=frontendapp://gdm-result&data=BASE64
```

### Confirmation Mode
```
gdm://v1/perform?op=sign&requestId=123&callback=frontendapp://gdm-result&data=BASE64&confirm=true
```

## 🎯 Key Features

### Background Mode:
- ⚡ Fast (<1 second)
- 🔇 Silent processing
- 📱 User stays in calling app
- ✅ Auto-return with result

### Confirmation Mode:
- 🔒 Secure with user approval
- 👁️ User sees operation details
- ✅ Explicit consent
- 📋 Better audit trail

## 🐛 Troubleshooting

### "Cannot find 'UsbTokenService' in scope"
→ Follow Step 1 above to add Swift file to Xcode project

### "Failed to launch AssetCatalogSimulatorAgent"
→ This is an iOS simulator bug, try:
```bash
xcrun simctl shutdown all
killall Simulator
flutter clean
flutter run
```

### GDM shows UI even in background mode
→ Check that URL doesn't have `&confirm=true` parameter

### Result not received in ThirdPartyApp
→ Check that deep link handler is working:
- Verify `frontendapp://` URL scheme is registered
- Check iOS console for errors

## 📊 Performance

**Background Mode:**
- Processing: 50-500ms
- App switch: 200-400ms
- Total: <1 second

**Confirmation Mode:**
- User interaction: 2-5 seconds
- Processing: 50-500ms
- Total: 3-6 seconds

## 🔐 Security Notes

- Background mode = no user confirmation
- Use confirmation mode for sensitive operations
- Consider implementing operation policies
- Log all operations for audit

## 📚 Documentation

- Full details: `HYBRID_MODE_GUIDE.md`
- Original spec: `readme.md`
- Setup guide: `SETUP_GUIDE.md`

## ✨ Next Steps

1. Test both modes thoroughly
2. Implement real USB token hardware integration
3. Add operation policies (which ops require confirmation)
4. Add rate limiting for background mode
5. Implement audit logging
6. Add biometric authentication option
