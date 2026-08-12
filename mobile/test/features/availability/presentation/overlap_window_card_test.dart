import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:youg/core/models/time_slot.dart';
import 'package:youg/features/availability/domain/entities/merged_overlap_window.dart';
import 'package:youg/features/availability/presentation/widgets/overlap_window_card.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

MergedOverlapWindow _window({int availableCount = 2, int totalMembers = 4}) => MergedOverlapWindow(
      date: DateTime(2026, 1, 5),
      startTime: const TimeSlot(14 * 60),
      endTime: const TimeSlot(16 * 60),
      availableUserIds: const ['u1', 'u2'],
      availableCount: availableCount,
      totalMembers: totalMembers,
      maybeUserIds: const [],
    );

void main() {
  group('OverlapWindowCard', () {
    testWidgets('displays the available/total member count', (tester) async {
      await tester.pumpWidget(_wrap(OverlapWindowCard(window: _window(availableCount: 3, totalMembers: 5))));

      expect(find.text('3 of 5 available'), findsOneWidget);
    });

    testWidgets('with zero group members, the progress ratio does not throw a divide-by-zero', (tester) async {
      // totalMembers == 0 is a real edge case (e.g. viewing a group whose members list hasn't
      // loaded yet) - the widget guards it explicitly rather than computing availableCount / 0.
      await tester.pumpWidget(_wrap(OverlapWindowCard(window: _window(availableCount: 0, totalMembers: 0))));

      expect(tester.takeException(), isNull);
      final progress = tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
      expect(progress.value, 0.0);
    });

    testWidgets('tapping the card calls onTap', (tester) async {
      var tapped = false;
      await tester.pumpWidget(_wrap(OverlapWindowCard(window: _window(), onTap: () => tapped = true)));

      await tester.tap(find.byType(OverlapWindowCard));
      await tester.pump();

      expect(tapped, isTrue);
    });
  });
}
