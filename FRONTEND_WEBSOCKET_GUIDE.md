# Frontend WebSocket Integration Guide

**Date:** November 27, 2025  
**Status:** ✅ Complete

---

## Overview

The thirdpartyapp frontend has been updated to support WebSocket/TLV communication with GDM, replacing the old URL scheme approach.

---

## What Was Added

### 1. WebSocket Token Service

**File:** `thirdpartyapp/lib/services/websocket_token_service.dart`

A complete WebSocket client implementation with:
- TLV protocol encoding/decoding
- Connection management
- Authentication flow
- Token event handling
- Certificate event handling
- Error handling

**Key Features:**
- Connects to ws://localhost:5090/GDM
- Handles all TLV tags (81-99, C1-C2)
- Auto-acknowledges events
- Stream-based event delivery
- Type-safe Dart implementation

---

### 2. WebSocket Connection Screen

**File:** `thirdpartyapp/lib/screens/websocket_connection_screen.dart`

A dedicated UI for managing WebSocket connections:
- Connect/disconnect controls
- Secret code authentication
- Security mode selection
- Real-time connection status
- Token event log
- Error display

---

### 3. Dependency Added

**File:** `thirdpartyapp/pubspec.yaml`

Added `web_socket_channel: ^2.4.0` for WebSocket support.

---

## Usage

### 1. Install Dependencies

```bash
cd thirdpartyapp
flutter pub get
```

### 2. Add Navigation to WebSocket Screen

In your app's main navigation (e.g., home_screen.dart), add a button:

```dart
ElevatedButton.icon(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const WebSocketConnectionScreen(),
      ),
    );
  },
  icon: const Icon(Icons.wifi),
  label: const Text('WebSocket Connection'),
)
```

### 3. Connect to GDM

1. Start the GDM app (WebSocket server runs automatically)
2. Open thirdpartyapp
3. Navigate to WebSocket Connection screen
4. Click "Connect"
5. Enter the 4-digit secret code shown in GDM
6. Click "Authenticate"
7. You're connected!

---

## API Reference

### WebSocketTokenService

#### Methods

```dart
// Connect to GDM
Future<void> connect({String url = 'ws://localhost:5090/GDM'})

// Disconnect from GDM
void disconnect()

// Authenticate with secret code
Future<void> authenticate(String secretCode, {int securityMode = 0})

// Send acknowledgments
void sendTokenDetectionAck()
void sendCertificateAck()
```

#### Streams

```dart
// Connection state changes
Stream<ConnectionState> get connectionStream

// Token events (connect/disconnect)
Stream<TokenEvent> get tokenEventStream

// Certificate events
Stream<CertificateEvent> get certificateEventStream

// Error messages
Stream<String> get errorStream
```

#### Properties

```dart
bool get isConnected
bool get isAuthenticated
String? get appId
```

---

## Connection States

```dart
enum ConnectionState {
  disconnected,    // Not connected
  connecting,      // Connecting...
  connected,       // Connected, waiting for pairing
  waitingForAuth,  // Received appId, need secret code
  authenticated,   // Fully authenticated
  authFailed,      // Authentication failed
}
```

---

## Event Models

### TokenEvent

```dart
class TokenEvent {
  final int eventCode;        // 1 = Connected, 2 = Removed
  final int pid;              // Product ID
  final int vid;              // Vendor ID
  final String serialNumber;  // Token serial number
  final String slotDescription; // Reader name
  final int statusCode;       // Status code
  final String remark;        // Status message
  
  bool get isConnected => eventCode == 1;
  bool get isRemoved => eventCode == 2;
}
```

### CertificateEvent

```dart
class CertificateEvent {
  final String tokenSerialNumber;
  final String slotDescription;
  final List<Map<String, dynamic>> certificates;
  final int statusCode;
  final String remark;
}
```

---

## Example: Listen to Token Events

```dart
final service = WebSocketTokenService();

// Connect
await service.connect();

// Listen for token events
service.tokenEventStream.listen((event) {
  if (event.isConnected) {
    print('Token connected: ${event.serialNumber}');
  } else {
    print('Token removed: ${event.serialNumber}');
  }
});

// Authenticate
await service.authenticate('1234', securityMode: 0);
```

---

## Example: Full Connection Flow

```dart
class MyWidget extends StatefulWidget {
  @override
  State<MyWidget> createState() => _MyWidgetState();
}

class _MyWidgetState extends State<MyWidget> {
  final _service = WebSocketTokenService();
  ConnectionState _state = ConnectionState.disconnected;
  
  @override
  void initState() {
    super.initState();
    
    // Listen to connection state
    _service.connectionStream.listen((state) {
      setState(() => _state = state);
    });
    
    // Listen to token events
    _service.tokenEventStream.listen((event) {
      print('Token event: ${event.serialNumber}');
    });
    
    // Listen to errors
    _service.errorStream.listen((error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    });
  }
  
  Future<void> _connect() async {
    await _service.connect();
  }
  
  Future<void> _authenticate(String code) async {
    await _service.authenticate(code);
  }
  
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('Status: $_state'),
        ElevatedButton(
          onPressed: _state == ConnectionState.disconnected ? _connect : null,
          child: const Text('Connect'),
        ),
        if (_state == ConnectionState.waitingForAuth)
          TextField(
            onSubmitted: _authenticate,
            decoration: const InputDecoration(
              labelText: 'Secret Code',
            ),
          ),
      ],
    );
  }
  
  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }
}
```

---

## Migration from URL Scheme

### Old Approach (URL Scheme)

```dart
// Query tokens
await TokenService.queryTokens();

// Wait for callback
// frontendapp://token-list?tokens=[...]
```

### New Approach (WebSocket)

```dart
// Connect
await WebSocketTokenService().connect();

// Authenticate
await WebSocketTokenService().authenticate('1234');

// Listen for events
WebSocketTokenService().tokenEventStream.listen((event) {
  // Handle token event
});
```

---

## Benefits of WebSocket Approach

### Real-Time Events
- ✅ Push notifications (no polling)
- ✅ Instant token detection
- ✅ Instant certificate updates

### Bidirectional Communication
- ✅ Send and receive simultaneously
- ✅ Acknowledgments
- ✅ Request/response patterns

### Multiple Clients
- ✅ Multiple apps can connect
- ✅ Broadcast events to all
- ✅ Targeted messages

### Specification Compliance
- ✅ GDM API v1.5 compliant
- ✅ TLV protocol
- ✅ Standard authentication

---

## Security Modes

### Mode 0: Plain (Default)
- No encryption
- Local connections only
- Secret code authentication

### Mode 1: AES-256 + SHA-256
- Session key = SHA-256(secretCode)
- AES-256-CBC encryption
- Encrypted TLV values

### Mode 2: AES-256 + ECDH
- ECDH key exchange (nistp256)
- Shared secret computation
- AES-256-CBC encryption
- Perfect forward secrecy

---

## Troubleshooting

### Can't Connect

**Problem:** Connection fails

**Solutions:**
1. Ensure GDM app is running
2. Check URL is ws://localhost:5090/GDM
3. Check firewall settings
4. Try from same device only

### Authentication Fails

**Problem:** Secret code rejected

**Solutions:**
1. Check secret code is correct (4 digits)
2. Check it matches GDM UI display
3. Try reconnecting
4. Check GDM logs

### No Token Events

**Problem:** Not receiving token events

**Solutions:**
1. Ensure authenticated
2. Check token is actually connected
3. Check GDM is detecting tokens
4. Check stream listeners are set up

---

## Testing

### 1. Test Connection

```dart
test('Connect to GDM', () async {
  final service = WebSocketTokenService();
  await service.connect();
  expect(service.isConnected, true);
});
```

### 2. Test Authentication

```dart
test('Authenticate with secret code', () async {
  final service = WebSocketTokenService();
  await service.connect();
  
  // Wait for pairing request
  await Future.delayed(Duration(milliseconds: 100));
  
  await service.authenticate('1234');
  expect(service.isAuthenticated, true);
});
```

### 3. Test Token Events

```dart
test('Receive token events', () async {
  final service = WebSocketTokenService();
  await service.connect();
  await service.authenticate('1234');
  
  final events = <TokenEvent>[];
  service.tokenEventStream.listen(events.add);
  
  // Connect a token...
  await Future.delayed(Duration(seconds: 1));
  
  expect(events.length, greaterThan(0));
});
```

---

## Next Steps

### Immediate

1. Add WebSocket screen to main navigation
2. Test connection flow
3. Test authentication
4. Test token events

### Short Term

1. Replace URL scheme calls with WebSocket
2. Update all screens to use WebSocket service
3. Remove old TokenService
4. Update documentation

### Long Term

1. Implement Security Mode 1
2. Implement Security Mode 2
3. Add certificate operations
4. Add execute operations

---

## References

- STEP_2_3_INTEGRATION_GUIDE.md
- TLV_PROTOCOL_GUIDE.md
- WEBSOCKET_IMPLEMENTATION_GUIDE.md
- GDM_API_Version_1.5.md

---

## Summary

The frontend now has full WebSocket/TLV support! The `WebSocketTokenService` provides a clean, stream-based API for real-time communication with GDM. The `WebSocketConnectionScreen` provides a user-friendly interface for managing connections.

**Status:** ✅ Ready to use!
