import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Brand palette — a friendly navy-and-gold scheme built around the calendar mascot's colors.
/// Primary background is always white; gold is reserved for highlights/CTAs, navy carries
/// icons/text/navigation — post-login screens lean on `primaryNavy`/`accentBlue`/`fog` for a
/// calmer, content-first feel than the auth flow's gradient branding moment.
class AppColors {
  static const primaryNavy = Color(0xFF12233A);
  static const navy = Color(0xFF1E3A5F); // "Secondary Navy"
  static const accentBlue = Color(0xFF3A5C86);
  static const gold = Color(0xFFFFC94D);
  static const cream = Color(0xFFFFFBF2);
  static const fog = Color(0xFFEEF1F5);
  static const fieldFill = fog;

  // Availability status — semantic, deliberately separate from the brand accent (gold is
  // reserved for CTAs/highlights, so "Maybe" borrows it only because that's the one semantic
  // state that's inherently gold-coded across the whole product, e.g. AvailabilityStatus.Maybe).
  static const availableGreen = Color(0xFF2FA36E);
  static const busyRed = Color(0xFFE0564B);
  static const maybeGold = gold;
  static const unknownGray = Color(0xFF9AA6B4);

  /// Top-to-bottom gradient used behind the Start screen and the header strip on auth screens.
  static const backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [cream, gold],
  );

  // Dark mode surfaces — gold takes over as the CTA/accent color here since a navy-filled
  // button would barely register against a near-navy-black background. Text/icon colors are
  // cream-tinted rather than pure white to stay warm and consistent with the brand's cream tone.
  static const darkBackground = Color(0xFF0B1420);
  static const darkSurface = Color(0xFF16263C);
  static const darkBorder = Color(0xFF25384F);
  static const darkTextPrimary = Color(0xFFF6F3EA);
  static const darkTextSecondary = Color(0xFFA7B2C2);
  static const darkFog = Color(0xFF1F3149); // dark-mode equivalent of `fog` — muted fills (icon
  // badges, chips, "well" containers) that sit a step above the card surface without the harsh
  // brightness of a light-mode-tuned gray.

  // Theme-aware helpers — most screens were written referencing the light-mode constants above
  // directly, which is exactly why they looked wrong in dark mode (a light "fog" chip glowing on
  // a near-black card, navy icons vanishing against a dark background, etc). Route new/updated
  // widgets through these instead of the raw constants so both themes stay correct automatically.
  static bool isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

  /// Card/sheet/dialog surface — was hardcoded `Colors.white` in many places.
  static Color surface(BuildContext context) => isDark(context) ? darkSurface : Colors.white;

  /// Muted fill for icon badges, chips, and "well" containers — was hardcoded `AppColors.fog`.
  static Color surfaceMuted(BuildContext context) => isDark(context) ? darkFog : fog;

  /// Primary icon/text accent — was hardcoded `AppColors.navy`/`AppColors.primaryNavy`.
  static Color iconPrimary(BuildContext context) => isDark(context) ? darkTextPrimary : navy;

  /// Hairline borders — was hardcoded `AppColors.fog` used as a border color.
  static Color hairline(BuildContext context) => isDark(context) ? darkBorder : fog;

  /// Foreground color for content drawn directly on a `FilledButton` (e.g. a loading spinner
  /// substituted for the button's label) — mirrors `filledButtonTheme.foregroundColor` in
  /// [AppTheme], which is white-on-navy in light mode but flips to navy-on-gold in dark mode.
  static Color onFilledButton(BuildContext context) => isDark(context) ? primaryNavy : Colors.white;
}

class AppTheme {
  static const _buttonRadius = 16.0;

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      primary: AppColors.navy,
      secondary: AppColors.gold,
      surface: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: Colors.white,
      textTheme: _textTheme(primaryColor: AppColors.navy),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.navy,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(color: AppColors.primaryNavy, fontSize: 18, fontWeight: FontWeight.w700),
        iconTheme: IconThemeData(color: AppColors.navy),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppColors.fog, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(color: AppColors.fog, thickness: 1, space: 1),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: AppColors.navy,
        unselectedItemColor: Color(0xFFB7C0CC),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        unselectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.navy,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_buttonRadius)),
          textStyle: GoogleFonts.manrope(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_buttonRadius)),
          side: const BorderSide(color: AppColors.navy, width: 1.5),
          textStyle: GoogleFonts.manrope(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.navy,
          textStyle: GoogleFonts.manrope(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.fieldFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        prefixIconColor: AppColors.navy.withValues(alpha: 0.55),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_buttonRadius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_buttonRadius),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_buttonRadius),
          borderSide: const BorderSide(color: AppColors.navy, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_buttonRadius),
          borderSide: BorderSide(color: colorScheme.error, width: 1.5),
        ),
        labelStyle: TextStyle(color: AppColors.navy.withValues(alpha: 0.7)),
      ),
    );
  }

  static ThemeData dark() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      brightness: Brightness.dark,
      primary: AppColors.gold,
      secondary: AppColors.gold,
      surface: AppColors.darkSurface,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.darkBackground,
      textTheme: _textTheme(primaryColor: AppColors.darkTextPrimary, secondaryColor: AppColors.darkTextSecondary),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.darkTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(color: AppColors.darkTextPrimary, fontSize: 18, fontWeight: FontWeight.w700),
        iconTheme: IconThemeData(color: AppColors.darkTextPrimary),
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.darkBorder, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.darkBorder, thickness: 1, space: 1),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.darkSurface,
        selectedItemColor: AppColors.gold,
        unselectedItemColor: AppColors.darkTextSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        unselectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.primaryNavy,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.gold,
          foregroundColor: AppColors.primaryNavy,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_buttonRadius)),
          textStyle: GoogleFonts.manrope(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkTextPrimary,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_buttonRadius)),
          side: const BorderSide(color: AppColors.darkBorder, width: 1.5),
          textStyle: GoogleFonts.manrope(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.gold,
          textStyle: GoogleFonts.manrope(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        prefixIconColor: AppColors.darkTextSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_buttonRadius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_buttonRadius),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_buttonRadius),
          borderSide: const BorderSide(color: AppColors.gold, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_buttonRadius),
          borderSide: BorderSide(color: colorScheme.error, width: 1.5),
        ),
        labelStyle: const TextStyle(color: AppColors.darkTextSecondary),
      ),
    );
  }

  static TextTheme _textTheme({required Color primaryColor, Color? secondaryColor}) {
    final base = GoogleFonts.manropeTextTheme();
    final secondary = secondaryColor ?? primaryColor.withValues(alpha: 0.7);
    return base.copyWith(
      headlineLarge: base.headlineLarge?.copyWith(color: primaryColor, fontWeight: FontWeight.w800),
      headlineMedium: base.headlineMedium?.copyWith(color: primaryColor, fontWeight: FontWeight.w800),
      headlineSmall: base.headlineSmall?.copyWith(color: primaryColor, fontWeight: FontWeight.w700),
      titleLarge: base.titleLarge?.copyWith(color: primaryColor, fontWeight: FontWeight.w700),
      titleMedium: base.titleMedium?.copyWith(color: primaryColor, fontWeight: FontWeight.w600),
      bodyLarge: base.bodyLarge?.copyWith(color: secondary),
      bodyMedium: base.bodyMedium?.copyWith(color: secondary),
    );
  }
}
