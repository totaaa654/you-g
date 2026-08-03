import 'dart:convert';

import 'package:freezed_annotation/freezed_annotation.dart';

import 'notification_type.dart';

part 'app_notification.freezed.dart';

/// Named `AppNotification`, not `Notification` — that name collides with Dart's own
/// `dart:core` `Notification` widget-tree class.
@freezed
abstract class AppNotification with _$AppNotification {
  const AppNotification._();

  const factory AppNotification({
    required String id,
    required NotificationType type,
    required String title,
    required String body,
    /// Raw JSON payload from the backend, shape depends on [type] — e.g. `{"groupId": "..."}`
    /// for GroupInvite, `{"eventId": "...", "groupId": "..."}` for ScheduleUpdate/EventReminder,
    /// `{"friendRequestId": "..."}` for FriendRequest. Use [groupId]/[eventId]/[friendRequestId]
    /// below instead of parsing this directly.
    required String payload,
    required bool isRead,
    required DateTime createdAt,
  }) = _AppNotification;

  Map<String, dynamic> get _decodedPayload {
    try {
      return jsonDecode(payload) as Map<String, dynamic>;
    } catch (_) {
      return const {};
    }
  }

  String? get groupId => _decodedPayload['groupId'] as String?;
  String? get eventId => _decodedPayload['eventId'] as String?;
  String? get friendRequestId => _decodedPayload['friendRequestId'] as String?;
}
