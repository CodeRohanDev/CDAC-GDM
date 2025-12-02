import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/log_service.dart';

class ResultScreen extends StatelessWidget {
  final Uri uri;

  const ResultScreen({super.key, required this.uri});

  @override
  Widget build(BuildContext context) {
    // Close any loading dialogs when result arrives
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Pop all dialogs until we reach the home screen
      while (Navigator.of(context).canPop() && 
             ModalRoute.of(context)?.settings.name != '/') {
        try {
          Navigator.of(context).pop();
        } catch (e) {
          break;
        }
      }
    });

    final status = uri.queryParameters['status'] ?? 'unknown';
    final requestId = uri.queryParameters['requestId'] ?? 'N/A';
    final resultData = uri.queryParameters['resultData'];
    final errorCode = uri.queryParameters['errorCode'];
    final errorMsg = uri.queryParameters['errorMsg'];
    final gdmVersion = uri.queryParameters['gdmVersion'];

    final isSuccess = status == 'ok';
    final isCancelled = status == 'cancelled';
    
    // Log the result
    if (isSuccess) {
      LogService().success('✅ Operation completed successfully');
      LogService().info('Result length: ${resultData?.length ?? 0} chars');
    } else if (isCancelled) {
      LogService().warning('⚠️ Operation cancelled by user');
    } else {
      LogService().error('❌ Operation failed: ${errorCode ?? "UNKNOWN"}');
      if (errorMsg != null) {
        LogService().error('Error: $errorMsg');
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('GDM Result'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Icon(
                isSuccess
                    ? Icons.check_circle
                    : isCancelled
                        ? Icons.cancel
                        : Icons.error,
                size: 80,
                color: isSuccess
                    ? Colors.green
                    : isCancelled
                        ? Colors.orange
                        : Colors.red,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              status.toUpperCase(),
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: isSuccess
                    ? Colors.green
                    : isCancelled
                        ? Colors.orange
                        : Colors.red,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),
            _buildInfoCard('Request ID', requestId),
            if (gdmVersion != null) ...[
              const SizedBox(height: 10),
              _buildInfoCard('GDM Version', gdmVersion),
            ],
            if (resultData != null) ...[
              const SizedBox(height: 10),
              Card(
                color: Colors.green.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green),
                          SizedBox(width: 8),
                          Text(
                            'Result Data',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _decodeResult(resultData),
                        style: const TextStyle(
                          fontSize: 12,
                          fontFamily: 'monospace',
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Length: ${_decodeResult(resultData).length} bytes',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (errorCode != null) ...[
              const SizedBox(height: 10),
              _buildInfoCard('Error Code', errorCode),
            ],
            if (errorMsg != null) ...[
              const SizedBox(height: 10),
              _buildInfoCard('Error Message', errorMsg),
            ],
            const Spacer(),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text(
                'Back to Home',
                style: TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _decodeResult(String data) {
    try {
      final decoded = base64Decode(data);
      return utf8.decode(decoded, allowMalformed: true);
    } catch (e) {
      return data;
    }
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
