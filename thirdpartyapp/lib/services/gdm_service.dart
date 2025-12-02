import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';

class GDMService {
  static Future<bool> openGDM({
    required String operation,
    required List<int> dataBytes,
    bool requireConfirmation = false,
  }) async {
    final requestId = DateTime.now().millisecondsSinceEpoch.toString();
    final callback = Uri.encodeComponent('frontendapp://gdm-result');
    final data = Uri.encodeComponent(base64Encode(dataBytes));

    // Build URL with optional confirmation parameter
    var urlString = 'gdm://v1/perform'
        '?op=$operation'
        '&requestId=$requestId'
        '&callback=$callback'
        '&data=$data';

    if (requireConfirmation) {
      urlString += '&confirm=true';
    }

    final uri = Uri.parse(urlString);

    if (await canLaunchUrl(uri)) {
      // Use mode that doesn't bring GDM to foreground
      return await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    } else {
      return false;
    }
  }

  static Future<bool> getCertificates({String? pin}) async {
    final requestId = DateTime.now().millisecondsSinceEpoch.toString();
    final callback = Uri.encodeComponent('frontendapp://gdm-result');

    var urlString = 'gdm://v1/getCertificates'
        '?requestId=$requestId'
        '&callback=$callback';

    // Add PIN if provided
    if (pin != null && pin.isNotEmpty) {
      final encodedPin = Uri.encodeComponent(pin);
      urlString += '&pin=$encodedPin';
    }

    final uri = Uri.parse(urlString);

    if (await canLaunchUrl(uri)) {
      return await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    } else {
      return false;
    }
  }

  static Future<bool> verifyPIN(String pin) async {
    final requestId = DateTime.now().millisecondsSinceEpoch.toString();
    final callback = Uri.encodeComponent('frontendapp://gdm-result');
    final encodedPin = Uri.encodeComponent(pin);

    final urlString = 'gdm://v1/verifyPIN'
        '?requestId=$requestId'
        '&callback=$callback'
        '&pin=$encodedPin';

    final uri = Uri.parse(urlString);

    if (await canLaunchUrl(uri)) {
      return await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    } else {
      return false;
    }
  }

  static Future<bool> getTokenStructure({required String pin}) async {
    final requestId = DateTime.now().millisecondsSinceEpoch.toString();
    final callback = Uri.encodeComponent('frontendapp://gdm-result');
    final encodedPin = Uri.encodeComponent(pin);

    final urlString = 'gdm://v1/getTokenStructure'
        '?requestId=$requestId'
        '&callback=$callback'
        '&pin=$encodedPin';

    final uri = Uri.parse(urlString);

    if (await canLaunchUrl(uri)) {
      return await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    } else {
      return false;
    }
  }
}
