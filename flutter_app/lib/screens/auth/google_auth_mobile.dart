import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/constants.dart';
import '../../services/api_service.dart';

/// Opens a full-screen WebView with the backend's Google OAuth URL.
/// Intercepts the redirect to `zupapost.ai/auth/callback?code=...`
/// and returns the authorization code.
///
/// Returns `null` if the user dismisses the sheet.
Future<String?> signInWithGoogle(BuildContext context) async {
  final api = ApiService();
  final authUrl = await api.getGoogleAuthUrl();

  if (!context.mounted) return null;

  return Navigator.of(context).push<String>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _GoogleAuthWebViewPage(authUrl: authUrl),
    ),
  );
}

class _GoogleAuthWebViewPage extends StatefulWidget {
  final String authUrl;
  const _GoogleAuthWebViewPage({required this.authUrl});

  @override
  State<_GoogleAuthWebViewPage> createState() => _GoogleAuthWebViewPageState();
}

class _GoogleAuthWebViewPageState extends State<_GoogleAuthWebViewPage> {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _codeExtracted = false;

  void _tryExtractCode(String url) {
    if (_codeExtracted) return;
    final uri = Uri.tryParse(url);
    if (uri != null &&
        uri.host.contains('zupapost.ai') &&
        uri.path.contains('/auth/callback')) {
      final code = uri.queryParameters['code'];
      if (code != null && mounted) {
        _codeExtracted = true;
        Navigator.of(context).pop(code);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      // Use a standard Chrome user agent — Google blocks embedded WebViews
      // (403 disallowed_useragent) because the default UA contains "wv".
      ..setUserAgent(
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36',
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri != null &&
                uri.host.contains('zupapost.ai') &&
                uri.path.contains('/auth/callback')) {
              final code = uri.queryParameters['code'];
              if (code != null && mounted && !_codeExtracted) {
                _codeExtracted = true;
                Navigator.of(context).pop(code);
              }
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          onPageStarted: (url) => _tryExtractCode(url),
          onPageFinished: (url) {
            _tryExtractCode(url);
            if (mounted) setState(() => _isLoading = false);
          },
          onUrlChange: (change) {
            if (change.url != null) _tryExtractCode(change.url!);
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.authUrl));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundDark,
      appBar: AppBar(
        backgroundColor: kCardDark,
        title: const Text('Sign in with Google'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
                child: CircularProgressIndicator(color: kPrimaryColor)),
        ],
      ),
    );
  }
}
