import 'package:flutter/material.dart';
import '../services/supabase_auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_buttons.dart';
import '../widgets/otp_widgets.dart';

/// Shown right after registration. The user enters the code from their
/// email. On success they're confirmed + signed in and sent to the home route.
///
/// Navigate here from register with:
///   Navigator.of(context).push(MaterialPageRoute(
///     builder: (_) => VerifyEmailScreen(email: email),
///   ));
class VerifyEmailScreen extends StatefulWidget {
  final String email;
  const VerifyEmailScreen({super.key, required this.email});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _codeController = TextEditingController();
  bool _isLoading = false;
  bool _isResending = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final code = _codeController.text.trim();
    if (code.length < 6) {
      _snack('Please enter the code from your email', AppColors.danger);
      return;
    }

    setState(() => _isLoading = true);
    final result = await SupabaseAuthService.verifySignupOtp(
      email: widget.email,
      token: code,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success) {
      _snack('Welcome to Medi-Bot!', AppColors.success);
      Navigator.of(context).pushNamedAndRemoveUntil(
        '/welcome-home',
        (route) => false,
      );
    } else {
      _snack(result.message, AppColors.danger);
    }
  }

  Future<void> _resend() async {
    setState(() => _isResending = true);
    final result = await SupabaseAuthService.resendSignupOtp(widget.email);
    if (!mounted) return;
    setState(() => _isResending = false);
    _snack(result.message, result.success ? AuthColors.primary : AppColors.danger);
  }

  void _snack(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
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
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AuthColors.bg,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: const Icon(Icons.mark_email_read_outlined,
                    color: AuthColors.primary, size: 30),
              ),
              const SizedBox(height: AppSpacing.lg),
              AuthHeader(
                title: 'Verify your email',
                subtitle: 'We sent a code to ${widget.email}. '
                    'Enter it below to finish setting up your account.',
              ),
              const SizedBox(height: AppSpacing.xl),
              OtpInputField(
                controller: _codeController,
                enabled: !_isLoading,
                onCompleted: (_) => _verify(),
              ),
              const SizedBox(height: AppSpacing.lg),
              AuthPrimaryButton(
                label: 'Verify',
                isLoading: _isLoading,
                onPressed: _verify,
              ),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: TextButton(
                  onPressed: _isResending ? null : _resend,
                  child: Text(
                    _isResending ? 'Sending…' : "Didn't get a code? Resend",
                    style: AppText.label.copyWith(color: AuthColors.primary),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}