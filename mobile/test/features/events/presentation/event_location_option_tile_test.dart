import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:youg/features/events/domain/entities/event_location_option.dart';
import 'package:youg/features/events/presentation/widgets/event_location_option_tile.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

EventLocationOption _option({String? address, bool hasVoted = false}) => EventLocationOption(
      id: '1',
      name: 'Downtown Cafe',
      address: address,
      latitude: 14.5995,
      longitude: 120.9842,
      proposedByUserId: 'u1',
      voteCount: 3,
      hasCurrentUserVoted: hasVoted,
    );

void main() {
  group('EventLocationOptionTile', () {
    testWidgets('displays the location name and vote count', (tester) async {
      await tester.pumpWidget(_wrap(EventLocationOptionTile(option: _option(), onToggleVote: () {})));

      expect(find.text('Downtown Cafe'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('shows the address when present', (tester) async {
      await tester.pumpWidget(_wrap(EventLocationOptionTile(option: _option(address: '123 Main St'), onToggleVote: () {})));

      expect(find.text('123 Main St'), findsOneWidget);
    });

    testWidgets('omits the address line when null', (tester) async {
      await tester.pumpWidget(_wrap(EventLocationOptionTile(option: _option(), onToggleVote: () {})));

      expect(find.byType(Text), findsNWidgets(2));
    });

    testWidgets('omits the address line when empty', (tester) async {
      await tester.pumpWidget(_wrap(EventLocationOptionTile(option: _option(address: ''), onToggleVote: () {})));

      expect(find.byType(Text), findsNWidgets(2));
    });

    testWidgets('tapping the check button calls onToggleVote', (tester) async {
      var toggled = false;
      await tester.pumpWidget(_wrap(EventLocationOptionTile(option: _option(), onToggleVote: () => toggled = true)));

      await tester.tap(find.byType(IconButton));
      await tester.pump();

      expect(toggled, isTrue);
    });
  });
}
