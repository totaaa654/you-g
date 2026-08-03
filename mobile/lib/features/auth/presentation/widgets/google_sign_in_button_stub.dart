import 'package:flutter/widgets.dart';

/// Non-web platforms never call this — see google_sign_in_button.dart's conditional import.
Widget renderWebGoogleButton() => const SizedBox.shrink();
