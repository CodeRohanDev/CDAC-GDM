import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/log_service.dart';

class LogViewerScreen extends StatefulWidget {
  const LogViewerScreen({super.key});

  @override
  State<LogViewerScreen> createState() => _LogViewerScreenState();
}

class _LogViewerScreenState extends State<LogViewerScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _copyAllLogs(BuildContext context) {
    final logs = LogService().getLogs();
    if (logs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No logs to copy')),
      );
      return;
    }

    final logText = logs.map((log) {
      return '[${log.timestamp}] [${log.level.name.toUpperCase()}] ${log.message}';
    }).join('\n');

    Clipboard.setData(ClipboardData(text: logText));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied ${logs.length} log entries to clipboard'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _copyLogEntry(BuildContext context, LogEntry log) {
    final logText = '[${log.timestamp}] [${log.level.name.toUpperCase()}] ${log.message}';
    Clipboard.setData(ClipboardData(text: logText));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Log entry copied to clipboard'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Operation Logs'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.copy_all),
            onPressed: () => _copyAllLogs(context),
            tooltip: 'Copy All Logs',
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () {
              LogService().clearLogs();
              setState(() {});
            },
            tooltip: 'Clear Logs',
          ),
          IconButton(
            icon: const Icon(Icons.arrow_downward),
            onPressed: _scrollToBottom,
            tooltip: 'Scroll to Bottom',
          ),
        ],
      ),
      body: StreamBuilder<List<LogEntry>>(
        stream: LogService().logStream,
        builder: (context, snapshot) {
          final logs = snapshot.data ?? LogService().getLogs();

          if (logs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.article_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No logs yet',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Perform an operation to see logs',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          // Auto-scroll to bottom when new logs arrive
          WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

          return ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.all(8),
            itemCount: logs.length,
            itemBuilder: (context, index) {
              final log = logs[index];
              return _buildLogEntry(log);
            },
          );
        },
      ),
    );
  }

  Widget _buildLogEntry(LogEntry log) {
    Color bgColor;
    Color textColor;
    IconData icon;

    switch (log.level) {
      case LogLevel.info:
        bgColor = Colors.blue.shade50;
        textColor = Colors.blue.shade900;
        icon = Icons.info_outline;
        break;
      case LogLevel.success:
        bgColor = Colors.green.shade50;
        textColor = Colors.green.shade900;
        icon = Icons.check_circle_outline;
        break;
      case LogLevel.warning:
        bgColor = Colors.orange.shade50;
        textColor = Colors.orange.shade900;
        icon = Icons.warning_amber_outlined;
        break;
      case LogLevel.error:
        bgColor = Colors.red.shade50;
        textColor = Colors.red.shade900;
        icon = Icons.error_outline;
        break;
      case LogLevel.debug:
        bgColor = Colors.grey.shade100;
        textColor = Colors.grey.shade900;
        icon = Icons.bug_report_outlined;
        break;
    }

    return Card(
      color: bgColor,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: InkWell(
        onLongPress: () => _copyLogEntry(context, log),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 16, color: textColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SelectableText(
                      log.timestamp,
                      style: TextStyle(
                        fontSize: 10,
                        color: textColor.withValues(alpha: 0.7),
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  Text(
                    log.level.name.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: Icon(Icons.copy, size: 16, color: textColor),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => _copyLogEntry(context, log),
                    tooltip: 'Copy log entry',
                  ),
                ],
              ),
              const SizedBox(height: 4),
              SelectableText(
                log.message,
                style: TextStyle(
                  fontSize: 13,
                  color: textColor,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
