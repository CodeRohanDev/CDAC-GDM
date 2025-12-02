import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:web_socket_channel/web_socket_channel.dart';

/// WebSocket-based token service using GDM API v1.5 TLV protocol
class WebSocketTokenService {
  static final WebSocketTokenService _instance = WebSocketTokenService._internal();
  factory WebSocketTokenService() => _instance;
  WebSocketTokenService._internal();

  WebSocketChannel? _channel;
  String? _appId;
  bool _isAuthenticated = false;
  int _securityMode = 0;

  final _connectionController = StreamController<ConnectionState>.broadcast();
  final _tokenEventController = StreamController<TokenEvent>.broadcast();
  final _certificateEventController = StreamController<CertificateEvent>.broadcast();
  final _errorController = StreamController<String>.broadcast();

  Stream<ConnectionState> get connectionStream => _connectionController.stream;
  Stream<TokenEvent> get tokenEventStream => _tokenEventController.stream;
  Stream<CertificateEvent> get certificateEventStream => _certificateEventController.stream;
  Stream<String> get errorStream => _errorController.stream;

  bool get isConnected => _channel != null;
  bool get isAuthenticated => _isAuthenticated;
  String? get appId => _appId;

  // Connect to GDM WebSocket server
  Future<void> connect({String url = 'ws://localhost:5090/GDM'}) async {
    if (_channel != null) {
      print('⚠️ Already connected');
      return;
    }

    try {
      print('🔌 Connecting to $url...');
      _channel = WebSocketChannel.connect(Uri.parse(url));

      _connectionController.add(ConnectionState.connecting);

      // Listen for messages
      _channel!.stream.listen(
        _handleMessage,
        onError: (error) {
          print('❌ WebSocket error: $error');
          _errorController.add('Connection error: $error');
          disconnect();
        },
        onDone: () {
          print('🔌 WebSocket closed');
          disconnect();
        },
      );

      _connectionController.add(ConnectionState.connected);
      print('✅ Connected to GDM');
    } catch (e) {
      print('❌ Failed to connect: $e');
      _errorController.add('Failed to connect: $e');
      _connectionController.add(ConnectionState.disconnected);
    }
  }

  // Disconnect from GDM
  void disconnect() {
    _channel?.sink.close();
    _channel = null;
    _appId = null;
    _isAuthenticated = false;
    _connectionController.add(ConnectionState.disconnected);
  }

  // Authenticate with secret code
  Future<void> authenticate(String secretCode, {int securityMode = 0}) async {
    if (_appId == null) {
      throw Exception('Not connected or no appId received');
    }

    final packet = _createTLVPacket(0x82, {
      'appId': _appId,
      'secretCode': secretCode,
      'securityMode': securityMode,
      'statusCode': 0,
    });

    _sendPacket(packet);
    _securityMode = securityMode;
    print('🔐 Sent authentication (Mode $securityMode)');
  }

  // Send token detection acknowledgment
  void sendTokenDetectionAck() {
    if (!_isAuthenticated) return;

    final packet = _createTLVPacket(0x92, {
      'appId': _appId,
      'statusCode': 1,
      'remark': 'Success',
    });

    _sendPacket(packet);
    print('📤 Sent token detection ack');
  }

  // Send certificate acknowledgment
  void sendCertificateAck() {
    if (!_isAuthenticated) return;

    final packet = _createTLVPacket(0x94, {
      'appId': _appId,
      'statusCode': 0,
      'remark': 'Success',
    });

    _sendPacket(packet);
    print('📤 Sent certificate ack');
  }

  // Handle incoming messages
  void _handleMessage(dynamic data) {
    if (data is! Uint8List) {
      print('⚠️ Received non-binary data');
      return;
    }

    try {
      final packet = _parseTLVPacket(data);
      _handleTLVPacket(packet);
    } catch (e) {
      print('❌ Failed to parse TLV packet: $e');
      _errorController.add('Failed to parse message: $e');
    }
  }

  // Handle TLV packet
  void _handleTLVPacket(TLVPacket packet) {
    print('📥 Received Tag 0x${packet.tag.toRadixString(16).toUpperCase().padLeft(2, '0')}');

    switch (packet.tag) {
      case 0x81: // Application Pairing Request
        _handlePairingRequest(packet.value);
        break;
      case 0x83: // Key Exchange Request
        _handleKeyExchangeRequest(packet.value);
        break;
      case 0x91: // Token Detection Event
        _handleTokenDetection(packet.value);
        break;
      case 0x93: // Certificate Event
        _handleCertificateEvent(packet.value);
        break;
      case 0x97: // Execute Operation Response
        _handleExecuteResponse(packet.value);
        break;
      case 0x99: // Error Message
        _handleError(packet.value);
        break;
      default:
        print('⚠️ Unknown tag: 0x${packet.tag.toRadixString(16)}');
    }
  }

  void _handlePairingRequest(Map<String, dynamic> value) {
    _appId = value['appId'] as String?;
    final statusCode = value['statusCode'] as int?;
    final gdmVersion = value['gdmVersion'] as double?;

    print('🔐 Pairing request received');
    print('   AppID: $_appId');
    print('   Status: $statusCode');
    print('   GDM Version: $gdmVersion');

    _connectionController.add(ConnectionState.waitingForAuth);
  }

  void _handleKeyExchangeRequest(Map<String, dynamic> value) {
    print('🔑 Key exchange request received');
    // TODO: Implement ECDH key exchange for Security Mode 2
  }

  void _handleTokenDetection(Map<String, dynamic> value) {
    final pid = value['pid'] as int?;
    final vid = value['vid'] as int?;
    final serialNumber = value['tokenSerialNumber'] as String?;
    final slotDescription = value['slotDescription'] as String?;
    final statusCode = value['statusCode'] as int?;
    final eventCode = value['eventCode'] as int?;
    final remark = value['remark'] as String?;

    final eventType = eventCode == 1 ? 'Connected' : 'Removed';
    print('🔌 Token $eventType: $serialNumber');

    _tokenEventController.add(TokenEvent(
      eventCode: eventCode ?? 0,
      pid: pid ?? 0,
      vid: vid ?? 0,
      serialNumber: serialNumber ?? '',
      slotDescription: slotDescription ?? '',
      statusCode: statusCode ?? 0,
      remark: remark ?? '',
    ));

    // Auto-acknowledge
    sendTokenDetectionAck();
  }

  void _handleCertificateEvent(Map<String, dynamic> value) {
    final tokenSerialNumber = value['tokenSerialNumber'] as String?;
    final slotDescription = value['slotDescription'] as String?;
    final certificates = value['certificates'] as List<dynamic>?;
    final statusCode = value['statusCode'] as int?;
    final remark = value['remark'] as String?;

    print('📜 Certificate event received');
    print('   Token: $tokenSerialNumber');
    print('   Certificates: ${certificates?.length ?? 0}');

    _certificateEventController.add(CertificateEvent(
      tokenSerialNumber: tokenSerialNumber ?? '',
      slotDescription: slotDescription ?? '',
      certificates: certificates?.map((cert) => cert as Map<String, dynamic>).toList() ?? [],
      statusCode: statusCode ?? 0,
      remark: remark ?? '',
    ));

    // Auto-acknowledge
    sendCertificateAck();
  }

  void _handleExecuteResponse(Map<String, dynamic> value) {
    print('✅ Execute operation response');
    print('   Status: ${value['statusCode']}');
  }

  void _handleError(Map<String, dynamic> value) {
    final statusCode = value['statusCode'] as int?;
    final remark = value['remark'] as String?;

    print('❌ Error: $statusCode - $remark');
    _errorController.add('Error $statusCode: $remark');

    if (statusCode == -124) {
      // Authentication failed
      _isAuthenticated = false;
      _connectionController.add(ConnectionState.authFailed);
    }
  }

  // Create TLV packet
  Uint8List _createTLVPacket(int tag, Map<String, dynamic> value) {
    final valueStr = jsonEncode(value);
    final valueBytes = utf8.encode(valueStr);
    final length = valueBytes.length;

    final packet = BytesBuilder();
    packet.addByte(tag);
    packet.addByte((length >> 24) & 0xFF);
    packet.addByte((length >> 16) & 0xFF);
    packet.addByte((length >> 8) & 0xFF);
    packet.addByte(length & 0xFF);
    packet.add(valueBytes);

    return packet.toBytes();
  }

  // Parse TLV packet
  TLVPacket _parseTLVPacket(Uint8List data) {
    if (data.length < 5) {
      throw Exception('Packet too short');
    }

    final tag = data[0];
    final length = (data[1] << 24) | (data[2] << 16) | (data[3] << 8) | data[4];

    if (data.length < 5 + length) {
      throw Exception('Incomplete packet');
    }

    final valueBytes = data.sublist(5, 5 + length);
    final valueStr = utf8.decode(valueBytes);
    final value = jsonDecode(valueStr) as Map<String, dynamic>;

    return TLVPacket(tag: tag, value: value);
  }

  // Send packet
  void _sendPacket(Uint8List packet) {
    if (_channel == null) {
      print('❌ Not connected');
      return;
    }

    _channel!.sink.add(packet);
  }

  void dispose() {
    disconnect();
    _connectionController.close();
    _tokenEventController.close();
    _certificateEventController.close();
    _errorController.close();
  }
}

// TLV Packet
class TLVPacket {
  final int tag;
  final Map<String, dynamic> value;

  TLVPacket({required this.tag, required this.value});
}

// Connection State
enum ConnectionState {
  disconnected,
  connecting,
  connected,
  waitingForAuth,
  authenticated,
  authFailed,
}

// Token Event
class TokenEvent {
  final int eventCode; // 1 = Connected, 2 = Removed
  final int pid;
  final int vid;
  final String serialNumber;
  final String slotDescription;
  final int statusCode;
  final String remark;

  TokenEvent({
    required this.eventCode,
    required this.pid,
    required this.vid,
    required this.serialNumber,
    required this.slotDescription,
    required this.statusCode,
    required this.remark,
  });

  bool get isConnected => eventCode == 1;
  bool get isRemoved => eventCode == 2;
}

// Certificate Event
class CertificateEvent {
  final String tokenSerialNumber;
  final String slotDescription;
  final List<Map<String, dynamic>> certificates;
  final int statusCode;
  final String remark;

  CertificateEvent({
    required this.tokenSerialNumber,
    required this.slotDescription,
    required this.certificates,
    required this.statusCode,
    required this.remark,
  });
}
