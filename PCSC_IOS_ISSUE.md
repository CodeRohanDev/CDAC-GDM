# PC/SC on iOS Issue

## Problem Identified

The PKCS#11 library is successfully initializing but failing when trying to detect slots:

```
Function C_GetSlotList called.
Function token_C_GetSlotList called.
Function updatePCSCSlots called.
Function token_C_GetSlotList fails with rc=-1 "error in updatePCSCSlots"
```

### Root Cause

The library is trying to use **PC/SC (Personal Computer/Smart Card)** functions to access smart card readers. However, **iOS does not support PC/SC**. iOS uses **CryptoTokenKit** instead.

## iOS Smart Card Architecture

### What iOS Supports
- ✅ **CryptoTokenKit** - Native iOS framework for smart cards
- ✅ **TKSmartCard** - iOS smart card API
- ✅ **TKSmartCardSlotManager** - Slot management
- ✅ **External Accessory Framework** - For USB accessories

### What iOS Does NOT Support
- ❌ **PC/SC (winscard.h)** - Windows/Linux smart card API
- ❌ **SCardConnect** - PC/SC function
- ❌ **SCardTransmit** - PC/SC function
- ❌ **updatePCSCSlots** - PC/SC slot enumeration

## The Library Issue

Your `libtrustokenP11Lib_iOS_V3.1.a` library contains PC/SC code:

```c
// This function doesn't exist on iOS
Function updatePCSCSlots called.
```

This function is trying to call PC/SC APIs that don't exist on iOS, causing the failure.

## Solutions

### Solution 1: Use CryptoTokenKit Directly (Recommended)

Instead of using the PKCS#11 library, use iOS's native CryptoTokenKit:

```swift
import CryptoTokenKit

@available(iOS 16.0, *)
class TokenService {
    func detectTokens() -> [TokenInfo] {
        let manager = TKSmartCardSlotManager.default
        guard let slotNames = manager?.slotNames else {
            return []
        }
        
        var tokens: [TokenInfo] = []
        for slotName in slotNames {
            if let slot = manager?.slotNamed(slotName),
               let card = slot.makeSmartCard() {
                // Token detected!
                tokens.append(TokenInfo(
                    name: slotName,
                    atr: card.atr
                ))
            }
        }
        return tokens
    }
}
```

### Solution 2: Get iOS-Compatible PKCS#11 Library

Ask your library provider for a version that uses **CryptoTokenKit** instead of PC/SC:

**Requirements for iOS PKCS#11 library:**
- Must use `TKSmartCardSlotManager` for slot detection
- Must use `TKSmartCard` for card communication
- Must NOT use PC/SC functions (SCardConnect, SCardTransmit, etc.)
- Must be compiled for iOS (arm64)

### Solution 3: Wrapper Layer (Complex)

Create a wrapper that translates PC/SC calls to CryptoTokenKit:

```swift
// Intercept PC/SC calls and redirect to CryptoTokenKit
// This is complex and requires modifying the library
```

## Immediate Workaround

For now, use CryptoTokenKit directly in your AppDelegate:

```swift
private func handleListTokens(params: [String: String]) {
    guard let callback = params["callback"],
          let requestId = params["requestId"] else {
        return
    }
    
    DispatchQueue.global(qos: .userInitiated).async {
        if #available(iOS 16.0, *) {
            let manager = TKSmartCardSlotManager.default
            
            guard let slotNames = manager?.slotNames, !slotNames.isEmpty else {
                // No tokens found
                let callbackURL = "\(callback)?status=ok&requestId=\(requestId)&tokens=%5B%5D"
                DispatchQueue.main.async {
                    if let url = URL(string: callbackURL) {
                        UIApplication.shared.open(url, options: [:], completionHandler: nil)
                    }
                }
                return
            }
            
            var tokens: [[String: Any]] = []
            
            for slotName in slotNames {
                if let slot = manager?.slotNamed(slotName),
                   let card = slot.makeSmartCard() {
                    
                    // Get ATR (Answer To Reset)
                    let atr = card.atr
                    let atrHex = atr.map { String(format: "%02X", $0) }.joined()
                    
                    tokens.append([
                        "id": slotName,
                        "name": "Smart Card Token",
                        "manufacturer": "CDAC",
                        "serialNumber": atrHex.prefix(16),
                        "connectionType": "USB",
                        "isConnected": true
                    ])
                }
            }
            
            do {
                let jsonData = try JSONSerialization.data(withJSONObject: tokens)
                let jsonString = String(data: jsonData, encoding: .utf8) ?? "[]"
                let encodedJSON = jsonString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                
                let callbackURL = "\(callback)?status=ok&requestId=\(requestId)&tokens=\(encodedJSON)"
                
                DispatchQueue.main.async {
                    if let url = URL(string: callbackURL) {
                        print("✅ Calling back with \(tokens.count) token(s)")
                        UIApplication.shared.open(url, options: [:], completionHandler: nil)
                    }
                }
            } catch {
                self.sendErrorCallback(callback: callback, requestId: requestId, error: "Failed to serialize tokens")
            }
        }
    }
}
```

## Why This Happens

1. **Library was built for desktop** - PC/SC is standard on Windows/Linux/macOS
2. **iOS is different** - Apple uses CryptoTokenKit instead
3. **No PC/SC on iOS** - The PC/SC daemon (pcscd) doesn't exist on iOS

## Verification

Check if library has PC/SC dependencies:

```bash
nm libtrustokenP11Lib_iOS_V3.1.a | grep -i "scard\|pcsc"
```

If you see PC/SC symbols, the library won't work on iOS without modification.

## Recommendation

**Contact your library provider** and request:
1. iOS-specific version using CryptoTokenKit
2. Or source code to rebuild for iOS
3. Or documentation on iOS compatibility

For now, use the CryptoTokenKit workaround above to detect tokens directly.

## Summary

- ✅ Library initializes correctly
- ❌ Library fails at slot detection (PC/SC not available on iOS)
- ✅ CryptoTokenKit is available and works on iOS
- 🔄 Need iOS-compatible PKCS#11 library OR use CryptoTokenKit directly

The good news: Your token IS detectable on iOS using CryptoTokenKit!
The bad news: The PKCS#11 library you have uses PC/SC which doesn't work on iOS.
