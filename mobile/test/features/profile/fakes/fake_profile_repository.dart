import 'package:youg/features/profile/domain/entities/profile.dart';
import 'package:youg/features/profile/domain/entities/settings.dart';
import 'package:youg/features/profile/domain/entities/theme_preference.dart';
import 'package:youg/features/profile/domain/repositories/profile_repository.dart';

/// Hand-written fake, mirroring the auth feature's fake-over-mock convention
/// (test/features/auth/fakes/fake_auth_repository.dart).
class FakeProfileRepository implements ProfileRepository {
  late Profile profile;
  final List<String> updatedDisplayNames = [];
  final List<String> selectedBuiltInAvatars = [];
  final List<Settings> updatedSettings = [];
  bool throwOnUpdate = false;
  bool deleteAccountCalled = false;

  @override
  Future<Profile> getMyProfile() async => profile;

  @override
  Future<Profile> updateMyProfile({
    required String displayName,
    String? bio,
    required String timeZoneId,
    String? profilePictureUrl,
  }) async {
    if (throwOnUpdate) throw Exception('update failed');

    updatedDisplayNames.add(displayName);
    if (profilePictureUrl != null && profilePictureUrl.startsWith('builtin:')) {
      selectedBuiltInAvatars.add(profilePictureUrl.substring('builtin:'.length));
    }
    profile = profile.copyWith(
      displayName: displayName,
      bio: bio,
      timeZoneId: timeZoneId,
      profilePictureUrl: profilePictureUrl ?? profile.profilePictureUrl,
    );
    return profile;
  }

  @override
  Future<Profile> uploadProfilePicture(List<int> bytes, String contentType) => throw UnimplementedError();

  @override
  Future<void> deleteMyAccount() async {
    deleteAccountCalled = true;
  }

  @override
  Future<Settings> updateMySettings({
    required ThemePreference themePreference,
    required bool isSearchable,
    required bool notifyOnFriendRequest,
    required bool notifyOnGroupInvite,
    required bool notifyOnEventReminder,
    required bool notifyOnScheduleUpdate,
  }) async {
    final settings = Settings(
      themePreference: themePreference,
      isSearchable: isSearchable,
      notifyOnFriendRequest: notifyOnFriendRequest,
      notifyOnGroupInvite: notifyOnGroupInvite,
      notifyOnEventReminder: notifyOnEventReminder,
      notifyOnScheduleUpdate: notifyOnScheduleUpdate,
    );
    updatedSettings.add(settings);
    profile = profile.copyWith(settings: settings);
    return settings;
  }
}
