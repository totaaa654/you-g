import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Public identifier, not a secret — same trust level as the values in firebase_options.dart.
/// The backend verifies ID tokens' audience against this same Client ID regardless of which
/// platform issued the token (Android/iOS request it as `serverClientId`).
const googleWebClientId = '461001435427-0mf8tqa370o999dqs3ek1kiussllbisk.apps.googleusercontent.com';

/// Fires whenever a Google sign-in completes, on any platform — see GoogleSignInButton for why
/// this is the single place both the web and mobile flows converge.
final googleAuthenticationEventsProvider =
    StreamProvider<GoogleSignInAuthenticationEvent>((ref) => GoogleSignIn.instance.authenticationEvents);
