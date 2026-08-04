import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:youg/features/auth/domain/entities/user_summary.dart';
import 'package:youg/features/auth/presentation/providers/auth_controller.dart';
import 'package:youg/features/friends/domain/entities/friend.dart';
import 'package:youg/features/friends/domain/entities/public_profile.dart';
import 'package:youg/features/friends/presentation/providers/friends_providers.dart';

import '../../auth/fakes/fake_auth_repository.dart';
import '../fakes/fake_friends_repository.dart';

const _me = UserSummary(id: 'me', username: 'me', displayName: 'Me', friendCode: 'YG-000000');

Friend _friend(String id, {bool isFavorite = false}) => Friend(
      profile: PublicProfile(id: id, username: 'user-$id', displayName: 'User $id', friendCode: 'YG-$id'),
      isFavorite: isFavorite,
      friendedSince: DateTime(2026, 1, 1),
    );

void main() {
  group('FriendsListNotifier', () {
    late ProviderContainer container;
    late FakeFriendsRepository friendsRepo;

    setUp(() async {
      friendsRepo = FakeFriendsRepository();
      final authRepo = FakeAuthRepository()..restoredUser = _me;

      container = ProviderContainer(overrides: [
        friendsRepositoryProvider.overrideWithValue(friendsRepo),
        authControllerProvider.overrideWith((ref) => AuthController(authRepo)),
      ]);
      addTearDown(container.dispose);

      // Riverpod quirk: `container.read(provider.future)` on an AsyncNotifierProvider that
      // depends on another overridden provider can hang indefinitely without at least one active
      // listener already established — keeping this subscription alive is what makes the `.future`
      // awaits below actually resolve instead of stalling forever.
      container.listen(friendsListProvider, (_, _) {});

      // AuthController's _restoreSession() runs as an unawaited Future in its constructor —
      // give it a tick to settle before friendsListProvider builds against a stable user id.
      await Future<void>.delayed(Duration.zero);
    });

    test('removeFriend drops the friend from state and calls the repository', () async {
      friendsRepo.friends = [_friend('1'), _friend('2')];
      await container.read(friendsListProvider.future);

      await container.read(friendsListProvider.notifier).removeFriend('1');

      final friends = container.read(friendsListProvider).value!;
      expect(friends.map((f) => f.profile.id), ['2']);
      expect(friendsRepo.removedFriendIds, ['1']);
    });

    test('removeFriend only touches the targeted friend, not the whole list', () async {
      friendsRepo.friends = [_friend('1'), _friend('2'), _friend('3')];
      await container.read(friendsListProvider.future);

      await container.read(friendsListProvider.notifier).removeFriend('2');

      final friends = container.read(friendsListProvider).value!;
      expect(friends.map((f) => f.profile.id), containsAll(['1', '3']));
      expect(friends.map((f) => f.profile.id), isNot(contains('2')));
    });

    test('setFavorite updates isFavorite in place without refetching the list', () async {
      friendsRepo.friends = [_friend('1'), _friend('2')];
      await container.read(friendsListProvider.future);

      await container.read(friendsListProvider.notifier).setFavorite('1', true);

      final friends = container.read(friendsListProvider).value!;
      expect(friends.firstWhere((f) => f.profile.id == '1').isFavorite, isTrue);
      expect(friends.firstWhere((f) => f.profile.id == '2').isFavorite, isFalse);
      expect(friendsRepo.favoriteCalls, [('1', true)]);
    });
  });
}
