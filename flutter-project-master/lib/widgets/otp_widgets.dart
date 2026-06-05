import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// A single text field for a 6-digit verification code.
/// Uses a monospace-ish wide letter spacing so the digits read as a code.
class OtpInputField extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;
  final ValueChanged<String>? onCompleted;

  const OtpInputField({
    super.key,
    required this.controller,
    this.enabled = true,
    this.onCompleted,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      maxLength: 6,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: AppText.displayMd.copyWith(letterSpacing: 12, fontSize: 24),
      decoration: const InputDecoration(
        counterText: '',
        hintText: '••••••',
        hintStyle: TextStyle(
          color: AppColors.textHint,
          letterSpacing: 12,
          fontSize: 24,
        ),
      ),
      onChanged: (value) {
        if (value.length == 6) onCompleted?.call(value);
      },
    );
  }
}

/// Header block used at the top of auth flow screens: title + subtitle.
class AuthHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const AuthHeader({super.key, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.displayMd),
        const SizedBox(height: AppSpacing.sm),
        Text(subtitle, style: AppText.bodyMuted),
      ],
    );
  }
}
