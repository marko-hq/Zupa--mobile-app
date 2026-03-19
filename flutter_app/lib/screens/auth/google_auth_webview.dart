import 'package:google_sign_in/google_sign_in.dart';

import '../../core/constants.dart';

/// Triggers the native Google Sign-In flow and returns the server auth code
/// that should be forwarded to POST /auth/google/callback.
///
/// Returns `null` if the user cancels or sign-in fails.
/// Throws a [String] error message on unexpected failures.
Future<String?> signInWithGoogle() async {
  final googleSignIn = GoogleSignIn(
    serverClientId: kGoogleWebClientId,
    scopes: ['email', 'profile'],
    forceCodeForRefreshToken: true,
  );

  // Sign out first to force the account-picker every time.
  await googleSignIn.signOut();

  final account = await googleSignIn.signIn();
  if (account == null) return null; // user cancelled

  final serverAuthCode = account.serverAuthCode;
  if (serverAuthCode == null) {
    throw 'Google sign-in did not return a server auth code. '
        'Make sure kGoogleWebClientId is set to your Web client ID '
        'from Google Cloud Console.';
  }

  return serverAuthCode;
}
