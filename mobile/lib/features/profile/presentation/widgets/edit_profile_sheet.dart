import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/profile_avatar.dart';
import '../../domain/entities/profile.dart';
import '../providers/profile_providers.dart';

String? _inferContentType(String fileName) {
  final lower = fileName.toLowerCase();
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
  return null;
}

const _builtInAvatarNames = [
  'Avatar_1', 'Avatar_2', 'Avatar_3', 'Avatar_4', 'Avatar_5',
  'Avatar_6', 'Avatar_7', 'Avatar_8', 'Avatar_9', 'Avatar_10',
];

enum _PhotoOption { camera, gallery, builtIn }

class EditProfileSheet extends ConsumerStatefulWidget {
  const EditProfileSheet({required this.profile, super.key});

  final Profile profile;

  @override
  ConsumerState<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<EditProfileSheet> {
  late final _displayNameController = TextEditingController(text: widget.profile.displayName);
  late final _bioController = TextEditingController(text: widget.profile.bio ?? '');
  bool _saving = false;
  bool _uploadingPicture = false;

  @override
  void dispose() {
    _displayNameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(myProfileProvider.notifier).updateProfile(
            displayName: _displayNameController.text.trim(),
            bio: _bioController.text.trim().isEmpty ? null : _bioController.text.trim(),
            timeZoneId: widget.profile.timeZoneId,
          );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Couldn't save your changes.")));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _changePhoto() async {
    final option = await showModalBottomSheet<_PhotoOption>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take photo'),
              onTap: () => Navigator.of(context).pop(_PhotoOption.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.of(context).pop(_PhotoOption.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.face_retouching_natural_outlined),
              title: const Text('Choose an avatar'),
              onTap: () => Navigator.of(context).pop(_PhotoOption.builtIn),
            ),
          ],
        ),
      ),
    );
    if (option == null || !mounted) return;

    if (option == _PhotoOption.builtIn) {
      final avatarName = await showModalBottomSheet<String>(
        context: context,
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Choose an avatar', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 16),
                GridView.count(
                  crossAxisCount: 5,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  children: [
                    for (final name in _builtInAvatarNames)
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(name),
                        child: CircleAvatar(
                          backgroundImage: AssetImage('assets/images/Avatars/$name.png'),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      if (avatarName == null || !mounted) return;

      setState(() => _uploadingPicture = true);
      try {
        await ref.read(myProfileProvider.notifier).selectBuiltInAvatar(avatarName);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Couldn't set that avatar. Try again.")));
        }
      } finally {
        if (mounted) setState(() => _uploadingPicture = false);
      }
      return;
    }

    final source = option == _PhotoOption.camera ? ImageSource.camera : ImageSource.gallery;
    final XFile? picked;
    try {
      picked = await ImagePicker().pickImage(source: source, maxWidth: 1024, imageQuality: 85);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Couldn't open the camera/gallery.")));
      }
      return;
    }
    if (picked == null) return;

    final contentType = picked.mimeType ?? _inferContentType(picked.name);
    if (contentType == null) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Please pick a JPEG, PNG, or WebP image.')));
      }
      return;
    }

    setState(() => _uploadingPicture = true);
    try {
      final bytes = await picked.readAsBytes();
      await ref.read(myProfileProvider.notifier).uploadProfilePicture(bytes, contentType);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Couldn't upload that photo. Try again.")));
      }
    } finally {
      if (mounted) setState(() => _uploadingPicture = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Reflects the freshest picture immediately after an upload, rather than the value this
    // sheet was first built with.
    final profile = ref.watch(myProfileProvider).valueOrNull ?? widget.profile;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Edit profile', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              Center(
                child: GestureDetector(
                  onTap: _uploadingPicture ? null : _changePhoto,
                  child: Stack(
                    children: [
                      Opacity(
                        opacity: _uploadingPicture ? 0.5 : 1,
                        child: ProfileAvatar(
                          displayName: profile.displayName,
                          imageUrl: profile.profilePictureUrl,
                          size: 88,
                        ),
                      ),
                      if (_uploadingPicture)
                        const Positioned.fill(
                          child: Center(child: SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 2))),
                        )
                      else
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: AppColors.navy,
                              shape: BoxShape.circle,
                              border: Border.fromBorderSide(BorderSide(color: Colors.white, width: 2)),
                            ),
                            child: const Icon(Icons.camera_alt_rounded, size: 14, color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextField(controller: _displayNameController, decoration: const InputDecoration(labelText: 'Display name')),
              const SizedBox(height: 12),
              TextField(
                controller: _bioController,
                decoration: const InputDecoration(labelText: 'Bio'),
                maxLines: 3,
              ),
              const SizedBox(height: 20),
              AppButton(label: 'Save', isLoading: _saving, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
