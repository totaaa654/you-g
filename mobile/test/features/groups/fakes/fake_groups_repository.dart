import 'package:youg/features/groups/domain/entities/group.dart';
import 'package:youg/features/groups/domain/entities/group_join_request.dart';
import 'package:youg/features/groups/domain/entities/group_join_request_response.dart';
import 'package:youg/features/groups/domain/entities/group_member.dart';
import 'package:youg/features/groups/domain/entities/group_role.dart';
import 'package:youg/features/groups/domain/entities/invite_link.dart';
import 'package:youg/features/groups/domain/entities/join_group_result.dart';
import 'package:youg/features/groups/domain/repositories/groups_repository.dart';

/// Hand-written fake, mirroring the auth feature's fake-over-mock convention
/// (test/features/auth/fakes/fake_auth_repository.dart).
class FakeGroupsRepository implements GroupsRepository {
  List<Group> myGroups = [];
  final Map<String, List<GroupMember>> membersByGroup = {};
  final Map<String, List<GroupJoinRequest>> joinRequestsByGroup = {};
  final List<(String groupId, String requestId, GroupJoinRequestResponse response)> respondCalls = [];

  @override
  Future<List<Group>> getMyGroups() async => myGroups;

  @override
  Future<Group> getGroupById(String id) async => myGroups.firstWhere((g) => g.id == id);

  @override
  Future<Group> createGroup({required String name, String? description}) => throw UnimplementedError();

  @override
  Future<Group> updateGroup(String id, {required String name, String? description}) => throw UnimplementedError();

  @override
  Future<void> leaveGroup(String id) async {}

  @override
  Future<List<GroupMember>> getMembers(String groupId) async => membersByGroup[groupId] ?? [];

  @override
  Future<void> removeMember(String groupId, String userId) async {}

  @override
  Future<void> changeMemberRole(String groupId, String userId, GroupRole role) async {}

  @override
  Future<InviteLink> createInviteLink(String groupId) => throw UnimplementedError();

  @override
  Future<JoinGroupResult> joinByInviteCode(String code) => throw UnimplementedError();

  @override
  Future<List<GroupJoinRequest>> getJoinRequests(String groupId) async => joinRequestsByGroup[groupId] ?? [];

  @override
  Future<void> respondToJoinRequest(String groupId, String requestId, GroupJoinRequestResponse response) async {
    respondCalls.add((groupId, requestId, response));
    joinRequestsByGroup[groupId] = (joinRequestsByGroup[groupId] ?? []).where((r) => r.id != requestId).toList();
  }
}
