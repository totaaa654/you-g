import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:youg/features/events/domain/entities/event.dart';
import 'package:youg/features/events/domain/entities/event_status.dart';
import 'package:youg/features/events/presentation/widgets/event_tile.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

final _event = Event(
  id: '1',
  groupId: 'g1',
  createdByUserId: 'u1',
  title: 'Board Games Night',
  status: EventStatus.proposed,
  createdAt: DateTime(2026, 1, 1),
);

void main() {
  group('EventTile', () {
    testWidgets('displays the event title', (tester) async {
      await tester.pumpWidget(_wrap(EventTile(event: _event)));

      expect(find.text('Board Games Night'), findsOneWidget);
    });

    testWidgets('tapping the tile calls onTap', (tester) async {
      var tapped = false;
      await tester.pumpWidget(_wrap(EventTile(event: _event, onTap: () => tapped = true)));

      await tester.tap(find.text('Board Games Night'));
      await tester.pump();

      expect(tapped, isTrue);
    });
  });
}
