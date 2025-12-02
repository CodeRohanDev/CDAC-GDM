import 'dart:convert';
import '../models/operation_request.dart';

class URLHandlerService {
  static OperationRequest? parseRequest(String url) {
    try {
      final uri = Uri.parse(url);
      
      if (uri.scheme != 'gdm' || uri.host != 'v1' || uri.path != '/perform') {
        return null;
      }

      final params = uri.queryParameters;
      final op = params['op'];
      final requestId = params['requestId'];
      final callback = params['callback'];
      final data = params['data'];

      if (op == null || requestId == null || callback == null || data == null) {
        return null;
      }

      return OperationRequest(
        operation: op,
        requestId: requestId,
        callback: callback,
        data: data,
        meta: params['meta'],
        partnerId: params['partnerId'],
      );
    } catch (e) {
      return null;
    }
  }

  static String buildCallbackUrl({
    required String callback,
    required String requestId,
    required String status,
    String? resultData,
    String? errorCode,
    String? errorMsg,
  }) {
    final params = <String, String>{
      'status': status,
      'requestId': requestId,
    };

    if (resultData != null) {
      params['resultData'] = resultData;
      params['gdmVersion'] = '1.0.0';
    }

    if (errorCode != null) {
      params['errorCode'] = errorCode;
    }

    if (errorMsg != null) {
      params['errorMsg'] = errorMsg;
    }

    final uri = Uri.parse(callback);
    final newUri = uri.replace(queryParameters: params);
    return newUri.toString();
  }
}
