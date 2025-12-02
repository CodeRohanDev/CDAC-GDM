# GDM Service - Integration Guide for Third-Party Developers

## Overview

GDM (Generic Device Manager) is a cryptographic service app that provides hardware-backed signing, encryption, and decryption operations for iOS apps.

## How It Works

GDM uses **iOS URL Schemes** for inter-app communication. When your app requests an operation:

1. Your app calls GDM via URL scheme (`gdm://`)
2. iOS switches to GDM app (brief, <1 second)
3. GDM processes the request using hardware token
4. GDM returns result via callback URL
5. iOS switches back to your app with the result

**Note:** The brief app switching is a standard iOS behavior for security. Similar services (PayPal, 1Password, etc.) work the same way.

## Integration Steps

### 1. Register Your Callback URL Scheme

In your app's `Info.plist`:

```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleTypeRole</key>
        <string>Editor</string>
        <key>CFBundleURLName</key>
        <string>com.yourcompany.yourapp</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>yourapp</string>
        </array>
    </dict>
</array>
```

### 2. Declare GDM in Query Schemes

Add to your `Info.plist`:

```xml
<key>LSApplicationQueriesSchemes</key>
<array>
    <string>gdm</string>
</array>
```

### 3. Add Dependencies

```yaml
dependencies:
  url_launcher: ^6.2.5
  uni_links: ^0.5.1
```

### 4. Implement GDM Service

```dart
import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';

class GDMService {
  static Future<bool> requestOperation({
    required String operation, // 'sign', 'encrypt', or 'decrypt'
    required List<int> dataBytes,
    bool requireConfirmation = false,
  }) async {
    final requestId = DateTime.now().millisecondsSinceEpoch.toString();
    final callback = Uri.encodeComponent('yourapp://gdm-result');
    final data = Uri.encodeComponent(base64Encode(dataBytes));

    var urlString = 'gdm://v1/perform'
        '?op=$operation'
        '&requestId=$requestId'
        '&callback=$callback'
        '&data=$data';

    if (requireConfirmation) {
      urlString += '&confirm=true';
    }

    final uri = Uri.parse(urlString);

    if (await canLaunchUrl(uri)) {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      throw Exception('GDM app not installed');
    }
  }
}
```

### 5. Handle Callbacks

```dart
import 'package:uni_links/uni_links.dart';

void initGDMCallbacks() {
  linkStream.listen((String? link) {
    if (link != null && link.contains('gdm-result')) {
      final uri = Uri.parse(link);
      final status = uri.queryParameters['status'];
      final requestId = uri.queryParameters['requestId'];
      final resultData = uri.queryParameters['resultData'];
      
      if (status == 'ok') {
        // Success - decode resultData
        final result = base64Decode(resultData!);
        // Handle result
      } else {
        // Error or cancelled
        final errorCode = uri.queryParameters['errorCode'];
        final errorMsg = uri.queryParameters['errorMsg'];
        // Handle error
      }
    }
  });
}
```

## API Reference

### Request Format

```
gdm://v1/perform?op={operation}&requestId={id}&callback={url}&data={base64}&confirm={bool}
```

**Parameters:**

| Parameter | Required | Description |
|-----------|----------|-------------|
| `op` | ✅ | Operation: `sign`, `encrypt`, or `decrypt` |
| `requestId` | ✅ | Unique identifier for tracking |
| `callback` | ✅ | URL-encoded callback URL |
| `data` | ✅ | Base64-encoded data to process |
| `confirm` | ❌ | `true` to show confirmation UI, omit for fast mode |

### Response Format

**Success:**
```
yourapp://gdm-result?status=ok&requestId={id}&resultData={base64}&gdmVersion=1.0.0
```

**Error:**
```
yourapp://gdm-result?status=error&requestId={id}&errorCode={code}&errorMsg={message}
```

**Cancelled:**
```
yourapp://gdm-result?status=cancelled&requestId={id}&errorMsg=User%20cancelled
```

### Error Codes

| Code | Meaning |
|------|---------|
| `TOKEN_NOT_CONNECTED` | USB token not detected |
| `TOKEN_TIMEOUT` | Token didn't respond in time |
| `INVALID_REQUEST` | Malformed request parameters |
| `UNSUPPORTED_OPERATION` | Operation not supported |
| `USER_CANCELLED` | User cancelled in confirmation UI |
| `INTERNAL_ERROR` | Unknown error occurred |

## Processing Modes

### Fast Mode (Default)
- No `confirm` parameter or `confirm=false`
- GDM processes immediately without UI
- User sees brief app switch (~0.5-1 second)
- Best for: frequent operations, automated workflows

### Confirmation Mode
- Add `confirm=true` parameter
- GDM shows confirmation UI to user
- User must explicitly approve
- Best for: sensitive operations, compliance requirements

## User Experience

### What Users Will See:

**Fast Mode:**
1. User taps action in your app
2. Screen briefly switches to GDM (~0.5s)
3. Automatically returns to your app with result
4. Total time: <1 second

**Confirmation Mode:**
1. User taps action in your app
2. GDM opens with confirmation screen
3. User reviews and approves
4. Returns to your app with result
5. Total time: 3-6 seconds

### Best Practices:

1. **Show Loading Indicator**
   - Display "Processing with GDM..." message
   - Prevents user confusion during app switch

2. **Handle Errors Gracefully**
   - Check if GDM is installed before calling
   - Show helpful error messages
   - Provide fallback options

3. **Choose Appropriate Mode**
   - Fast mode: routine operations
   - Confirmation mode: sensitive data

4. **Set User Expectations**
   - Inform users GDM will briefly appear
   - Explain it's for security
   - Show it's normal behavior

## Example Implementation

```dart
// Show loading
showDialog(
  context: context,
  barrierDismissible: false,
  builder: (context) => Center(
    child: Card(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Processing with GDM...'),
          ],
        ),
      ),
    ),
  ),
);

// Call GDM
try {
  await GDMService.requestOperation(
    operation: 'sign',
    dataBytes: utf8.encode('Hello World'),
    requireConfirmation: false,
  );
  // Result will arrive via callback
} catch (e) {
  Navigator.pop(context); // Close loading
  // Show error
}
```

## Testing

### Check if GDM is Installed

```dart
Future<bool> isGDMInstalled() async {
  final uri = Uri.parse('gdm://v1/perform');
  return await canLaunchUrl(uri);
}
```

### Test Integration

1. Install GDM from App Store (or TestFlight)
2. Install your app
3. Test both fast and confirmation modes
4. Verify error handling

## Limitations

### iOS Restrictions:
- ✅ URL schemes require brief app switching (iOS security)
- ✅ Cannot be completely invisible
- ✅ Background processing limited to ~30 seconds
- ✅ User must have GDM installed

### Not Limitations:
- ❌ This is NOT a bug
- ❌ Cannot be "fixed" - it's iOS design
- ❌ All similar services work this way

## Support

For issues or questions:
- Documentation: [your-docs-url]
- Support: [your-support-email]
- GitHub: [your-repo-url]

## License

[Your License]
