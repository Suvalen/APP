import 'package:flutter/material.dart';
import '../widgets/custom_bottom_nav.dart';
import 'chat_screen.dart';
import 'search_content.dart';

/// Main layout with bottom navigation.
///
/// Two tabs only: Chat and Saved Chats. The Profile/Settings screen is NOT a
/// tab — it's reached via the gear icon in each screen's header.
class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _selectedIndex = 0;

  final List<Widget> _pages = const [
    ChatScreen(),    // Chat interface
    SearchContent(), // Saved chats / archive
  ];

  void _onNavTap(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: _pages,
        ),
      ),
      bottomNavigationBar: CustomBottomNav(
        currentIndex: _selectedIndex,
        onTap: _onNavTap,
      ),
    );
  }
}