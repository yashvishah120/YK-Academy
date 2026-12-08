// lib/screens/teacher/teacher_shell.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';


class TeacherShell extends StatelessWidget {
  final Widget child;
  const TeacherShell({super.key, required this.child});

  static const _tabs = [
    (path: '/teacher',          icon: Icons.dashboard_outlined,  activeIcon: Icons.dashboard,      label: 'Dashboard'),
    (path: '/teacher/courses',  icon: Icons.video_library_outlined, activeIcon: Icons.video_library, label: 'My Courses'),
    (path: '/teacher/profile',  icon: Icons.person_outline,      activeIcon: Icons.person,         label: 'Profile'),
  ];

  int _selectedIndex(BuildContext context) {
    final loc = GoRouterState.of(context).uri.toString();
    // Exact match for /teacher dashboard to avoid swallowing sub-paths
    if (loc == '/teacher' || loc == '/teacher/') return 0;
    for (int i = _tabs.length - 1; i >= 1; i--) {
      if (loc.startsWith(_tabs[i].path)) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: MediaQuery(
        data: MediaQuery.of(context).copyWith(
          padding: MediaQuery.of(context).padding.copyWith(bottom: 0),
        ),
        child: child,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex(context),
        onTap: (i) => context.go(_tabs[i].path),
        items: _tabs.map((t) => BottomNavigationBarItem(
          icon: Icon(t.icon), activeIcon: Icon(t.activeIcon), label: t.label,
        )).toList(),
      ),
    );
  }
}