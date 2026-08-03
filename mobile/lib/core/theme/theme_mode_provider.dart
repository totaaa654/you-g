import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/providers/auth_controller.dart';
import '../../features/profile/domain/entities/theme_preference.dart';
import '../../features/profile/presentation/providers/profile_providers.dart';

/// Maps the user's saved ThemePreference (System/Light/Dark, persisted server-side) to Flutter's
/// own ThemeMode for MaterialApp.router. Falls back to ThemeMode.system before login — there's no
/// profile to read a preference from yet, and watching myProfileProvider unauthenticated would
/// just trigger a doomed 401 call.
final appThemeModeProvider = Provider<ThemeMode>((ref) {
  if (!isAuthenticated(ref.watch(authControllerProvider))) return ThemeMode.system;

  final preference = ref.watch(myProfileProvider.select((p) => p.valueOrNull?.settings.themePreference));
  return switch (preference) {
    ThemePreference.light => ThemeMode.light,
    ThemePreference.dark => ThemeMode.dark,
    ThemePreference.system || null => ThemeMode.system,
  };
});
