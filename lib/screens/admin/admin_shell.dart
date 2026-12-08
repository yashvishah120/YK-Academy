// lib/screens/admin/admin_shell.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../config/app_config.dart';

class AdminShell extends StatelessWidget {
  final Widget child;
  const AdminShell({super.key, required this.child});

  static const _tabs = [
    (path: '/admin',               icon: Icons.dashboard_outlined,      activeIcon: Icons.dashboard,         label: 'Dashboard'),
    (path: '/admin/users',         icon: Icons.people_outline,           activeIcon: Icons.people,            label: 'Users'),
    (path: '/admin/courses',       icon: Icons.school_outlined,          activeIcon: Icons.school,            label: 'Courses'),
    (path: '/admin/subscriptions', icon: Icons.card_membership_outlined, activeIcon: Icons.card_membership,   label: 'Subs'),
    (path: '/admin/reports',       icon: Icons.bar_chart_outlined,       activeIcon: Icons.bar_chart,         label: 'Reports'),
    (path: '/admin/profile',       icon: Icons.person_outline,           activeIcon: Icons.person,            label: 'Profile'),
  ];

  int _selectedIndex(BuildContext context) {
    final loc = GoRouterState.of(context).uri.toString();
    if (loc == '/admin' || loc == '/admin/') return 0;
    for (int i = _tabs.length - 1; i >= 1; i--) {
      if (loc.startsWith(_tabs[i].path)) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final sel = _selectedIndex(context);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: MediaQuery(
        data: MediaQuery.of(context).copyWith(
          padding: MediaQuery.of(context).padding.copyWith(bottom: 0),
        ),
        child: child,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: sel,
        onDestinationSelected: (i) => context.go(_tabs[i].path),
        backgroundColor: Colors.white,
        indicatorColor: const Color(AppColors.primary).withValues(alpha: 0.12),
        destinations: _tabs.map((t) => NavigationDestination(
          icon: Icon(t.icon),
          selectedIcon: Icon(t.activeIcon, color: const Color(AppColors.primary)),
          label: t.label,
        )).toList(),
      ),
    );
  }
}
