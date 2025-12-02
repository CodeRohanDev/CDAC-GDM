import 'dart:async';
import 'package:intl/intl.dart';

enum LogLevel { info, success, warning, error, debug }

class LogEntry {
  final String timestamp;
  final LogLevel level;
  final String message;

  LogEntry({
    required this.timestamp,
    required this.level,
    required this.message,
  });
}

class LogService {
  static final LogService _instance = LogService._internal();
  factory LogService() => _instance;
  LogService._internal();

  final List<LogEntry> _logs = [];
  final _logController = StreamController<List<LogEntry>>.broadcast();

  Stream<List<LogEntry>> get logStream => _logController.stream;

  void log(String message, {LogLevel level = LogLevel.info}) {
    final timestamp = DateFormat('HH:mm:ss.SSS').format(DateTime.now());
    final entry = LogEntry(
      timestamp: timestamp,
      level: level,
      message: message,
    );
    _logs.add(entry);
    _logController.add(List.from(_logs));
  }

  void info(String message) => log(message, level: LogLevel.info);
  void success(String message) => log(message, level: LogLevel.success);
  void warning(String message) => log(message, level: LogLevel.warning);
  void error(String message) => log(message, level: LogLevel.error);
  void debug(String message) => log(message, level: LogLevel.debug);

  List<LogEntry> getLogs() => List.from(_logs);

  void clearLogs() {
    _logs.clear();
    _logController.add([]);
  }

  void dispose() {
    _logController.close();
  }
}
