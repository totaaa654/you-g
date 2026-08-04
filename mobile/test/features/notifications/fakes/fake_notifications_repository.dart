import 'package:youg/features/notifications/domain/entities/app_notification.dart';
import 'package:youg/features/notifications/domain/repositories/notifications_repository.dart';

/// Hand-written fake, mirroring the auth feature's fake-over-mock convention
/// (test/features/auth/fakes/fake_auth_repository.dart).
class FakeNotificationsRepository implements NotificationsRepository {
  List<AppNotification> notifications = [];
  final List<String> markedAsRead = [];

  @override
  Future<List<AppNotification>> getNotifications() async => notifications;

  @override
  Future<void> markAsRead(String id) async {
    markedAsRead.add(id);
  }

  @override
  Future<void> markAllAsRead() async {}

  @override
  Future<void> registerDeviceToken(String token, String platform) async {}

  @override
  Future<void> unregisterDeviceToken(String token) async {}
}
