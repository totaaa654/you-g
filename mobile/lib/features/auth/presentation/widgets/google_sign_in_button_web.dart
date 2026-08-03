import 'package:flutter/widgets.dart';
import 'package:google_sign_in_web/web_only.dart' as web;

/// Google's own rendered button — on web this is the only UI allowed to trigger the sign-in
/// flow (GIS/FedCM don't support a custom "authenticate()" call from arbitrary UI, see
/// google_sign_in_web's README). The result arrives via GoogleSignIn.instance.authenticationEvents,
/// not a return value from here. Configured to sit as close to this app's own button style
/// (outlined, ~54px tall, moderately rounded — see AppTheme's OutlinedButtonThemeData) as GIS's
/// fixed set of presets allows; GIS renders its own fonts/colors regardless; full visual parity
/// with our theme isn't possible.
Widget renderWebGoogleButton() => web.renderButton(
      configuration: web.GSIButtonConfiguration(
        type: web.GSIButtonType.standard,
        theme: web.GSIButtonTheme.outline,
        size: web.GSIButtonSize.large,
        text: web.GSIButtonText.continueWith,
        shape: web.GSIButtonShape.rectangular,
        logoAlignment: web.GSIButtonLogoAlignment.center,
        minimumWidth: 320,
      ),
    );
