import 'package:flutter/material.dart';

/// The base rounded, soft-shadow surface every card-style widget in the app builds on
/// (friend/group tiles, dashboard cards, stat cards) — keeps radius/padding/shadow consistent
/// instead of every screen re-deriving its own card look.
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// Defaults to the active theme's card color (white in light mode, dark surface in dark mode)
  /// — only pass an explicit value for a deliberately-colored accent card (e.g. a highlighted
  /// navy card), not as a substitute for the theme default.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? Theme.of(context).cardTheme.color,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 18, offset: const Offset(0, 6)),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
