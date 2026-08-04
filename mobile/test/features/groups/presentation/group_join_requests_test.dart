import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:youg/features/auth/domain/entities/user_summary.dart';
import 'package:youg/features/auth/presentation/providers/auth_controller.dart';
import 'package:youg/features/groups/domain/entities/group.dart';
import 'package:youg/features/groups/domain/entities/group_join_request.dart';
import 'package:youg/features/groups/domain/entities/group_join_request_response.dart';
import 'package:youg/features/groups/domain/entities/group_member.dart';
import 'package:youg/features/groups/domain/entities/group_role.dart';
import 'package:youg/features/groups/presentation/providers/groups_providers.dart';
import 'package:youg/features/friends/domain/entities/public_profile.dart';

import '../../auth/fakes/fake_auth_repository.dart';
import '../fakes/fake_groups_repository.dart';

const _me = UserSummary(id: 'me', username: 'me', displayName: 'Me', friendCode: 'YG-000000');

Group _group(String id) => Group(id: id, name: 'Group $id', createdByUserId: 'someone', memberCount: 1, createdAt: DateTime(2026, 1, 1));

GroupMember _member(String userId, GroupRole role) =>
    GroupMember(userId: userId, username: userId, displayName: userId, role: role, joinedAt: DateTime(2026, 1, 1));

GroupJoinRequest _request(String id) => GroupJoinRequest(
      id: id,
      profile: PublicProfile(id: 'requester-$id', username: 'req$id', displayName: 'Req $id', friendCode: 'YG-$id'),
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  group('GroupJoinRequestsNotifier', () {
    test('respond removes the request from state regardless of accept/decline', () async {
      final repo = FakeGroupsRepository();
      repo.joinRequestsByGroup['g1'] = [_request('r1'), _request('r2')];

      final container = ProviderContainer(overrides: [
        groupsRepositoryProvider.overrideWithValue(repo),
      ]);
      addTearDown(container.dispose);
      container.listen(groupJoinRequestsProvider('g1'), (_, _) {});

      await container.read(groupJoinRequestsProvider('g1').future);
      await container.read(groupJoinRequestsProvider('g1').notifier).respond('g1', 'r1', GroupJoinRequestResponse.declined);

      final requests = container.read(groupJoinRequestsProvider('g1')).value!;
      expect(requests.map((r) => r.id), ['r2']);
      expect(repo.respondCalls, [('g1', 'r1', GroupJoinRequestResponse.declined)]);
    });
  });

  group('pendingJoinRequestsTotalProvider', () {
    late FakeGroupsRepository groupsRepo;
    late ProviderContainer container;

    setUp(() async {
      groupsRepo = FakeGroupsRepository();
      final authRepo = FakeAuthRepository()..restoredUser = _me;

      container = ProviderContainer(overrides: [
        groupsRepositoryProvider.overrideWithValue(groupsRepo),
        authControllerProvider.overrideWith((ref) => AuthController(authRepo)),
      ]);
      addTearDown(container.dispose);
      container.listen(pendingJoinRequestsTotalProvider, (_, _) {});

      await Future<void>.delayed(Duration.zero);
    });

    test('sums pending join requests only across groups the user administers', () async {
      groupsRepo.myGroups = [_group('admin-group'), _group('other-admin-group'), _group('member-only-group')];
      groupsRepo.membersByGroup['admin-group'] = [_member('me', GroupRole.admin)];
      groupsRepo.membersByGroup['other-admin-group'] = [_member('me', GroupRole.admin)];
      groupsRepo.membersByGroup['member-only-group'] = [_member('me', GroupRole.member)];
      groupsRepo.joinRequestsByGroup['admin-group'] = [_request('r1'), _request('r2'), _request('r3')];
      groupsRepo.joinRequestsByGroup['other-admin-group'] = [_request('r4')];
      // Should NOT be counted — the user is only a regular member of this group.
      groupsRepo.joinRequestsByGroup['member-only-group'] = [_request('r5'), _request('r6'), _request('r7'), _request('r8'), _request('r9')];

      final total = await container.read(pendingJoinRequestsTotalProvider.future);

      expect(total, 4);
    });

    test('returns 0 when the user has no groups', () async {
      groupsRepo.myGroups = [];

      final total = await container.read(pendingJoinRequestsTotalProvider.future);

      expect(total, 0);
    });

    test('returns 0 when the user is a member (not admin) everywhere', () async {
      groupsRepo.myGroups = [_group('g1')];
      groupsRepo.membersByGroup['g1'] = [_member('me', GroupRole.member)];
      groupsRepo.joinRequestsByGroup['g1'] = [_request('r1')];

      final total = await container.read(pendingJoinRequestsTotalProvider.future);

      expect(total, 0);
    });
  });
}
