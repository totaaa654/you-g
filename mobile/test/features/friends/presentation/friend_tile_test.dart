import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:youg/features/friends/domain/entities/friend.dart';
import 'package:youg/features/friends/domain/entities/public_profile.dart';
import 'package:youg/features/friends/presentation/widgets/friend_tile.dart';

final _friend = Friend(
  profile: const PublicProfile(id: '1', username: 'mayag', displayName: 'Maya', friendCode: 'YG-000000'),
  isFavorite: false,
  friendedSince: DateTime(2026, 1, 1),
);

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  group('FriendTile', () {
    testWidgets('tapping the star calls onToggleFavorite with the flipped value', (tester) async {
      bool? toggledTo;
      await tester.pumpWidget(
        _wrap(FriendTile(friend: _friend, onToggleFavorite: (v) => toggledTo = v, onRemove: () {})),
      );

      await tester.tap(find.byIcon(Icons.star_outline_rounded));
      await tester.pump();

      expect(toggledTo, isTrue);
    });

    testWidgets('the three-dot menu offers "Remove friend", and selecting it calls onRemove', (tester) async {
      var removeCalled = false;
      await tester.pumpWidget(
        _wrap(FriendTile(friend: _friend, onToggleFavorite: (_) {}, onRemove: () => removeCalled = true)),
      );

      await tester.tap(find.byIcon(Icons.more_vert_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Remove friend'), findsOneWidget);
      await tester.tap(find.text('Remove friend'));
      await tester.pumpAndSettle();

      expect(removeCalled, isTrue);
    });

    testWidgets('a favorited friend shows a filled gold star', (tester) async {
      final favorite = _friend.copyWith(isFavorite: true);
      await tester.pumpWidget(_wrap(FriendTile(friend: favorite, onToggleFavorite: (_) {}, onRemove: () {})));

      expect(find.byIcon(Icons.star_rounded), findsOneWidget);
      expect(find.byIcon(Icons.star_outline_rounded), findsNothing);
    });

    testWidgets('tapping the tile itself calls onTap, not onToggleFavorite/onRemove', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        _wrap(FriendTile(friend: _friend, onToggleFavorite: (_) {}, onRemove: () {}, onTap: () => tapped = true)),
      );

      await tester.tap(find.text('Maya'));
      await tester.pump();

      expect(tapped, isTrue);
    });
  });
}
