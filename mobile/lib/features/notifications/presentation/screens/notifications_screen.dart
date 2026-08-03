import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/entities/notification_type.dart';
import '../providers/notifications_providers.dart';
import '../widgets/notification_tile.dart';

/// Where tapping a notification should take you — falls back to the Notifications list itself
/// (a no-op) if the expected payload field is missing, rather than throwing or navigating
/// somewhere wrong for an old/malformed notification row.
///
/// `/friends` is a bottom-nav shell branch (`StatefulShellRoute.indexedStack`), which manages its
/// own root `Navigator` internally — `push`ing into it creates a second `Navigator` competing for
/// the same root key and crashes with "A GlobalKey was used multiple times". Shell branch roots
/// must be reached with `go`, same as the bottom-nav tabs themselves; only the standalone detail
/// routes below (`/groups/:id`, `/events/:id`) are safe to `push`.
void _openNotification(BuildContext context, AppNotification notification) {
  switch (notification.type) {
    case NotificationType.friendRequest:
      context.go('/friends');
    case NotificationType.groupInvite:
      final groupId = notification.groupId;
      if (groupId != null) context.push('/groups/$groupId');
    case NotificationType.scheduleUpdate:
    case NotificationType.eventReminder:
      final eventId = notification.eventId;
      final groupId = notification.groupId;
      if (eventId != null) {
        context.push('/events/$eventId');
      } else if (groupId != null) {
        context.push('/groups/$groupId');
      }
  }
}

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  static Map<String, List<AppNotification>> _grouped(List<AppNotification> notifications) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final groups = <String, List<AppNotification>>{'Today': [], 'Yesterday': [], 'Earlier': []};
    for (final n in notifications) {
      final day = DateTime(n.createdAt.year, n.createdAt.month, n.createdAt.day);
      if (day == today) {
        groups['Today']!.add(n);
      } else if (day == yesterday) {
        groups['Yesterday']!.add(n);
      } else {
        groups['Earlier']!.add(n);
      }
    }
    groups.removeWhere((_, items) => items.isEmpty);
    return groups;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: () => ref.read(notificationsListProvider.notifier).markAllAsRead(),
            child: const Text('Mark all read'),
          ),
        ],
      ),
      body: notificationsAsync.when(
        loading: () => ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            LoadingSkeleton(height: 72, borderRadius: 20),
            SizedBox(height: 12),
            LoadingSkeleton(height: 72, borderRadius: 20),
          ],
        ),
        error: (_, _) =>
            const EmptyState(icon: Icons.error_outline_rounded, title: "Couldn't load notifications"),
        data: (notifications) {
          if (notifications.isEmpty) {
            return const EmptyState(
              icon: Icons.notifications_none_rounded,
              title: "You're all caught up",
              message: 'New notifications will show up here.',
            );
          }

          final groups = _grouped(notifications);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              for (final entry in groups.entries) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(entry.key, style: Theme.of(context).textTheme.titleMedium),
                ),
                for (final notification in entry.value) ...[
                  NotificationTile(
                    notification: notification,
                    onTap: () {
                      ref.read(notificationsListProvider.notifier).markAsRead(notification.id);
                      _openNotification(context, notification);
                    },
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}
