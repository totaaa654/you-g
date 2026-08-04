import 'package:flutter_test/flutter_test.dart';
import 'package:youg/core/push/push_notification_service.dart';

void main() {
  group('routeForPushData', () {
    test('eventId payload pushes the event detail route', () {
      final route = routeForPushData({'eventId': 'evt-1', 'groupId': 'grp-1'});

      expect(route, isNotNull);
      expect(route!.path, '/events/evt-1');
      expect(route.mode, PushNavigationMode.push);
    });

    test('groupId-only payload pushes the group detail route', () {
      final route = routeForPushData({'groupId': 'grp-1'});

      expect(route, isNotNull);
      expect(route!.path, '/groups/grp-1');
      expect(route.mode, PushNavigationMode.push);
    });

    test('friendRequestId payload goes (not pushes) to the Friends shell tab', () {
      // Regression test: /friends is a bottom-nav shell branch — GoRouter.push into it crashes
      // with "A GlobalKey was used multiple times" since the shell manages its own root Navigator.
      // This must always resolve to `go`, never `push`.
      final route = routeForPushData({'friendRequestId': 'req-1'});

      expect(route, isNotNull);
      expect(route!.path, '/friends');
      expect(route.mode, PushNavigationMode.go);
    });

    test('eventId takes priority over groupId when both are present', () {
      final route = routeForPushData({'eventId': 'evt-1', 'groupId': 'grp-1', 'friendRequestId': 'req-1'});

      expect(route!.path, '/events/evt-1');
    });

    test('unknown payload shape returns null instead of guessing', () {
      final route = routeForPushData({'somethingElse': 'value'});

      expect(route, isNull);
    });

    test('empty payload returns null', () {
      final route = routeForPushData({});

      expect(route, isNull);
    });
  });
}
