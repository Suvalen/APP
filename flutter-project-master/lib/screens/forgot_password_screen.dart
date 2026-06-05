import 'package:flutter/material.dart';
import '../services/supabase_auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_buttons.dart';
import '../widgets/otp_widgets.dart';

/// Forgot-password screen (PIN-code flow, matching the email which now sends a
/// 6-digit code rather than a link).
///
/// Step 1: user enters email -> sendPasswordResetCode() emails a 6-digit code.
/// Step 2: the SAME screen swaps to show a code field + new password field ->
///         verifyRecoveryAndUpdatePassword() confirms the code and sets the
///         new password, then returns to login.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final _emailFormKey = GlobalKey<FormState>();

  bool _isLoading = false;
  bool _codeSent = false;
  bool _obscurePassword = true;
  String _sentToEmail = '';

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Please enter a valid email';
    }
    return null;
  }

  void _snack(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  // Step 1: send the reset code
  Future<void> _sendCode() async {
    if (!_emailFormKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final email = _emailController.text.trim();
    final result = await SupabaseAuthService.sendPasswordResetCode(email);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success) {
      setState(() {
        _codeSent = true;
        _sentToEmail = email;
      });
      _snack(result.message, AuthColors.primary);
    } else {
      _snack(result.message, AppColors.danger);
    }
  }

  // Step 2: verify code + set new password
  Future<void> _resetPassword() async {
    final code = _codeController.text.trim();
    final newPassword = _passwordController.text;

    if (code.length < 6) {
      _snack('Please enter the code from your email', AppColors.danger);
      return;
    }
    if (newPassword.length < 6) {
      _snack('Password must be at least 6 characters', AppColors.danger);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final result = await SupabaseAuthService.verifyRecoveryAndUpdatePassword(
      email: _sentToEmail,
      token: code,
      newPassword: newPassword,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success) {
      _snack(result.message, AppColors.success);
      Navigator.of(context).pop(); // back to login
    } else {
      _snack(result.message, AppColors.danger);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
          onPressed: () {
            // If on step 2, back goes to step 1; else leave the screen.
            if (_codeSent) {
              setState(() => _codeSent = false);
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: _codeSent ? _buildResetState() : _buildEmailState(),
        ),
      ),
    );
  }

  // ---- Step 1: enter email ----
  Widget _buildEmailState() {
    return Form(
      key: _emailFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AuthColors.bg,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: const Icon(Icons.lock_reset_rounded,
                color: AuthColors.primary, size: 34),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Forgot password?', style: AppText.displayMd),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Enter the email linked to your account and we\'ll send you a '
            'code to reset your password.',
            style: AppText.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Email', style: AppText.label),
          const SizedBox(height: AppSpacing.sm),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            style: AppText.body,
            validator: _validateEmail,
            decoration: const InputDecoration(
              hintText: 'you@example.com',
              prefixIcon: Icon(Icons.email_outlined, color: AppColors.textMuted),
            ),
            onFieldSubmitted: (_) => _sendCode(),
          ),
          const SizedBox(height: AppSpacing.xl),
          AuthPrimaryButton(
            label: 'Send reset code',
            isLoading: _isLoading,
            onPressed: _isLoading ? null : _sendCode,
          ),
        ],
      ),
    );
  }

  // ---- Step 2: enter code + new password ----
  Widget _buildResetState() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            color: AppColors.successTint,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.mark_email_read_rounded,
              color: AppColors.success, size: 34),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Enter reset code', style: AppText.displayMd),
        const SizedBox(height: AppSpacing.sm),
        Text.rich(
          TextSpan(
            style: AppText.bodyMuted,
            children: [
              const TextSpan(text: 'We sent a code to '),
              TextSpan(
                text: _sentToEmail,
                style: AppText.body.copyWith(fontWeight: FontWeight.w600),
              ),
              const TextSpan(
                  text: '. Enter it below and choose a new password.'),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        OtpInputField(controller: _codeController, enabled: !_isLoading),
        const SizedBox(height: AppSpacing.md),
        Text('New password', style: AppText.label),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _passwordController,
          enabled: !_isLoading,
          obscureText: _obscurePassword,
          style: AppText.body,
          decoration: InputDecoration(
            hintText: 'New password',
            prefixIcon:
                const Icon(Icons.lock_outline, color: AppColors.textMuted),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: AppColors.textSecondary,
              ),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline_rounded,
                  color: AppColors.textSecondary, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Can\'t find the code? Check your spam folder, or tap resend.',
                  style: AppText.caption.copyWith(height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AuthPrimaryButton(
          label: 'Update password',
          isLoading: _isLoading,
          onPressed: _isLoading ? null : _resetPassword,
        ),
        const SizedBox(height: AppSpacing.sm),
        AuthSecondaryButton(
          label: 'Resend code',
          onPressed: _isLoading ? null : _sendCode,
        ),
      ],
    );
  }
}