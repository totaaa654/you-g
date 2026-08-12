import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:youg/features/events/domain/entities/event_time_option.dart';
import 'package:youg/features/events/presentation/widgets/event_time_option_tile.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

EventTimeOption _option({required bool hasVoted, int voteCount = 2}) => EventTimeOption(
      id: '1',
      startUtc: DateTime.utc(2026, 1, 5, 9),
      endUtc: DateTime.utc(2026, 1, 5, 10),
      proposedByUserId: 'u1',
      voteCount: voteCount,
      hasCurrentUserVoted: hasVoted,
    );

void main() {
  group('EventTimeOptionTile', () {
    testWidgets('displays the vote count', (tester) async {
      await tester.pumpWidget(_wrap(EventTimeOptionTile(option: _option(hasVoted: false, voteCount: 4), onToggleVote: () {})));

      expect(find.text('4'), findsOneWidget);
    });

    testWidgets('shows the filled check when the caller has voted', (tester) async {
      await tester.pumpWidget(_wrap(EventTimeOptionTile(option: _option(hasVoted: true), onToggleVote: () {})));

      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline_rounded), findsNothing);
    });

    testWidgets('shows the outline check when the caller has not voted', (tester) async {
      await tester.pumpWidget(_wrap(EventTimeOptionTile(option: _option(hasVoted: false), onToggleVote: () {})));

      expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
    });

    testWidgets('tapping the check button calls onToggleVote', (tester) async {
      var toggled = false;
      await tester.pumpWidget(_wrap(EventTimeOptionTile(option: _option(hasVoted: false), onToggleVote: () => toggled = true)));

      await tester.tap(find.byType(IconButton));
      await tester.pump();

      expect(toggled, isTrue);
    });
  });
}
