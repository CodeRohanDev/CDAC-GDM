import 'package:flutter/material.dart';
import 'dart:async';
import '../models/usb_token.dart';
import '../services/token_service.dart';

class TokenSelectionScreen extends StatefulWidget {
  const TokenSelectionScreen({super.key});

  @override
  State<TokenSelectionScreen> createState() => _TokenSelectionScreenState();
}

class _TokenSelectionScreenState extends State<TokenSelectionScreen> {
  List<UsbToken> _tokens = [];
  bool _isLoading = false;
  String? _error;
  StreamSubscription? _tokenSubscription;

  @override
  void initState() {
    super.initState();
    _setupTokenListener();
    _queryTokens();
  }

  void _setupTokenListener() {
    _tokenSubscription = TokenService().tokenResponseStream.listen((response) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;

        switch (response.type) {
          case TokenResponseType.list:
            _tokens = response.tokens ?? [];
            _error = _tokens.isEmpty ? 'No tokens found' : null;
            break;

          case TokenResponseType.selected:
            // Token selected successfully
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Token selected successfully')),
            );
            Navigator.of(context).pop(true);
            break;

          case TokenResponseType.error:
            _error = response.error;
            break;
        }
      });
    });
  }

  Future<void> _queryTokens() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final success = await TokenService.queryTokens();
    if (!success && mounted) {
      setState(() {
        _isLoading = false;
        _error = 'GDM app not installed';
      });
    }
  }

  Future<void> _selectToken(UsbToken token) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final success = await TokenService.selectToken(token.id);
    if (!success && mounted) {
      setState(() {
        _isLoading = false;
        _error = 'Failed to select token';
      });
    }
  }

  @override
  void dispose() {
    _tokenSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select USB Token'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _queryTokens,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Scanning for tokens...'),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              _error!,
              style: const TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _queryTokens,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    if (_tokens.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.usb_off, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'No USB tokens found',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Please connect a USB token and try again',
              style: TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _queryTokens,
              icon: const Icon(Icons.refresh),
              label: const Text('Scan Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _tokens.length,
      itemBuilder: (context, index) {
        final token = _tokens[index];
        final isSelected = TokenService().selectedToken?.id == token.id;

        return Card(
          elevation: isSelected ? 4 : 1,
          color: isSelected ? Colors.purple.shade50 : null,
          child: ListTile(
            leading: Icon(
              Icons.usb,
              size: 40,
              color: token.isConnected ? Colors.green : Colors.grey,
            ),
            title: Text(
              token.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Manufacturer: ${token.manufacturer}'),
                Text('Serial: ${token.serialNumber}'),
                Text(
                  token.isConnected ? 'Connected' : 'Disconnected',
                  style: TextStyle(
                    color: token.isConnected ? Colors.green : Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            trailing: isSelected
                ? const Icon(Icons.check_circle, color: Colors.green)
                : const Icon(Icons.arrow_forward_ios),
            onTap: token.isConnected ? () => _selectToken(token) : null,
          ),
        );
      },
    );
  }
}
