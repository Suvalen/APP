import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// ============================================================================
/// InitialsAvatar
/// ----------------------------------------------------------------------------
/// Replaces the dead `via.placeholder.com` NetworkImage avatars (that domain
/// no longer resolves, so those images render broken everywhere).
///
/// Derives 1-2 initials from a name and shows them on a colored circle.
/// Never fails to render, no network call.
///
/// Usage:
///   InitialsAvatar(name: user.fullName)
///   InitialsAvatar(name: user.fullName, size: 56)
/// ============================================================================

class InitialsAvatar extends StatelessWidget {
  final String name;
  final double size;
  final Color backgroundColor;
  final Color foregroundColor;

  const InitialsAvatar({
    super.key,
    required this.name,
    this.size = 56,
    this.backgroundColor = AppColors.primary,
    this.foregroundColor = Colors.white,
  });

  String get _initials {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';

    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first.characters.first.toUpperCase();
    }
    final first = parts.first.characters.first;
    final last = parts.last.characters.first;
    return '$first$last'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
      ),
      child: Text(
        _initials,
        style: TextStyle(
          fontFamily: 'Urbanist',
          color: foregroundColor,
          fontSize: size * 0.36,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
