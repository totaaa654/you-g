import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:youg/features/auth/domain/entities/user_summary.dart';
import 'package:youg/features/auth/presentation/providers/auth_controller.dart';
import 'package:youg/features/profile/domain/entities/profile.dart';
import 'package:youg/features/profile/domain/entities/settings.dart';
import 'package:youg/features/profile/domain/entities/theme_preference.dart';
import 'package:youg/features/profile/presentation/providers/profile_providers.dart';
import 'package:youg/features/profile/presentation/widgets/edit_profile_sheet.dart';

import '../../auth/fakes/fake_auth_repository.dart';
import '../fakes/fake_profile_repository.dart';

const _me = UserSummary(id: 'me', username: 'me', displayName: 'Me', friendCode: 'YG-000000');

final _settings = Settings(
  themePreference: ThemePreference.system,
  isSearchable: true,
  notifyOnFriendRequest: true,
  notifyOnGroupInvite: true,
  notifyOnEventReminder: true,
  notifyOnScheduleUpdate: true,
);

Profile _profile({String displayName = 'Maya', String? bio}) => Profile(
      id: 'me',
      email: 'maya@example.com',
      username: 'mayag',
      displayName: displayName,
      bio: bio,
      timeZoneId: 'UTC',
      friendCode: 'YG-000000',
      createdAt: DateTime(2026, 1, 1),
      settings: _settings,
    );

Widget _wrap(FakeProfileRepository profileRepo, {bool openAsModalSheet = false}) {
  final scope = ProviderScope(
    overrides: [
      profileRepositoryProvider.overrideWithValue(profileRepo),
      authControllerProvider.overrideWith((ref) => AuthController(FakeAuthRepository()..restoredUser = _me)),
    ],
    child: MaterialApp(
      home: openAsModalSheet
          ? Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => showModalBottomSheet(
                      context: context,
                      builder: (context) => EditProfileSheet(profile: profileRepo.profile),
                    ),
                    child: const Text('Open'),
                  ),
                ),
              ),
            )
          : Scaffold(body: EditProfileSheet(profile: profileRepo.profile)),
    ),
  );
  return scope;
}

void main() {
  group('EditProfileSheet', () {
    // The sheet's content (avatar + camera badge + two text fields + Save button) is taller
    // than flutter_test's default 600px surface, which both overflows the layout and throws off
    // tap hit-testing for anything below the fold - a real device has plenty of room, so this
    // just gives the test the same headroom instead of exercising an artificial overflow.
    setUp(() {
      final binding = TestWidgetsFlutterBinding.ensureInitialized();
      binding.platformDispatcher.views.first.physicalSize = const Size(800, 1400);
      binding.platformDispatcher.views.first.devicePixelRatio = 1.0;
      addTearDown(binding.platformDispatcher.views.first.resetPhysicalSize);
      addTearDown(binding.platformDispatcher.views.first.resetDevicePixelRatio);
    });

    testWidgets('pre-fills the display name and bio fields from the given profile', (tester) async {
      final repo = FakeProfileRepository()..profile = _profile(displayName: 'Maya', bio: 'Hello there');

      await tester.pumpWidget(_wrap(repo));
      await tester.pump();

      expect(find.text('Maya'), findsOneWidget);
      expect(find.text('Hello there'), findsOneWidget);
    });

    testWidgets('editing the display name and tapping Save calls updateProfile with the trimmed value', (tester) async {
      final repo = FakeProfileRepository()..profile = _profile();

      await tester.pumpWidget(_wrap(repo, openAsModalSheet: true));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.widgetWithText(TextField, 'Display name'), '  Maya Updated  ');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(repo.updatedDisplayNames, ['Maya Updated']);
    });

    testWidgets('a successful save closes the sheet', (tester) async {
      final repo = FakeProfileRepository()..profile = _profile();

      await tester.pumpWidget(_wrap(repo, openAsModalSheet: true));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfileSheet), findsOneWidget);

      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.byType(EditProfileSheet), findsNothing);
    });

    testWidgets('a failed save keeps the sheet open and shows an error snackbar', (tester) async {
      final repo = FakeProfileRepository()
        ..profile = _profile()
        ..throwOnUpdate = true;

      await tester.pumpWidget(_wrap(repo, openAsModalSheet: true));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.byType(EditProfileSheet), findsOneWidget);
      expect(find.text("Couldn't save your changes."), findsOneWidget);
    });

    testWidgets('choosing a built-in avatar calls selectBuiltInAvatar with its name', (tester) async {
      final repo = FakeProfileRepository()..profile = _profile();

      await tester.pumpWidget(_wrap(repo));
      await tester.pump();

      await tester.tap(find.byType(GestureDetector).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose an avatar'));
      await tester.pumpAndSettle();

      // Scoped to the grid specifically - with two cascading modal sheets in the tree, a bare
      // "first GestureDetector" is no longer reliably the avatar tile (the modal route machinery
      // itself adds others), so this targets only the ones the avatar grid actually renders.
      final avatarTile = find.descendant(of: find.byType(GridView), matching: find.byType(GestureDetector)).first;
      await tester.tap(avatarTile);
      await tester.pumpAndSettle();

      expect(repo.selectedBuiltInAvatars, ['Avatar_1']);
    });
  });
}
