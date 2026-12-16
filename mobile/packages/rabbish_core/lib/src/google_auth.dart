import 'package:google_sign_in/google_sign_in.dart';

import 'config.dart';

/// Wraps Google Sign-In: returns the ID token the backend verifies. The app never sees a password.
class GoogleAuth {
  static Future<void>? _init;

  static Future<void> _ready() => _init ??= GoogleSignIn.instance.initialize(
        serverClientId: AppConfig.googleServerClientId,
        clientId: AppConfig.googleIosClientId.isEmpty ? null : AppConfig.googleIosClientId,
      );

  /// Null when the person closed the account picker.
  static Future<String?> idToken() async {
    try {
      await _ready();
      final account = await GoogleSignIn.instance.authenticate();
      return account.authentication.idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled || e.code == GoogleSignInExceptionCode.interrupted) return null;
      rethrow;
    }
  }

  /// So the next sign-in shows the account picker again.
  static Future<void> signOut() async {
    if (!AppConfig.googleReady) return;
    try {
      await _ready();
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }
}
