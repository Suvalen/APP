import 'package:flutter/material.dart';
import '../welcome_page/welcome_home.dart';
import '../widgets/medical_disclaimer.dart';

// Standalone welcome home screen shown after login
// Contains the HomeContent widget with "Get Started" button
class WelcomeHomeScreen extends StatefulWidget {
  const WelcomeHomeScreen({super.key});

  @override
  State<WelcomeHomeScreen> createState() => _WelcomeHomeScreenState();
}

class _WelcomeHomeScreenState extends State<WelcomeHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      MedicalDisclaimer.showIfNeeded(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: HomeContent(),
      ),
    );
  }
}
