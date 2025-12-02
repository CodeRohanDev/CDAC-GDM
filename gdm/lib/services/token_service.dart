import 'package:flutter/services.dart';

class TokenService {
  static const platform = MethodChannel('com.example.gdm/token');

  static Future<Map<String, dynamic>> performOperation({
    required String operation,
    required String data,
  }) async {
    try {
      final result = await platform.invokeMethod('performOperation', {
        'operation': operation,
        'data': data,
      });

      return {
        'success': true,
        'data': result,
      };
    } on PlatformException catch (e) {
      return {
        'success': false,
        'errorCode': e.code,
        'errorMessage': e.message ?? 'Unknown error',
      };
    } catch (e) {
      return {
        'success': false,
        'errorCode': 'INTERNAL_ERROR',
        'errorMessage': e.toString(),
      };
    }
  }
}
