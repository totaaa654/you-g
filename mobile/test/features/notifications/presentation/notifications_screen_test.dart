import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:youg/features/auth/domain/entities/user_summary.dart';
import 'package:youg/features/auth/presentation/providers/auth_controller.dart';
import 'package:youg/features/notifications/domain/entities/app_notification.dart';
import 'package:youg/features/notifications/domain/entities/notification_type.dart';
import 'package:youg/features/notifications/presentation/providers/notifications_providers.dart';
import 'package:youg/features/notifications/presentation/screens/notifications_screen.dart';

import '../../auth/fakes/fake_auth_repository.dart';
import '../fakes/fake_notifications_repository.dart';

const _me = UserSummary(id: 'me', username: 'me', displayName: 'Me', friendCode: 'YG-000000');

AppNotification _notification({
  required String id,
  required NotificationType type,
  required String payload,
  String title = 'Title',
}) =>
    AppNotification(
      id: id,
      type: type,
      title: title,
      body: 'Body',
      payload: payload,
      isRead: false,
      createdAt: DateTime(2026, 1, 1, 9),
    );

/// Mirrors the real app_router.dart's shell structure for the one branch these tests care about
/// (`/friends`) - a bare `GoRoute` wouldn't reproduce the actual bug this guards against: pushing
/// (rather than going) into a `StatefulShellRoute` branch crashes with "A GlobalKey was used
/// multiple times", which a plain route can't catch since it has no shell Navigator to collide with.
Widget _wrap(FakeNotificationsRepository notificationsRepo, FakeAuthRepository authRepo) {
  final router = GoRouter(
    initialLocation: '/notifications',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => shell,
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/friends', builder: (context, state) => const Scaffold(body: Text('Friends Screen')))],
          ),
        ],
      ),
      GoRoute(path: '/notifications', builder: (context, state) => const NotificationsScreen()),
      GoRoute(
        path: '/groups/:id',
        builder: (context, state) => Scaffold(body: Text('Group ${state.pathParameters['id']}')),
      ),
      GoRoute(
        path: '/events/:id',
        builder: (context, state) => Scaffold(body: Text('Event ${state.pathParameters['id']}')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      notificationsRepositoryProvider.overrideWithValue(notificationsRepo),
      authControllerProvider.overrideWith((ref) => AuthController(authRepo)),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  group('NotificationsScreen tap-to-navigate', () {
    // Regression coverage for the real crash fixed earlier this session: tapping a FriendRequest
    // notification used `context.push('/friends')`, which crashed with "A GlobalKey was used
    // multiple times" because /friends is a bottom-nav shell branch, not a standalone route.
    testWidgets('tapping a FriendRequest notification navigates to Friends without crashing', (tester) async {
      final notificationsRepo = FakeNotificationsRepository()
        ..notifications = [
          _notification(id: 'n1', type: NotificationType.friendRequest, payload: '{"friendRequestId":"r1"}', title: 'New friend request'),
        ];

      await tester.pumpWidget(_wrap(notificationsRepo, FakeAuthRepository()..restoredUser = _me));
      await tester.pumpAndSettle();

      await tester.tap(find.text('New friend request'));
      await tester.pumpAndSettle();

      expect(find.text('Friends Screen'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping a GroupInvite notification navigates to that group', (tester) async {
      final notificationsRepo = FakeNotificationsRepository()
        ..notifications = [
          _notification(id: 'n1', type: NotificationType.groupInvite, payload: '{"groupId":"g42"}', title: 'New join request'),
        ];

      await tester.pumpWidget(_wrap(notificationsRepo, FakeAuthRepository()..restoredUser = _me));
      await tester.pumpAndSettle();

      await tester.tap(find.text('New join request'));
      await tester.pumpAndSettle();

      expect(find.text('Group g42'), findsOneWidget);
    });

    testWidgets('tapping a ScheduleUpdate notification navigates to that event', (tester) async {
      final notificationsRepo = FakeNotificationsRepository()
        ..notifications = [
          _notification(id: 'n1', type: NotificationType.scheduleUpdate, payload: '{"eventId":"e7","groupId":"g42"}', title: 'Event confirmed'),
        ];

      await tester.pumpWidget(_wrap(notificationsRepo, FakeAuthRepository()..restoredUser = _me));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Event confirmed'));
      await tester.pumpAndSettle();

      expect(find.text('Event e7'), findsOneWidget);
    });

    testWidgets('tapping a notification also marks it as read', (tester) async {
      final notificationsRepo = FakeNotificationsRepository()
        ..notifications = [
          _notification(id: 'n1', type: NotificationType.groupInvite, payload: '{"groupId":"g42"}', title: 'New join request'),
        ];

      await tester.pumpWidget(_wrap(notificationsRepo, FakeAuthRepository()..restoredUser = _me));
      await tester.pumpAndSettle();

      await tester.tap(find.text('New join request'));
      await tester.pumpAndSettle();

      expect(notificationsRepo.markedAsRead, ['n1']);
    });
  });
}
