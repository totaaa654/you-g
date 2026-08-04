import 'package:flutter_test/flutter_test.dart';
import 'package:youg/features/notifications/domain/entities/app_notification.dart';
import 'package:youg/features/notifications/domain/entities/notification_type.dart';

AppNotification _notification({required String payload, NotificationType type = NotificationType.groupInvite}) {
  return AppNotification(
    id: 'n1',
    type: type,
    title: 'Title',
    body: 'Body',
    payload: payload,
    isRead: false,
    createdAt: DateTime(2026, 1, 1),
  );
}

void main() {
  group('AppNotification payload getters', () {
    // Regression test: the DTO->entity mapping used to drop `payload` entirely, so these getters
    // always returned null even though the backend always sent the data — notification taps had
    // nowhere to navigate to as a result.
    test('groupId is parsed from a GroupInvite-shaped payload', () {
      final notification = _notification(payload: '{"groupId":"grp-1"}');

      expect(notification.groupId, 'grp-1');
      expect(notification.eventId, isNull);
      expect(notification.friendRequestId, isNull);
    });

    test('eventId and groupId are both parsed from a ScheduleUpdate-shaped payload', () {
      final notification = _notification(payload: '{"eventId":"evt-1","groupId":"grp-1"}');

      expect(notification.eventId, 'evt-1');
      expect(notification.groupId, 'grp-1');
    });

    test('friendRequestId is parsed from a FriendRequest-shaped payload', () {
      final notification = _notification(payload: '{"friendRequestId":"req-1"}', type: NotificationType.friendRequest);

      expect(notification.friendRequestId, 'req-1');
    });

    test('malformed JSON payload falls back to all-null instead of throwing', () {
      final notification = _notification(payload: 'not json');

      expect(notification.groupId, isNull);
      expect(notification.eventId, isNull);
      expect(notification.friendRequestId, isNull);
    });

    test('empty payload object yields all-null getters', () {
      final notification = _notification(payload: '{}');

      expect(notification.groupId, isNull);
      expect(notification.eventId, isNull);
      expect(notification.friendRequestId, isNull);
    });
  });
}
