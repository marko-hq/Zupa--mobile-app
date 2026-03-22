import 'package:flutter/material.dart';

/// Web implementation: Google OAuth is not supported on web (localhost)
/// because the OAuth callback redirects to zupapost.ai (cross-origin).
/// On mobile, the WebView intercepts the redirect before it navigates.
Future<String?> signInWithGoogle(BuildContext context) async {
  throw 'Google sign-in is only available on the mobile app. '
      'Please use email and password to log in on web.';
}
