import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_buttons.dart';

/// Welcome page — logo + Login / Sign up buttons. First screen after splash.
///
/// Uses the black auth scheme (AuthColors). Adaptive: content is capped at a
/// max width and centered, so it looks right on phones and doesn't stretch
/// awkwardly on tablets.
class LoginScreen extends StatelessWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AuthColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 40),

                  // Logo — contained (no cropping), scales with screen but
                  // capped so it doesn't get huge on tablets.
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final logoSize =
                          (constraints.maxWidth * 0.8).clamp(220.0, 340.0);
                      return Image.asset(
                        'assets/images/FullLogo_Transparent.png',
                        width: logoSize,
                        height: logoSize,
                        fit: BoxFit.contain,
                      );
                    },
                  ),

                  const SizedBox(height: 48),

                  AuthPrimaryButton(
                    label: 'Log in',
                    onPressed: () =>
                        Navigator.of(context).pushNamed('/loginform'),
                  ),
                  const SizedBox(height: 16),
                  AuthSecondaryButton(
                    label: 'Sign up',
                    onPressed: () =>
                        Navigator.of(context).pushNamed('/register'),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}