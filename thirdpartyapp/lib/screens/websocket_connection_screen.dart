import 'package:flutter/material.dart';
import '../services/websocket_token_service.dart' as ws;

class WebSocketConnectionScreen extends StatefulWidget {
  const WebSocketConnectionScreen({super.key});

  @override
  State<WebSocketConnectionScreen> createState() => _WebSocketConnectionScreenState();
}

class _WebSocketConnectionScreenState extends State<WebSocketConnectionScreen> {
  final _service = ws.WebSocketTokenService();
  final _secretCodeController = TextEditingController();
  final _urlController = TextEditingController(text: 'ws://localhost:5090/GDM');
  
  ws.ConnectionState _connectionState = ws.ConnectionState.disconnected;
  int _securityMode = 0;
  String? _appId;
  String? _errorMessage;
  List<ws.TokenEvent> _tokenEvents = [];

  @override
  void initState() {
    super.initState();
    _setupListeners();
  }

  void _setupListeners() {
    _service.connectionStream.listen((state) {
      setState(() {
        _connectionState = state;
        if (state == ws.ConnectionState.authenticated) {
          _errorMessage = null;
        }
      });
    });

    _service.tokenEventStream.listen((event) {
      setState(() {
        _tokenEvents.insert(0, event);
        if (_tokenEvents.length > 10) {
          _tokenEvents.removeLast();
        }
      });
    });

    _service.errorStream.listen((error) {
      setState(() {
        _errorMessage = error;
      });
    });
  }

  Future<void> _connect() async {
    setState(() {
      _errorMessage = null;
    });
    
    try {
      await _service.connect(url: _urlController.text);
      _appId = _service.appId;
    } catch (e) {
      setState(() {
        _errorMessage = 'Connection failed: $e';
      });
    }
  }

  void _disconnect() {
    _service.disconnect();
    setState(() {
      _appId = null;
      _tokenEvents.clear();
    });
  }

  Future<void> _authenticate() async {
    final secretCode = _secretCodeController.text;
    if (secretCode.length != 4) {
      setState(() {
        _errorMessage = 'Secret code must be 4 digits';
      });
      return;
    }

    try {
      await _service.authenticate(secretCode, securityMode: _securityMode);
      setState(() {
        _errorMessage = null;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Authentication failed: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('WebSocket Connection'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildConnectionCard(),
            const SizedBox(height: 16),
            if (_connectionState == ws.ConnectionState.waitingForAuth)
              _buildAuthenticationCard(),
            if (_connectionState == ws.ConnectionState.authenticated)
              _buildStatusCard(),
            const SizedBox(height: 16),
            _buildTokenEventsCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildConnectionCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _getConnectionIcon(),
                  color: _getConnectionColor(),
                ),
                const SizedBox(width: 8),
                Text(
                  'Connection',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _urlController,
              decoration: const InputDecoration(
                labelText: 'WebSocket URL',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.link),
              ),
              enabled: !_service.isConnected,
            ),
            const SizedBox(height: 16),
            Text(
              'Status: ${_getConnectionStatusText()}',
              style: TextStyle(
                color: _getConnectionColor(),
                fontWeight: FontWeight.bold,
              ),
            ),
            if (_appId != null) ...[
              const SizedBox(height: 8),
              Text('App ID: ${_appId!.substring(0, 8)}...'),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.red),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _service.isConnected ? null : _connect,
                    icon: const Icon(Icons.power),
                    label: const Text('Connect'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _service.isConnected ? _disconnect : null,
                    icon: const Icon(Icons.power_off),
                    label: const Text('Disconnect'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAuthenticationCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.security, color: Colors.orange),
                const SizedBox(width: 8),
                Text(
                  'Authentication Required',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Enter the 4-digit secret code displayed in the GDM app:',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _secretCodeController,
              decoration: const InputDecoration(
                labelText: 'Secret Code',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.pin),
                hintText: '1234',
              ),
              keyboardType: TextInputType.number,
              maxLength: 4,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              value: _securityMode,
              decoration: const InputDecoration(
                labelText: 'Security Mode',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 0, child: Text('Mode 0 (Plain)')),
                DropdownMenuItem(value: 1, child: Text('Mode 1 (AES-256 + SHA-256)')),
                DropdownMenuItem(value: 2, child: Text('Mode 2 (AES-256 + ECDH)')),
              ],
              onChanged: (value) {
                setState(() {
                  _securityMode = value ?? 0;
                });
              },
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _authenticate,
                icon: const Icon(Icons.check),
                label: const Text('Authenticate'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    return Card(
      color: Colors.green.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.green),
                const SizedBox(width: 8),
                Text(
                  'Authenticated',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Security Mode: $_securityMode'),
            Text('App ID: ${_appId ?? 'N/A'}'),
          ],
        ),
      ),
    );
  }

  Widget _buildTokenEventsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.event),
                const SizedBox(width: 8),
                Text(
                  'Token Events',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_tokenEvents.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No events yet'),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _tokenEvents.length,
                itemBuilder: (context, index) {
                  final event = _tokenEvents[index];
                  return ListTile(
                    leading: Icon(
                      event.isConnected ? Icons.usb : Icons.usb_off,
                      color: event.isConnected ? Colors.green : Colors.red,
                    ),
                    title: Text(event.serialNumber),
                    subtitle: Text(event.slotDescription),
                    trailing: Text(
                      event.isConnected ? 'Connected' : 'Removed',
                      style: TextStyle(
                        color: event.isConnected ? Colors.green : Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  IconData _getConnectionIcon() {
    switch (_connectionState) {
      case ws.ConnectionState.disconnected:
        return Icons.cloud_off;
      case ws.ConnectionState.connecting:
        return Icons.cloud_sync;
      case ws.ConnectionState.connected:
      case ws.ConnectionState.waitingForAuth:
        return Icons.cloud_queue;
      case ws.ConnectionState.authenticated:
        return Icons.cloud_done;
      case ws.ConnectionState.authFailed:
        return Icons.cloud_off;
    }
  }

  Color _getConnectionColor() {
    switch (_connectionState) {
      case ws.ConnectionState.disconnected:
        return Colors.grey;
      case ws.ConnectionState.connecting:
        return Colors.orange;
      case ws.ConnectionState.connected:
      case ws.ConnectionState.waitingForAuth:
        return Colors.blue;
      case ws.ConnectionState.authenticated:
        return Colors.green;
      case ws.ConnectionState.authFailed:
        return Colors.red;
    }
  }

  String _getConnectionStatusText() {
    switch (_connectionState) {
      case ws.ConnectionState.disconnected:
        return 'Disconnected';
      case ws.ConnectionState.connecting:
        return 'Connecting...';
      case ws.ConnectionState.connected:
        return 'Connected';
      case ws.ConnectionState.waitingForAuth:
        return 'Waiting for authentication';
      case ws.ConnectionState.authenticated:
        return 'Authenticated';
      case ws.ConnectionState.authFailed:
        return 'Authentication failed';
    }
  }

  @override
  void dispose() {
    _secretCodeController.dispose();
    _urlController.dispose();
    super.dispose();
  }
}
