import 'package:flutter/material.dart';
import '../models/gdm_error.dart';

/// Error Dialog Widget
/// Displays GDM errors in a user-friendly way
class ErrorDialog extends StatelessWidget {
  final GDMError error;
  final VoidCallback? onRetry;

  const ErrorDialog({
    super.key,
    required this.error,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Text(
            error.severityIcon,
            style: const TextStyle(fontSize: 24),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text('Error'),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // User-friendly message
          Text(
            error.userFriendlyMessage,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          
          // Suggested action
          if (error.suggestedAction != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.lightbulb_outline,
                    color: Colors.blue.shade700,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      error.suggestedAction!,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.blue.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          
          // Technical details (expandable)
          const SizedBox(height: 16),
          ExpansionTile(
            title: const Text(
              'Technical Details',
              style: TextStyle(fontSize: 14),
            ),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(top: 8),
            children: [
              _buildDetailRow('Error Code', error.code.toString()),
              if (error.statusWord != null)
                _buildDetailRow('Status Word', error.statusWord!),
              _buildDetailRow('Message', error.message),
            ],
          ),
        ],
      ),
      actions: [
        if (error.isRecoverable && onRetry != null)
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              onRetry?.call();
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Show error dialog
  static void show(
    BuildContext context,
    GDMError error, {
    VoidCallback? onRetry,
  }) {
    showDialog(
      context: context,
      builder: (context) => ErrorDialog(
        error: error,
        onRetry: onRetry,
      ),
    );
  }

  /// Show error from URI
  static void showFromUri(
    BuildContext context,
    Uri uri, {
    VoidCallback? onRetry,
  }) {
    final error = GDMError.fromUri(uri);
    show(context, error, onRetry: onRetry);
  }
}

/// Error Snackbar
/// Shows a brief error message at the bottom
class ErrorSnackbar {
  static void show(BuildContext context, GDMError error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Text(error.severityIcon),
            const SizedBox(width: 8),
            Expanded(
              child: Text(error.userFriendlyMessage),
            ),
          ],
        ),
        backgroundColor: _getBackgroundColor(error.code),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Details',
          textColor: Colors.white,
          onPressed: () {
            ErrorDialog.show(context, error);
          },
        ),
      ),
    );
  }

  static Color _getBackgroundColor(int code) {
    if (code == 0) return Colors.green;
    if (code >= -4) return Colors.orange;
    if (code >= -123) return Colors.red;
    return Colors.red.shade900;
  }
}
