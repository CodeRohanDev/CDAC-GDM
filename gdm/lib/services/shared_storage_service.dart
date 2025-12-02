import 'package:flutter/services.dart';
import 'dart:convert';

class SharedStorageService {
  static const platform = MethodChannel('com.example.gdm/shared');
  static const String appGroupId = 'group.com.example.gdm.shared';

  // Write request to shared container
  static Future<bool> writeRequest(Map<String, dynamic> request) async {
    try {
      await platform.invokeMethod('writeRequest', {
        'data': jsonEncode(request),
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  // Read pending requests
  static Future<List<Map<String, dynamic>>> readRequests() async {
    try {
      final result = await platform.invokeMethod('readRequests');
      if (result != null) {
        final List<dynamic> requests = jsonDecode(result);
        return requests.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // Write response
  static Future<bool> writeResponse(String requestId, Map<String, dynamic> response) async {
    try {
      await platform.invokeMethod('writeResponse', {
        'requestId': requestId,
        'data': jsonEncode(response),
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  // Read response for specific request
  static Future<Map<String, dynamic>?> readResponse(String requestId) async {
    try {
      final result = await platform.invokeMethod('readResponse', {
        'requestId': requestId,
      });
      if (result != null) {
        return jsonDecode(result);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Send notification to other app
  static Future<void> notifyApp(String notificationName) async {
    try {
      await platform.invokeMethod('sendNotification', {
        'name': notificationName,
      });
    } catch (e) {
      // Ignore
    }
  }
}
