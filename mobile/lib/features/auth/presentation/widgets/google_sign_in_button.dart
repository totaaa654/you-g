import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/widgets/social_login_button.dart';
import 'google_sign_in_button_stub.dart' if (dart.library.js_interop) 'google_sign_in_button_web.dart' as web_button;

/// On web, only Google's own button (rendered via GIS) is allowed to start the sign-in flow —
/// the result is delivered later via GoogleSignIn.instance.authenticationEvents, listened to
/// once, globally, in main.dart. On mobile, our themed button starts the native flow directly
/// (which also publishes to that same stream on success), so the same listener handles both.
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({super.key});

  Future<void> _signIn(BuildContext context) async {
    try {
      await GoogleSignIn.instance.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return;
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Google sign-in failed.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      // GIS renders its button at a fixed intrinsic size (see the `minimumWidth` set in
      // google_sign_in_button_web.dart) rather than stretching to fill the parent the way our
      // own buttons do, so this centers it instead of forcing a mismatched full-width box.
      return SizedBox(height: 44, child: Center(child: web_button.renderWebGoogleButton()));
    }

    return SocialLoginButton(
      label: 'Continue with Google',
      logoAssetPath: 'assets/images/google_logo.png',
      fallbackInitial: 'G',
      fallbackColor: const Color(0xFF4285F4),
      onPressed: () => _signIn(context),
    );
  }
}
