import 'package:youg/features/friends/domain/entities/friend.dart';
import 'package:youg/features/friends/domain/entities/friend_request.dart';
import 'package:youg/features/friends/domain/entities/friend_request_status.dart';
import 'package:youg/features/friends/domain/entities/public_profile.dart';
import 'package:youg/features/friends/domain/repositories/friends_repository.dart';

/// Hand-written fake, mirroring the auth feature's fake-over-mock convention
/// (test/features/auth/fakes/fake_auth_repository.dart).
class FakeFriendsRepository implements FriendsRepository {
  List<Friend> friends = [];
  final List<String> removedFriendIds = [];
  final List<(String, bool)> favoriteCalls = [];

  @override
  Future<List<Friend>> getFriends() async => friends;

  @override
  Future<List<FriendRequest>> getFriendRequests(FriendRequestDirection direction) async => [];

  @override
  Future<FriendRequest> sendFriendRequest({String? addresseeId, String? friendCode}) {
    throw UnimplementedError();
  }

  @override
  Future<FriendRequest> respondToFriendRequest(String requestId, FriendRequestStatus status) {
    throw UnimplementedError();
  }

  @override
  Future<void> removeFriend(String userId) async {
    removedFriendIds.add(userId);
  }

  @override
  Future<void> setFavorite(String userId, bool isFavorite) async {
    favoriteCalls.add((userId, isFavorite));
  }

  @override
  Future<List<PublicProfile>> searchUsers(String query) async => [];

  @override
  Future<void> blockUser(String userId) async {}
}
