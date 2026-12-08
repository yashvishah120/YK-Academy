// lib/screens/student/student_shell.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_config.dart';

class StudentShell extends StatelessWidget {
  final Widget child;
  const StudentShell({super.key, required this.child});

  static const _tabs = [
    (path: '/home',       icon: Icons.home_outlined,           activeIcon: Icons.home,            label: 'Home'),
    (path: '/browse',     icon: Icons.explore_outlined,        activeIcon: Icons.explore,         label: 'Browse'),
    (path: '/my-courses', icon: Icons.video_library_outlined,  activeIcon: Icons.video_library,   label: 'My Courses'),
    (path: '/profile',    icon: Icons.person_outline,          activeIcon: Icons.person,          label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    int currentIndex = _tabs.indexWhere((t) => location.startsWith(t.path));
    if (currentIndex < 0) currentIndex = 0;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: MediaQuery(
        data: MediaQuery.of(context).copyWith(
          padding: MediaQuery.of(context).padding.copyWith(bottom: 0),
        ),
        child: child,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (i) => context.go(_tabs[i].path),
        backgroundColor: Colors.white,
        indicatorColor: const Color(AppColors.accent).withValues(alpha: 0.12),
        destinations: _tabs.map((t) => NavigationDestination(
          icon: Icon(t.icon), selectedIcon: Icon(t.activeIcon, color: const Color(AppColors.accent)),
          label: t.label,
        )).toList(),
      ),
    );
  }
}
