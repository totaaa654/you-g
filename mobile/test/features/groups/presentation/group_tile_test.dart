import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:youg/features/groups/domain/entities/group.dart';
import 'package:youg/features/groups/presentation/widgets/group_tile.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

Group _group({required int memberCount}) => Group(
      id: '1',
      name: 'Friday Crew',
      createdByUserId: 'u1',
      memberCount: memberCount,
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  group('GroupTile', () {
    testWidgets('tapping the tile calls onTap', (tester) async {
      var tapped = false;
      await tester.pumpWidget(_wrap(GroupTile(group: _group(memberCount: 3), onTap: () => tapped = true)));

      await tester.tap(find.text('Friday Crew'));
      await tester.pump();

      expect(tapped, isTrue);
    });

    testWidgets('a single member is labeled "1 member", not "1 members"', (tester) async {
      await tester.pumpWidget(_wrap(GroupTile(group: _group(memberCount: 1))));

      expect(find.text('1 member'), findsOneWidget);
      expect(find.text('1 members'), findsNothing);
    });

    testWidgets('multiple members are labeled with the plural form', (tester) async {
      await tester.pumpWidget(_wrap(GroupTile(group: _group(memberCount: 5))));

      expect(find.text('5 members'), findsOneWidget);
    });
  });
}
