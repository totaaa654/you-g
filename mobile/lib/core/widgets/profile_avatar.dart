import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/api_config.dart';

/// Circular avatar — renders the profile picture when one exists, otherwise falls back to
/// the display name's initials over a soft navy tint. Every avatar in the app goes through
/// this widget so the fallback treatment stays consistent.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    required this.displayName,
    this.imageUrl,
    this.size = 44,
    this.heroTag,
    super.key,
  });

  final String displayName;
  final String? imageUrl;
  final double size;
  final Object? heroTag;

  String get _initials {
    final parts = displayName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }

  static const String builtInPrefix = 'builtin:';

  /// Whether [imageUrl] refers to a bundled built-in avatar rather than an uploaded photo.
  static bool isBuiltIn(String? imageUrl) => imageUrl != null && imageUrl.startsWith(builtInPrefix);

  @override
  Widget build(BuildContext context) {
    ImageProvider? provider;
    if (isBuiltIn(imageUrl)) {
      final name = imageUrl!.substring(builtInPrefix.length);
      provider = AssetImage('assets/images/Avatars/$name.png');
    } else {
      final resolvedUrl = ApiConfig.resolveUrl(imageUrl);
      if (resolvedUrl != null && resolvedUrl.isNotEmpty) {
        provider = NetworkImage(resolvedUrl);
      }
    }

    final iconColor = AppColors.iconPrimary(context);
    final avatar = CircleAvatar(
      radius: size / 2,
      backgroundColor: AppColors.surfaceMuted(context),
      backgroundImage: provider,
      child: provider == null
          ? Text(
              _initials,
              style: TextStyle(
                color: iconColor,
                fontWeight: FontWeight.w700,
                fontSize: size * 0.38,
              ),
            )
          : null,
    );

    if (heroTag == null) return avatar;
    return Hero(tag: heroTag!, child: avatar);
  }
}
