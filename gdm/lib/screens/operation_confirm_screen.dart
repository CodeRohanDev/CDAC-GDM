import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import '../models/operation_request.dart';
import '../services/token_service.dart';
import '../services/url_handler_service.dart';

class OperationConfirmScreen extends StatefulWidget {
  final OperationRequest request;

  const OperationConfirmScreen({super.key, required this.request});

  @override
  State<OperationConfirmScreen> createState() => _OperationConfirmScreenState();
}

class _OperationConfirmScreenState extends State<OperationConfirmScreen> {
  bool _isProcessing = false;

  String get _operationIcon {
    switch (widget.request.operation) {
      case 'sign':
        return '✍️';
      case 'encrypt':
        return '🔒';
      case 'decrypt':
        return '🔓';
      default:
        return '❓';
    }
  }

  String _getDataPreview() {
    try {
      final decoded = base64Decode(widget.request.data);
      final text = utf8.decode(decoded, allowMalformed: true);
      return text.length > 50 ? '${text.substring(0, 50)}...' : text;
    } catch (e) {
      return 'Binary data (${widget.request.data.length} chars)';
    }
  }

  Future<void> _handleConfirm() async {
    setState(() => _isProcessing = true);

    final result = await TokenService.performOperation(
      operation: widget.request.operation,
      data: widget.request.data,
    );

    String callbackUrl;
    if (result['success']) {
      callbackUrl = URLHandlerService.buildCallbackUrl(
        callback: widget.request.callback,
        requestId: widget.request.requestId,
        status: 'ok',
        resultData: result['data'],
      );
    } else {
      callbackUrl = URLHandlerService.buildCallbackUrl(
        callback: widget.request.callback,
        requestId: widget.request.requestId,
        status: 'error',
        errorCode: result['errorCode'],
        errorMsg: result['errorMessage'],
      );
    }

    await _launchCallback(callbackUrl);
  }

  Future<void> _handleCancel() async {
    final callbackUrl = URLHandlerService.buildCallbackUrl(
      callback: widget.request.callback,
      requestId: widget.request.requestId,
      status: 'cancelled',
      errorMsg: 'User cancelled operation',
    );

    await _launchCallback(callbackUrl);
  }

  Future<void> _launchCallback(String url) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
        if (mounted) {
          Navigator.of(context).pop();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to launch callback: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Confirm Operation'),
      ),
      body: _isProcessing
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Text(
                      _operationIcon,
                      style: const TextStyle(fontSize: 80),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    widget.request.operation.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 30),
                  _buildInfoCard('Request ID', widget.request.requestId),
                  const SizedBox(height: 10),
                  _buildInfoCard('Callback App', widget.request.callback),
                  const SizedBox(height: 10),
                  _buildInfoCard('Data Preview', _getDataPreview()),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: _handleConfirm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text(
                      'CONFIRM',
                      style: TextStyle(fontSize: 18),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: _handleCancel,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text(
                      'CANCEL',
                      style: TextStyle(fontSize: 18),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildInfoCard(String label, String value) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}
