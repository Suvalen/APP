import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/medical_disclaimer.dart';
import '../services/supabase_auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/initials_avatar.dart';
import 'change_password_screen.dart';

/// Settings / Profile screen (reached via the gear icon, not a bottom-nav tab).
///
/// Layout: profile header (initials avatar + real name/email from Supabase) at
/// top, followed by grouped setting cards, then a logout button.
///
/// Preserves all existing logic: getCurrentUser(), logout() -> '/loginform',
/// ChangePasswordScreen push, and pull-to-refresh.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isLoading = true;
  String _userName = '';
  String _userEmail = '';
  String? _userId;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    try {
      setState(() => _isLoading = true);
      final user = await SupabaseAuthService.getCurrentUser();

      if (user != null) {
        setState(() {
          _userName = user.fullName;
          _userEmail = user.email;
          _userId = user.id;
          _isLoading = false;
        });
      } else {
        if (mounted) {
          Navigator.of(context).pushReplacementNamed('/login');
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load profile: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  // --------------------------------------------------------------------------
  // About dialog
  // --------------------------------------------------------------------------
  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: const Icon(Icons.medical_services_rounded,
                    color: AppColors.primary, size: 36),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Medi-Bot', style: AppText.displayMd),
              const SizedBox(height: AppSpacing.xs),
              Text('AI Medical Assistant', style: AppText.bodyMuted),
              const SizedBox(height: AppSpacing.md),
              _infoRow('Version', '1.0.0'),
              _infoRow('Developer', 'Erick'),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.warningTint,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        color: AppColors.warning, size: 20),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'This app provides general information only and should '
                        'not replace professional medical advice.',
                        style: AppText.caption.copyWith(
                            color: const Color(0xFF8A5A12), height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                label: 'Close',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text('$label', style: AppText.label),
          const Spacer(),
          Text(value,
              style: AppText.body.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  // --------------------------------------------------------------------------
  // Logout
  // --------------------------------------------------------------------------
  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.dangerTint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.logout_rounded,
                    color: AppColors.danger, size: 30),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Log out', style: AppText.titleLg),
              const SizedBox(height: AppSpacing.sm),
              Text('Are you sure you want to log out?',
                  textAlign: TextAlign.center, style: AppText.bodyMuted),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: 'Cancel',
                      color: AppColors.textSecondary,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Log out',
                      onPressed: _handleLogout,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    try {
      Navigator.of(context).pop(); // close confirm dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      await SupabaseAuthService.logout();

      if (mounted) {
        Navigator.of(context).pop(); // close loader
        Navigator.of(context).pushNamedAndRemoveUntil(
          '/loginform',
          (route) => false,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Logged out successfully'),
            backgroundColor: AppColors.success,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Logout failed: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  void _showDeleteAccountDialog(BuildContext context) {
    final confirmController = TextEditingController();
    bool canDelete = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final bottom = MediaQuery.of(context).viewInsets.bottom;
          return Dialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            child: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg,
                    AppSpacing.lg, AppSpacing.lg + bottom),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: AppColors.dangerTint,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.delete_forever_rounded,
                          color: AppColors.danger, size: 32),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Delete account?', style: AppText.titleLg),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'This permanently deletes your account, profile, and all '
                      'saved chats. This cannot be undone.',
                      textAlign: TextAlign.center,
                      style: AppText.bodyMuted,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Type DELETE to confirm:',
                      style: AppText.label,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: confirmController,
                      textCapitalization: TextCapitalization.characters,
                      style: AppText.body,
                      decoration: const InputDecoration(hintText: 'DELETE'),
                      onChanged: (value) {
                        final ok = value.trim().toUpperCase() == 'DELETE';
                        if (ok != canDelete) {
                          setDialogState(() => canDelete = ok);
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: SecondaryButton(
                            label: 'Cancel',
                            color: AppColors.textSecondary,
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: SizedBox(
                            height: 54,
                            child: ElevatedButton(
                              onPressed: canDelete
                                  ? () {
                                      Navigator.of(context).pop();
                                      _handleDeleteAccount();
                                    }
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.danger,
                                disabledBackgroundColor:
                                    AppColors.danger.withValues(alpha: 0.4),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                ),
                              ),
                              child: const Text('Delete'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _handleDeleteAccount() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    final result = await SupabaseAuthService.deleteAccount();

    if (!mounted) return;
    Navigator.of(context).pop(); // close loader

    if (result.success) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        '/welcome',
        (route) => false,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: AppColors.ink,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  static const String _privacyPolicyUrl = 'https://suvalen.github.io/medibot-privacy/';

  Future<void> _openPrivacyPolicy() async {
    final uri = Uri.parse(_privacyPolicyUrl);
    try {
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the privacy policy')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the privacy policy')),
        );
      }
    }
  }

  // --------------------------------------------------------------------------
  // Build
  // --------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('Settings', style: AppText.titleLg),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadUserProfile,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.xl),
            children: [
              _buildProfileHeader(),
              const SizedBox(height: AppSpacing.lg),
              _sectionLabel('Account'),
              _buildCard([
                _settingRow(
                  icon: Icons.lock_reset_rounded,
                  title: 'Change password',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (context) => const ChangePasswordScreen()),
                  ),
                ),
              ]),
              const SizedBox(height: AppSpacing.md),
              _sectionLabel('About'),
              _buildCard([
                _settingRow(
                  icon: Icons.info_outline_rounded,
                  title: 'About Medi-Bot',
                  onTap: () => _showAboutDialog(context),
                ),
              ]),
              const SizedBox(height: AppSpacing.md),
              _sectionLabel('Legal'),
              _buildCard([
                _settingRow(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy policy',
                  onTap: _openPrivacyPolicy,
                ),
                _settingRow(
                  icon: Icons.health_and_safety_outlined,
                  title: 'Medical disclaimer',
                  onTap: () => MedicalDisclaimer.showAlways(context),
                ),
              ]),
              const SizedBox(height: AppSpacing.lg),
              SecondaryButton(
                label: 'Log out',
                icon: Icons.logout_rounded,
                color: AppColors.danger,
                onPressed: () => _showLogoutDialog(context),
              ),
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: () => _showDeleteAccountDialog(context),
                child: Text(
                  'Delete account',
                  style: AppText.label.copyWith(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    if (_isLoading) {
      return Container(
        height: 92,
        alignment: Alignment.center,
        child: const CircularProgressIndicator(),
      );
    }
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          InitialsAvatar(name: _userName, size: 56),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_userName,
                    style: AppText.titleMd, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(_userEmail,
                    style: AppText.bodyMuted, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding:
          const EdgeInsets.only(left: AppSpacing.xs, bottom: AppSpacing.sm),
      child: Text(text.toUpperCase(),
          style: AppText.caption
              .copyWith(fontWeight: FontWeight.w600, letterSpacing: 0.5)),
    );
  }

  Widget _buildCard(List<Widget> children) {
    final List<Widget> rows = [];
    for (var i = 0; i < children.length; i++) {
      rows.add(children[i]);
      if (i != children.length - 1) {
        rows.add(const Divider(height: 1, color: AppColors.border, indent: 52));
      }
    }
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: rows),
    );
  }

  Widget _settingRow({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md, vertical: 14),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 22),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(title, style: AppText.body)),
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.textHint, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
