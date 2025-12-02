# Next Steps: Real Token Detection

## Current Status

✅ **Working with Mock Data**
- Frontend app can request token list
- GDM responds with mock token
- Token selection works
- URL handling is functional

⚠️ **Mock Token Always Shows**
The current implementation returns a hardcoded mock token:
```swift
let tokens: [[String: Any]] = [
    [
        "id": "mock-token-1",
        "name": "USB Token",
        "manufacturer": "CDAC",
        "serialNumber": "12345678",
        "connectionType": "USB",
        "isConnected": true
    ]
]
```

This mock token appears **regardless of whether a real USB token is connected**.

## What You Need to Do

### Step 1: Add PKCS#11 Library to Xcode

1. **Copy the library file**
   ```bash
   cp libtrustokenP11Lib_iOS_V3.1.a gdm/ios/Runner/
   ```

2. **Open Xcode**
   ```bash
   open gdm/ios/Runner.xcworkspace
   ```

3. **Add library to project**
   - Right-click on "Runner" folder in Xcode
   - Select "Add Files to Runner"
   - Select `libtrustokenP11Lib_iOS_V3.1.a`
   - Check "Copy items if needed"
   - Click "Add"

4. **Configure Build Settings**
   - Select "Runner" target
   - Go to "Build Settings" tab
   - Search for "Library Search Paths"
   - Add: `$(PROJECT_DIR)/Runner`
   - Search for "Other Linker Flags"
   - Add: `-ltrustokenP11Lib_iOS_V3.1`

5. **Build to verify**
   ```bash
   cd gdm
   flutter build ios --debug
   ```

### Step 2: Replace Mock Implementation with PKCS#11

Update `handleListTokens` in `AppDelegate.swift`:

```swift
private func handleListTokens(params: [String: String]) {
    guard let callback = params["callback"],
          let requestId = params["requestId"] else {
        print("❌ Missing callback or requestId")
        return
    }
    
    print("🔍 Listing tokens...")
    
    DispatchQueue.global(qos: .userInitiated).async {
        if #available(iOS 16.0, *) {
            let service = PKCS11Service.shared
            
            // Initialize PKCS#11 and detect tokens
            switch service.initialize() {
            case .success(let tokenInfo):
                // Token detected!
                let tokens: [[String: Any]] = [
                    [
                        "id": tokenInfo.serialNumber,
                        "name": tokenInfo.label,
                        "manufacturer": tokenInfo.manufacturerID,
                        "serialNumber": tokenInfo.serialNumber,
                        "connectionType": "USB",
                        "isConnected": true
                    ]
                ]
                
                do {
                    let jsonData = try JSONSerialization.data(withJSONObject: tokens)
                    let jsonString = String(data: jsonData, encoding: .utf8) ?? "[]"
                    let encodedJSON = jsonString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                    
                    let callbackURL = "\(callback)?status=ok&requestId=\(requestId)&tokens=\(encodedJSON)"
                    
                    DispatchQueue.main.async {
                        if let url = URL(string: callbackURL) {
                            print("✅ Calling back with real token: \(callbackURL)")
                            UIApplication.shared.open(url, options: [:], completionHandler: nil)
                        }
                    }
                } catch {
                    print("❌ Failed to serialize tokens: \(error)")
                    self.sendErrorCallback(callback: callback, requestId: requestId, error: "SERIALIZATION_ERROR")
                }
                
            case .failure(let error):
                // No token detected or error
                print("⚠️ No token detected: \(error)")
                
                // Return empty token list
                let callbackURL = "\(callback)?status=ok&requestId=\(requestId)&tokens=%5B%5D"
                
                DispatchQueue.main.async {
                    if let url = URL(string: callbackURL) {
                        print("✅ Calling back with empty token list")
                        UIApplication.shared.open(url, options: [:], completionHandler: nil)
                    }
                }
            }
        } else {
            // iOS version too old
            self.sendErrorCallback(callback: callback, requestId: requestId, error: "iOS 16.0+ required")
        }
    }
}

// Helper method for error callbacks
private func sendErrorCallback(callback: String, requestId: String, error: String) {
    let encodedError = error.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "Unknown%20error"
    let callbackURL = "\(callback)?status=error&requestId=\(requestId)&errorCode=TOKEN_ERROR&errorMsg=\(encodedError)"
    
    DispatchQueue.main.async {
        if let url = URL(string: callbackURL) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
    }
}
```

### Step 3: Test with Real Token

1. **Connect USB token** to your device
2. **Run the GDM app**
3. **Run the frontend app**
4. **Tap "Select USB Token"**
5. **Expected behavior:**
   - If token is connected: Shows real token info
   - If token is disconnected: Shows empty list or "No tokens found"

### Step 4: Implement Certificate Retrieval

Once token detection works, implement `handleGetCertificates`:

```swift
private func handleGetCertificates(params: [String: String]) {
    guard let callback = params["callback"],
          let requestId = params["requestId"],
          let pin = params["pin"] else {
        print("❌ Missing required parameters")
        return
    }
    
    print("📜 Getting certificates...")
    
    DispatchQueue.global(qos: .userInitiated).async {
        if #available(iOS 16.0, *) {
            let service = PKCS11Service.shared
            
            // Connect with PIN
            guard case .success = service.connect(pin: pin) else {
                self.sendErrorCallback(callback: callback, requestId: requestId, error: "Failed to connect with PIN")
                return
            }
            
            // Get certificates
            switch service.listCertificates() {
            case .success(let certificates):
                let certsData = certificates.map { cert -> [String: Any] in
                    return [
                        "id": cert.id.base64EncodedString(),
                        "label": cert.label,
                        "subject": cert.subjectString,
                        "issuer": cert.issuerString,
                        "serialNumber": cert.serialNumberString,
                        "certValue": cert.derData.base64EncodedString()
                    ]
                }
                
                do {
                    let jsonData = try JSONSerialization.data(withJSONObject: certsData)
                    let jsonString = String(data: jsonData, encoding: .utf8) ?? "[]"
                    let encodedJSON = jsonString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                    
                    let callbackURL = "\(callback)?status=ok&requestId=\(requestId)&certificates=\(encodedJSON)"
                    
                    DispatchQueue.main.async {
                        if let url = URL(string: callbackURL) {
                            UIApplication.shared.open(url, options: [:], completionHandler: nil)
                        }
                    }
                } catch {
                    self.sendErrorCallback(callback: callback, requestId: requestId, error: "Failed to serialize certificates")
                }
                
            case .failure(let error):
                self.sendErrorCallback(callback: callback, requestId: requestId, error: error.localizedDescription)
            }
            
            service.disconnect()
        }
    }
}
```

## Testing Checklist

### With Mock Data (Current)
- [x] Frontend can request token list
- [x] GDM responds with mock token
- [x] Token appears in frontend
- [x] Mock token always shows (expected)

### With Real PKCS#11 (After Step 2)
- [ ] Library added to Xcode
- [ ] Build succeeds with library
- [ ] Token detected when connected
- [ ] Empty list when disconnected
- [ ] Real token info displayed
- [ ] Certificate retrieval works
- [ ] Signing works

## Why Mock Data is Useful

The mock implementation is actually very helpful because it allows you to:
1. ✅ Test the URL handling flow
2. ✅ Test the frontend UI
3. ✅ Verify callback mechanisms
4. ✅ Debug without needing a physical token
5. ✅ Develop and test offline

Once you add the PKCS#11 library and implement real detection, the mock data will be replaced with actual token information.

## Summary

**Current State:** Mock token always shows (by design)
**Next Step:** Add PKCS#11 library to Xcode
**Final Goal:** Real token detection that responds to USB connect/disconnect events

The foundation is solid - URL handling works perfectly. Now you just need to connect it to the real PKCS#11 library!
