# Architecture Flow - Hybrid Background Processing

## System Architecture

```
┌─────────────────────┐                    ┌─────────────────────┐
│   ThirdPartyApp     │                    │        GDM          │
│  (Frontend App)     │                    │   (Token Service)   │
└─────────────────────┘                    └─────────────────────┘
```

## Flow 1: Background Mode (Fast & Silent)

```
┌─────────────────────────────────────────────────────────────────────┐
│ USER STAYS IN THIRDPARTYAPP - NO UI INTERRUPTION                    │
└─────────────────────────────────────────────────────────────────────┘

ThirdPartyApp                    iOS                         GDM
─────────────                    ───                         ───
     │                            │                           │
     │ 1. User taps "Send"        │                           │
     │    (confirm=false)         │                           │
     │                            │                           │
     │ 2. Launch URL:             │                           │
     │    gdm://v1/perform?...    │                           │
     ├───────────────────────────>│                           │
     │                            │                           │
     │                            │ 3. Open GDM app           │
     │                            │   (in background)         │
     │                            ├──────────────────────────>│
     │                            │                           │
     │                            │                           │ 4. AppDelegate
     │                            │                           │    openURL called
     │                            │                           │    BEFORE UI shows
     │                            │                           │
     │                            │                           │ 5. Parse URL
     │                            │                           │    Check confirm=?
     │                            │                           │
     │                            │                           │ 6. Process in
     │                            │                           │    background thread:
     │                            │                           │    - Connect token
     │                            │                           │    - Sign/Encrypt
     │                            │                           │    - Disconnect
     │                            │                           │    (50-500ms)
     │                            │                           │
     │                            │ 7. Callback URL:          │
     │                            │    frontendapp://result   │
     │                            │<──────────────────────────┤
     │                            │                           │
     │ 8. Return to ThirdPartyApp │                           │
     │    with result             │                           │
     │<───────────────────────────┤                           │
     │                            │                           │
     │ 9. Display result          │                           │
     │    (user never left!)      │                           │
     │                            │                           │

Total Time: ~1 second
User Experience: Seamless, stays in app
```

## Flow 2: Confirmation Mode (Secure & Visible)

```
┌─────────────────────────────────────────────────────────────────────┐
│ USER SEES GDM UI - EXPLICIT CONFIRMATION REQUIRED                    │
└─────────────────────────────────────────────────────────────────────┘

ThirdPartyApp                    iOS                         GDM
─────────────                    ───                         ───
     │                            │                           │
     │ 1. User taps "Send"        │                           │
     │    (confirm=true)          │                           │
     │                            │                           │
     │ 2. Launch URL:             │                           │
     │    gdm://v1/perform?...    │                           │
     │    &confirm=true           │                           │
     ├───────────────────────────>│                           │
     │                            │                           │
     │                            │ 3. Open GDM app           │
     │                            │   (foreground)            │
     │                            ├──────────────────────────>│
     │                            │                           │
     │                            │                           │ 4. AppDelegate
     │                            │                           │    openURL called
     │                            │                           │
     │                            │                           │ 5. Parse URL
     │                            │                           │    confirm=true
     │                            │                           │
     │                            │                           │ 6. Send to Flutter
     │                            │                           │    via MethodChannel
     │                            │                           │
     │                            │                           │ 7. Show UI:
     │                            │                           │    ┌──────────────┐
     │                            │                           │    │ CONFIRM      │
     │                            │                           │    │ Operation    │
     │                            │                           │    │ [APPROVE]    │
     │                            │                           │    │ [CANCEL]     │
     │                            │                           │    └──────────────┘
     │                            │                           │
     │                            │                           │ 8. User taps
     │                            │                           │    APPROVE
     │                            │                           │
     │                            │                           │ 9. Process:
     │                            │                           │    - Connect token
     │                            │                           │    - Sign/Encrypt
     │                            │                           │    - Disconnect
     │                            │                           │
     │                            │ 10. Callback URL:         │
     │                            │     frontendapp://result  │
     │                            │<──────────────────────────┤
     │                            │                           │
     │ 11. Return to ThirdPartyApp│                           │
     │     with result            │                           │
     │<───────────────────────────┤                           │
     │                            │                           │
     │ 12. Display result         │                           │
     │                            │                           │

Total Time: 3-6 seconds
User Experience: Secure, explicit approval
```

## Key Decision Point in GDM

```swift
// In AppDelegate.swift - application:openURL:

func processRequestInBackground(..., requiresConfirmation: Bool) {
    
    if requiresConfirmation {
        // ═══════════════════════════════════════
        // PATH A: CONFIRMATION MODE
        // ═══════════════════════════════════════
        // Send to Flutter UI
        urlChannel.invokeMethod("handleURL", ...)
        // User sees confirmation screen
        // User must approve
        
    } else {
        // ═══════════════════════════════════════
        // PATH B: BACKGROUND MODE
        // ═══════════════════════════════════════
        // Process immediately in background thread
        DispatchQueue.global().async {
            let result = performTokenOperation(...)
            // Build callback URL
            // Return to calling app
            UIApplication.shared.open(callbackURL)
        }
    }
}
```

## Component Interaction

```
┌────────────────────────────────────────────────────────────────┐
│                         GDM App                                 │
│                                                                 │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │                    AppDelegate.swift                      │  │
│  │  ┌────────────────────────────────────────────────────┐  │  │
│  │  │  application:openURL:                              │  │  │
│  │  │  • Called BEFORE UI appears                        │  │  │
│  │  │  • Parses URL parameters                           │  │  │
│  │  │  • Decides: Background or Confirmation?            │  │  │
│  │  └────────────────────────────────────────────────────┘  │  │
│  │                                                            │  │
│  │         ┌─────────────────┐      ┌──────────────────┐    │  │
│  │         │ Background Path │      │ Confirmation Path│    │  │
│  │         └────────┬────────┘      └────────┬─────────┘    │  │
│  │                  │                        │               │  │
│  │                  v                        v               │  │
│  │    ┌──────────────────────┐   ┌────────────────────┐    │  │
│  │    │ UsbTokenService      │   │ Flutter UI         │    │  │
│  │    │ • connect()          │   │ • Show confirm     │    │  │
│  │    │ • sign/encrypt       │   │ • User approves    │    │  │
│  │    │ • disconnect()       │   │ • Call token       │    │  │
│  │    └──────────────────────┘   └────────────────────┘    │  │
│  │                  │                        │               │  │
│  │                  └────────────┬───────────┘               │  │
│  │                               v                           │  │
│  │                    ┌────────────────────┐                 │  │
│  │                    │ Build Callback URL │                 │  │
│  │                    │ Open calling app   │                 │  │
│  │                    └────────────────────┘                 │  │
│  └──────────────────────────────────────────────────────────┘  │
└────────────────────────────────────────────────────────────────┘
```

## Performance Comparison

```
Background Mode:
├─ URL Launch:        200ms
├─ Token Connect:     100ms
├─ Operation:         200ms
├─ Token Disconnect:   50ms
├─ Callback:          200ms
└─ Total:            ~750ms ⚡

Confirmation Mode:
├─ URL Launch:        200ms
├─ Show UI:           300ms
├─ User Decision:    2000ms 👤
├─ Token Connect:     100ms
├─ Operation:         200ms
├─ Token Disconnect:   50ms
├─ Callback:          200ms
└─ Total:           ~3050ms 🔒
```

## Security Model

```
┌─────────────────────────────────────────────────────────────┐
│                    Operation Security                        │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  Background Mode:                                            │
│  ┌────────────────────────────────────────────────────┐     │
│  │ ⚠️  No user confirmation                           │     │
│  │ ✅  Fast & convenient                              │     │
│  │ ⚠️  Suitable for pre-authorized operations         │     │
│  │ 📝  Must log all operations                        │     │
│  │ 🔐  Consider rate limiting                         │     │
│  └────────────────────────────────────────────────────┘     │
│                                                              │
│  Confirmation Mode:                                          │
│  ┌────────────────────────────────────────────────────┐     │
│  │ ✅  User sees operation details                    │     │
│  │ ✅  Explicit approval required                     │     │
│  │ ✅  Better audit trail                             │     │
│  │ ✅  Compliance-friendly                            │     │
│  │ 🔒  Recommended for production                     │     │
│  └────────────────────────────────────────────────────┘     │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

## URL Parameter Reference

```
gdm://v1/perform
  ?op=sign|encrypt|decrypt     [REQUIRED] Operation type
  &requestId=<unique-id>       [REQUIRED] Request identifier
  &callback=<url-encoded>      [REQUIRED] Return URL
  &data=<base64>               [REQUIRED] Data to process
  &confirm=true|false          [OPTIONAL] Require confirmation
  &meta=<base64-json>          [OPTIONAL] Additional metadata
  &partnerId=<id>              [OPTIONAL] Partner app ID
```

## Error Handling

```
GDM Processing
     │
     ├─ Success ──────────> callback?status=ok&resultData=...
     │
     ├─ Token Error ──────> callback?status=error&errorCode=TOKEN_NOT_CONNECTED
     │
     ├─ Invalid Request ──> callback?status=error&errorCode=INVALID_REQUEST
     │
     ├─ User Cancelled ───> callback?status=cancelled
     │
     └─ Timeout ──────────> callback?status=error&errorCode=TIMEOUT
```

This architecture provides the best balance between performance and security while working within iOS limitations.
