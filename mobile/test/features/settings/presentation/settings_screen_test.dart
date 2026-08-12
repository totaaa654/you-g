import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:youg/features/auth/domain/entities/user_summary.dart';
import 'package:youg/features/auth/presentation/providers/auth_controller.dart';
import 'package:youg/features/profile/domain/entities/profile.dart';
import 'package:youg/features/profile/domain/entities/settings.dart';
import 'package:youg/features/profile/domain/entities/theme_preference.dart';
import 'package:youg/features/profile/presentation/providers/profile_providers.dart';
import 'package:youg/features/settings/presentation/screens/settings_screen.dart';

import '../../auth/fakes/fake_auth_repository.dart';
import '../../profile/fakes/fake_profile_repository.dart';

const _me = UserSummary(id: 'me', username: 'me', displayName: 'Me', friendCode: 'YG-000000');

Profile _profile({bool notifyOnFriendRequest = true}) => Profile(
      id: 'me',
      email: 'maya@example.com',
      username: 'mayag',
      displayName: 'Maya',
      timeZoneId: 'UTC',
      friendCode: 'YG-000000',
      createdAt: DateTime(2026, 1, 1),
      settings: Settings(
        themePreference: ThemePreference.system,
        isSearchable: true,
        notifyOnFriendRequest: notifyOnFriendRequest,
        notifyOnGroupInvite: true,
        notifyOnEventReminder: true,
        notifyOnScheduleUpdate: true,
      ),
    );

(Widget, FakeProfileRepository, FakeAuthRepository) _wrap() {
  final profileRepo = FakeProfileRepository()..profile = _profile();
  final authRepo = FakeAuthRepository()..restoredUser = _me;
  final widget = ProviderScope(
    overrides: [
      profileRepositoryProvider.overrideWithValue(profileRepo),
      authControllerProvider.overrideWith((ref) => AuthController(authRepo)),
    ],
    child: const MaterialApp(home: SettingsScreen()),
  );
  return (widget, profileRepo, authRepo);
}

void main() {
  group('SettingsScreen', () {
    // The full settings list (Appearance + 4 notification switches + Privacy + Calendar +
    // Account sections) is taller than flutter_test's default 600px surface, which would leave
    // "Log out"/"Delete account" unbuilt (off-screen slivers aren't in the tree until scrolled
    // to) - a real device just scrolls, so this gives the test the same full-list visibility.
    setUp(() {
      final binding = TestWidgetsFlutterBinding.ensureInitialized();
      binding.platformDispatcher.views.first.physicalSize = const Size(800, 1800);
      binding.platformDispatcher.views.first.devicePixelRatio = 1.0;
      addTearDown(binding.platformDispatcher.views.first.resetPhysicalSize);
      addTearDown(binding.platformDispatcher.views.first.resetDevicePixelRatio);
    });

    testWidgets('toggling a notification switch persists only that field flipped', (tester) async {
      final (widget, profileRepo, _) = _wrap();
      await tester.pumpWidget(widget);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(SwitchListTile, 'Friend requests'));
      await tester.pumpAndSettle();

      expect(profileRepo.updatedSettings, hasLength(1));
      final saved = profileRepo.updatedSettings.single;
      expect(saved.notifyOnFriendRequest, isFalse);
      expect(saved.notifyOnGroupInvite, isTrue);
      expect(saved.notifyOnEventReminder, isTrue);
      expect(saved.notifyOnScheduleUpdate, isTrue);
    });

    testWidgets('the calendar sync switch is disabled', (tester) async {
      final (widget, _, _) = _wrap();
      await tester.pumpWidget(widget);
      await tester.pumpAndSettle();

      final tile = tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, 'Sync with external calendar'));
      expect(tile.onChanged, isNull);
    });

    testWidgets('tapping Blocked users shows a coming-soon message, not a real screen', (tester) async {
      final (widget, _, _) = _wrap();
      await tester.pumpWidget(widget);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Blocked users'));
      await tester.pumpAndSettle();

      expect(find.text('Managing blocked users is coming soon.'), findsOneWidget);
    });

    testWidgets('tapping Log out calls the auth controller logout', (tester) async {
      final (widget, _, authRepo) = _wrap();
      await tester.pumpWidget(widget);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();

      expect(authRepo.logoutCalled, isTrue);
    });

    testWidgets('deleting the account requires confirmation - cancel does nothing', (tester) async {
      final (widget, profileRepo, authRepo) = _wrap();
      await tester.pumpWidget(widget);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete account'));
      await tester.pumpAndSettle();
      expect(find.text('Delete account?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(profileRepo.deleteAccountCalled, isFalse);
      expect(authRepo.logoutCalled, isFalse);
    });

    testWidgets('deleting the account and confirming calls deleteMyAccount then logs out', (tester) async {
      final (widget, profileRepo, authRepo) = _wrap();
      await tester.pumpWidget(widget);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete account'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(profileRepo.deleteAccountCalled, isTrue);
      expect(authRepo.logoutCalled, isTrue);
    });
  });
}
