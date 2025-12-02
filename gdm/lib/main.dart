import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:uni_links/uni_links.dart';
import 'screens/home_screen.dart';
import 'screens/operation_confirm_screen.dart';
import 'services/url_handler_service.dart';
import 'models/operation_request.dart';

void main() {
  runApp(const GDMApp());
}

class GDMApp extends StatefulWidget {
  const GDMApp({super.key});

  @override
  State<GDMApp> createState() => _GDMAppState();
}

class _GDMAppState extends State<GDMApp> {
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription? _linkSubscription;
  static const platform = MethodChannel('com.example.gdm/url');

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
    _initNativeUrlHandler();
  }

  Future<void> _initDeepLinks() async {
    try {
      final initialLink = await getInitialLink();
      if (initialLink != null) {
        _handleDeepLink(initialLink);
      }
    } catch (e) {
      debugPrint('Error getting initial link: $e');
    }

    _linkSubscription = linkStream.listen((String? link) {
      if (link != null) {
        _handleDeepLink(link);
      }
    });
  }

  // Handle URLs that require confirmation (sent from native)
  void _initNativeUrlHandler() {
    platform.setMethodCallHandler((call) async {
      if (call.method == 'handleURL') {
        final args = call.arguments as Map;
        final request = OperationRequest(
          operation: args['operation'],
          requestId: args['requestId'],
          callback: args['callback'],
          data: args['data'],
        );
        
        navigatorKey.currentState?.push(
          MaterialPageRoute(
            builder: (context) => OperationConfirmScreen(request: request),
          ),
        );
      } else if (call.method == 'displaySecretCode') {
        // Display secret code for WebSocket pairing
        final args = call.arguments as Map;
        final secretCode = args['secretCode'] as String;
        final appId = args['appId'] as String;
        
        _showSecretCodeDialog(secretCode, appId);
      } else if (call.method == 'clientAuthenticated') {
        // Client successfully authenticated
        final args = call.arguments as Map;
        final appId = args['appId'] as String;
        final securityMode = args['securityMode'] as int;
        
        _showClientAuthenticatedSnackbar(appId, securityMode);
      }
    });
  }
  
  void _showSecretCodeDialog(String secretCode, String appId) {
    showDialog(
      context: navigatorKey.currentContext!,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.security, color: Colors.blue),
            SizedBox(width: 8),
            Text('Client Pairing'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'A client is trying to connect to GDM.',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            const Text(
              'Enter this code in the client application:',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Center(
                child: Text(
                  secretCode,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 8,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'App ID: ${appId.substring(0, 8)}...',
              style: const TextStyle(fontSize: 10, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Dismiss'),
          ),
        ],
      ),
    );
  }
  
  void _showClientAuthenticatedSnackbar(String appId, int securityMode) {
    final messenger = ScaffoldMessenger.of(navigatorKey.currentContext!);
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Client authenticated (Mode $securityMode)',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _handleDeepLink(String link) {
    final request = URLHandlerService.parseRequest(link);
    if (request != null) {
      navigatorKey.currentState?.push(
        MaterialPageRoute(
          builder: (context) => OperationConfirmScreen(request: request),
        ),
      );
    }
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'GDM',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
