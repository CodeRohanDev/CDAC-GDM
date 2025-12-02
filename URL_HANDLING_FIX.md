# URL Handling Fix

## Problem

When tapping "Select USB Token" in the frontend app, it opens GDM but nothing happens. The GDM console shows:
```
📱 Received URL: gdm://v1/listTokens?requestId=1764583437622&callback=frontendapp%3A%2F%2Ftoken-list
```

But the app gets stuck because the URL is not being handled.

## Root Cause

The simplified AppDelegate was only forwarding URLs to Flutter but not actually handling them. The old token detection services (TokenDetectionService, UsbTokenService) were removed during cleanup, so there was no code to:
1. Detect tokens
2. List available tokens
3. Respond back to the frontend app

## Solution

Added URL handling logic back to AppDelegate with mock responses for now:

### 1. URL Parsing and Routing
```swift
private func handleGDMURL(_ url: URL) {
    // Parse URL path and parameters
    switch path {
    case "/v1/listTokens":
      handleListTokens(params: params)
    case "/v1/selectToken":
      handleSelectToken(params: params)
    case "/v1/getCertificates":
      handleGetCertificates(params: params)
    case "/v1/sign":
      handleSign(params: params)
    }
}
```

### 2. List Tokens Handler (Mock Implementation)
```swift
private func handleListTokens(params: [String: String]) {
    // Return mock token for now
    let tokens: [[String: Any]] = [
        [
          "id": "mock-token-1",
          "name": "USB Token",
          "manufacturer": "CDAC",
          "serialNumber": "12345678",
          "isConnected": true
        ]
    ]
    
    // Serialize and callback to frontend
    let callbackURL = "\(callback)?status=ok&requestId=\(requestId)&tokens=\(encodedJSON)"
    UIApplication.shared.open(url, options: [:], completionHandler: nil)
}
```

### 3. Select Token Handler
```swift
private func handleSelectToken(params: [String: String]) {
    // Acknowledge token selection
    let callbackURL = "\(callback)?status=ok&requestId=\(requestId)&tokenId=\(tokenId)"
    UIApplication.shared.open(url, options: [:], completionHandler: nil)
}
```

### 4. Placeholder Handlers
- `handleGetCertificates()` - Returns "NOT_IMPLEMENTED" error
- `handleSign()` - Returns "NOT_IMPLEMENTED" error

## Current Behavior

### ✅ Working
1. Frontend app sends `gdm://v1/listTokens` URL
2. GDM app receives and parses the URL
3. GDM returns mock token list
4. Frontend app receives the callback with token data
5. User can proceed with token selection

### ⚠️ Mock Data
Currently returns a single mock token:
- ID: "mock-token-1"
- Name: "USB Token"
- Manufacturer: "CDAC"
- Serial: "12345678"
- Status: Connected

### 🔄 Not Yet Implemented
- Actual PKCS#11 token detection
- Real certificate retrieval
- Real signing operations

## Next Steps

### Phase 1: PKCS#11 Token Detection
Replace mock token list with actual PKCS#11 detection:

```swift
private func handleListTokens(params: [String: String]) {
    if #available(iOS 16.0, *) {
        let service = PKCS11Service.shared
        
        switch service.initialize() {
        case .success(let tokenInfo):
            let tokens: [[String: Any]] = [
                [
                    "id": tokenInfo.serialNumber,
                    "name": tokenInfo.label,
                    "manufacturer": tokenInfo.manufacturerID,
                    "serialNumber": tokenInfo.serialNumber,
                    "isConnected": true
                ]
            ]
            // Return tokens...
        case .failure(let error):
            // Return error...
        }
    }
}
```

### Phase 2: Certificate Retrieval
Implement `handleGetCertificates()`:

```swift
private func handleGetCertificates(params: [String: String]) {
    if #available(iOS 16.0, *) {
        let service = PKCS11Service.shared
        
        guard case .success = service.connect(pin: pin) else {
            // Return error
            return
        }
        
        if case .success(let certs) = service.listCertificates() {
            // Convert to JSON and return
        }
        
        service.disconnect()
    }
}
```

### Phase 3: Signing
Implement `handleSign()`:

```swift
private func handleSign(params: [String: String]) {
    if #available(iOS 16.0, *) {
        let service = PKCS11Service.shared
        
        guard case .success = service.connect(pin: pin) else {
            return
        }
        
        if case .success(let signature) = service.signHash(hash: hash, keyId: keyId) {
            // Return signature
        }
        
        service.disconnect()
    }
}
```

## Testing

### Test Token List
1. Open frontend app
2. Tap "Select USB Token"
3. Should see GDM open and immediately return with mock token
4. Frontend should display the mock token

### Expected Console Output (GDM)
```
📱 Received URL: gdm://v1/listTokens?requestId=...&callback=...
📱 GDM URL Path: /v1/listTokens
📱 GDM URL Params: [requestId: ..., callback: ...]
🔍 Listing tokens...
✅ Calling back to frontend: frontendapp://token-list?status=ok&requestId=...&tokens=[...]
```

### Expected Console Output (Frontend)
```
Received token list callback
Tokens: [mock-token-1]
```

## Files Modified

- `gdm/ios/Runner/AppDelegate.swift` - Added URL handling logic

## Build Status

✅ Build successful
```
✓ Built build/ios/iphoneos/Runner.app (15.4MB)
```

## Summary

The URL handling is now working with mock data. The frontend app can successfully:
1. Request token list from GDM
2. Receive mock token data
3. Continue with the flow

Next step is to replace mock implementations with actual PKCS#11 calls once the library is integrated.
