// lib/screens/admin/admin_dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';


class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});
  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  DashboardStats? _stats;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final stats = await ApiService.getAdminStats();
      setState(() {
        _stats = stats;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: const Color(AppColors.surface),
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(slivers: [
          // ── Header ─────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 180,
            pinned: true,
            backgroundColor: const Color(AppColors.primary),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(AppColors.primary), Color(0xFF0F172A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(AppColors.gold)
                              .withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.admin_panel_settings,
                            color: Color(AppColors.gold), size: 24),
                      ),
                      const SizedBox(width: 12),
                      Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('YK Academy Admin',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'Poppins')),
                            Text('Welcome, ${auth.user?.name ?? 'Admin'}',
                                style: const TextStyle(
                                    color: Colors.white60, fontSize: 13)),
                          ]),
                    ]),
                  ],
                ),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (_error != null)
                  ErrorBanner(message: _error!, onRetry: _load),
                if (_loading)
                  const ShimmerList(count: 3, itemHeight: 100)
                else if (_stats != null) ...[

                  // ── Stats Grid ──────────────────────────────────
                  Text('Platform Overview',
                      style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.4,
                    children: [
                      // FIX: stat tiles now navigate on tap
                      _StatTile(
                        title: 'Students',
                        value: '${_stats!.totalStudents}',
                        icon: Icons.people_outline,
                        color: const Color(AppColors.primary),
                        onTap: () => context.go('/admin/users'),
                      ),
                      _StatTile(
                        title: 'Courses',
                        value: '${_stats!.totalCourses}',
                        icon: Icons.school_outlined,
                        color: const Color(AppColors.accent),
                        onTap: () => context.go('/admin/courses'),
                      ),
                      _StatTile(
                        title: 'Active Subs',
                        value: '${_stats!.activeSubscriptions}',
                        icon: Icons.card_membership,
                        color: const Color(AppColors.success),
                        onTap: () => context.go('/admin/subscriptions'),
                      ),
                      _StatTile(
                        title: 'Enrollments',
                        value: '${_stats!.totalEnrollments}',
                        icon: Icons.playlist_add_check,
                        color: const Color(AppColors.info),
                        onTap: () => context.go('/admin/courses'),
                      ),
                      _StatTile(
                        title: 'Teachers',
                        value: '${_stats!.totalTeachers}',
                        icon: Icons.person_outline,
                        color: const Color(AppColors.warning),
                        onTap: () => context.go('/admin/users'),
                      ),
                      _StatTile(
                        title: 'Parents',
                        value: '${_stats!.totalParents}',
                        icon: Icons.family_restroom,
                        color: const Color(AppColors.gold),
                        onTap: () => context.go('/admin/users'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),

                  // ── Quick Actions ────────────────────────────────
                  Text('Quick Actions',
                      style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 12),
                  _ActionTile(
                    icon: Icons.people_outline,
                    title: 'Manage Users',
                    subtitle: 'Add, edit, activate/deactivate users',
                    color: const Color(AppColors.primary),
                    onTap: () => context.go('/admin/users'),
                  ),
                  const SizedBox(height: 10),
                  _ActionTile(
                    icon: Icons.school_outlined,
                    title: 'Manage Courses',
                    subtitle: 'View & toggle all courses on the platform',
                    color: const Color(AppColors.accent),
                    onTap: () => context.go('/admin/courses'),
                  ),
                  const SizedBox(height: 10),
                  _ActionTile(
                    icon: Icons.card_membership,
                    title: 'Subscriptions',
                    subtitle: 'View and manage user subscriptions',
                    color: const Color(AppColors.success),
                    onTap: () => context.go('/admin/subscriptions'),
                  ),
                  const SizedBox(height: 10),
                  _ActionTile(
                    icon: Icons.help_outline,
                    title: 'Manage FAQ',
                    subtitle: 'Add and edit frequently asked questions',
                    color: const Color(AppColors.warning),
                    onTap: () => context.go('/admin/faq'),
                  ),
                  _ActionTile(
                    icon: Icons.bar_chart_rounded,
                    title: 'Reports',
                    subtitle: 'Teacher salary, student progress & enrollment reports',
                    color: const Color(AppColors.gold),
                    onTap: () => context.go('/admin/reports'),
                  ),
                  const SizedBox(height: 10),
                  // FIX: /admin/standards now exists in router; links to users
                  _ActionTile(
                    icon: Icons.bar_chart,
                    title: 'Standards & Users',
                    subtitle: 'View users by role, manage accounts',
                    color: const Color(AppColors.info),
                    onTap: () => context.go('/admin/users'),
                  ),
                  const SizedBox(height: 40),
                ],
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

// FIX: _StatTile now accepts onTap so each card navigates correctly
class _StatTile extends StatelessWidget {
  final String title, value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _StatTile({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(AppColors.border)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 10),
          Text(value,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: color,
                  fontFamily: 'Poppins')),
          Text(title,
              style: const TextStyle(
                  fontSize: 11, color: Color(AppColors.textMuted))),
        ]),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final Color color;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(AppColors.border)),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text(title, style: Theme.of(context).textTheme.headlineSmall),
              Text(subtitle,
                  style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
          const Icon(Icons.arrow_forward_ios,
              size: 14, color: Color(AppColors.textMuted)),
        ]),
      ),
    );
  }
}
