import 'dart:convert';
import 'dart:async';
import 'package:url_launcher/url_launcher.dart';
import '../models/usb_token.dart';
import 'log_service.dart';

class TokenService {
  static final TokenService _instance = TokenService._internal();
  factory TokenService() => _instance;
  TokenService._internal();

  final _tokenResponseController = StreamController<TokenResponse>.broadcast();
  Stream<TokenResponse> get tokenResponseStream => _tokenResponseController.stream;

  UsbToken? _selectedToken;
  UsbToken? get selectedToken => _selectedToken;

  // Query available tokens from GDM
  static Future<bool> queryTokens() async {
    LogService().info('🔍 Requesting token list from GDM...');
    
    final requestId = DateTime.now().millisecondsSinceEpoch.toString();
    final callback = Uri.encodeComponent('frontendapp://token-list');

    final uri = Uri.parse(
      'gdm://v1/listTokens'
      '?requestId=$requestId'
      '&callback=$callback',
    );

    LogService().debug('Request ID: $requestId');
    LogService().debug('Callback: frontendapp://token-list');

    if (await canLaunchUrl(uri)) {
      LogService().info('✅ Opening GDM app...');
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      LogService().error('❌ Cannot launch GDM URL');
      return false;
    }
  }

  // Select a token
  static Future<bool> selectToken(String tokenId) async {
    LogService().info('🎯 Selecting token: $tokenId');
    
    final requestId = DateTime.now().millisecondsSinceEpoch.toString();
    final callback = Uri.encodeComponent('frontendapp://token-selected');

    final uri = Uri.parse(
      'gdm://v1/selectToken'
      '?requestId=$requestId'
      '&callback=$callback'
      '&tokenId=$tokenId',
    );

    LogService().debug('Request ID: $requestId');
    LogService().debug('Token ID: $tokenId');

    if (await canLaunchUrl(uri)) {
      LogService().info('✅ Opening GDM app for token selection...');
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      LogService().error('❌ Cannot launch GDM URL');
      return false;
    }
  }

  // Handle token list response
  void handleTokenListResponse(Uri uri) {
    LogService().info('📨 Received token list response from GDM');
    
    final status = uri.queryParameters['status'];
    final tokensJson = uri.queryParameters['tokens'];

    LogService().debug('Status: $status');

    if (status == 'ok' && tokensJson != null) {
      try {
        final decoded = Uri.decodeComponent(tokensJson);
        final List<dynamic> tokenList = jsonDecode(decoded);
        final tokens = tokenList.map((json) => UsbToken.fromJson(json)).toList();
        
        LogService().success('✅ Found ${tokens.length} token(s)');
        for (var token in tokens) {
          LogService().info('  📇 ${token.name} - SN: ${token.serialNumber}');
        }
        
        _tokenResponseController.add(TokenResponse(
          type: TokenResponseType.list,
          tokens: tokens,
        ));
      } catch (e) {
        LogService().error('❌ Failed to parse tokens: $e');
        _tokenResponseController.add(TokenResponse(
          type: TokenResponseType.error,
          error: 'Failed to parse tokens: $e',
        ));
      }
    } else {
      final errorMsg = uri.queryParameters['errorMsg'] ?? 'Unknown error';
      LogService().error('❌ Token list error: $errorMsg');
      _tokenResponseController.add(TokenResponse(
        type: TokenResponseType.error,
        error: errorMsg,
      ));
    }
  }

  // Handle token selection response
  void handleTokenSelectionResponse(Uri uri) {
    LogService().info('📨 Received token selection response from GDM');
    
    final status = uri.queryParameters['status'];
    final selectedTokenJson = uri.queryParameters['selectedToken'];

    LogService().debug('Status: $status');

    if (status == 'ok') {
      if (selectedTokenJson != null) {
        try {
          final decoded = Uri.decodeComponent(selectedTokenJson);
          final json = jsonDecode(decoded);
          _selectedToken = UsbToken.fromJson(json);
          
          LogService().success('✅ Token selected successfully!');
          LogService().info('  📇 Name: ${_selectedToken!.name}');
          LogService().info('  🏭 Manufacturer: ${_selectedToken!.manufacturer}');
          LogService().info('  🔢 Serial: ${_selectedToken!.serialNumber}');
          LogService().info('  🔌 Connection: ${_selectedToken!.connectionType}');
          
          _tokenResponseController.add(TokenResponse(
            type: TokenResponseType.selected,
            selectedToken: _selectedToken,
          ));
        } catch (e) {
          LogService().error('❌ Failed to parse selected token: $e');
          _tokenResponseController.add(TokenResponse(
            type: TokenResponseType.error,
            error: 'Failed to parse selected token: $e',
          ));
        }
      } else {
        LogService().warning('⚠️ Token selected but no token data received');
        _tokenResponseController.add(TokenResponse(
          type: TokenResponseType.selected,
        ));
      }
    } else {
      final errorMsg = uri.queryParameters['errorMsg'] ?? 'Failed to select token';
      LogService().error('❌ Token selection error: $errorMsg');
      _tokenResponseController.add(TokenResponse(
        type: TokenResponseType.error,
        error: errorMsg,
      ));
    }
  }

  void dispose() {
    _tokenResponseController.close();
  }
}

enum TokenResponseType { list, selected, error }

class TokenResponse {
  final TokenResponseType type;
  final List<UsbToken>? tokens;
  final UsbToken? selectedToken;
  final String? error;

  TokenResponse({
    required this.type,
    this.tokens,
    this.selectedToken,
    this.error,
  });
}
