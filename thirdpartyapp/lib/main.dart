import 'package:flutter/material.dart';
import 'dart:async';
import 'package:uni_links/uni_links.dart';
import 'screens/home_screen.dart';
import 'services/token_service.dart';
import 'theme/app_theme.dart';

// Global callback for handling results
void Function(Uri)? globalResultHandler;

void main() {
  runApp(const FrontendApp());
}

class FrontendApp extends StatefulWidget {
  const FrontendApp({super.key});

  @override
  State<FrontendApp> createState() => _FrontendAppState();
}

class _FrontendAppState extends State<FrontendApp> {
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription? _linkSubscription;

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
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

  void _handleDeepLink(String link) {
    final uri = Uri.parse(link);
    
    if (link.contains('gdm-result')) {
      // Pop back to home if on other screens
      navigatorKey.currentState?.popUntil((route) => route.isFirst);
      
      // Call global result handler
      globalResultHandler?.call(uri);
    } else if (link.contains('token-list')) {
      TokenService().handleTokenListResponse(uri);
    } else if (link.contains('token-selected')) {
      TokenService().handleTokenSelectionResponse(uri);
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
      title: 'Digital Signature',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const HomeScreen(),
    );
  }
}
