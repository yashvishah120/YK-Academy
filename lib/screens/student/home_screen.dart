// lib/screens/student/home_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';

class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key});
  @override State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  List<Enrollment> _enrollments = [];
  bool _loading = true;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final data = await ApiService.getMyEnrollments();
      if (mounted) setState(() { _enrollments = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user!;
    final sub  = auth.subscription;

    return Scaffold(
      backgroundColor: const Color(AppColors.surface),
      body: RefreshIndicator(onRefresh: _load, child: CustomScrollView(slivers: [
        SliverAppBar(
          expandedHeight: 200, pinned: true,
          backgroundColor: const Color(AppColors.primary),
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(gradient: LinearGradient(
                colors: [Color(AppColors.primary), Color(AppColors.primaryLight)],
                begin: Alignment.topLeft, end: Alignment.bottomRight)),
              padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end, children: [
                Text('Hello, ${user.firstname}! 👋',
                    style: const TextStyle(color: Colors.white, fontSize: 24,
                        fontWeight: FontWeight.w700, fontFamily: 'Poppins')),
                const SizedBox(height: 4),
                Text(sub?.isActive == true
                    ? '${sub!.type.toUpperCase()} · ${sub.daysRemaining} days left'
                    : 'Subscribe to unlock all courses',
                    style: TextStyle(color: sub?.isActive == true
                        ? const Color(AppColors.gold) : Colors.white60, fontSize: 13)),
                if (sub?.isActive != true) ...[
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () => context.go('/subscription'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(color: const Color(AppColors.accent),
                          borderRadius: BorderRadius.circular(20)),
                      child: const Text('Subscribe Now →',
                          style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ]),
            ),
          ),
          actions: [
            Padding(padding: const EdgeInsets.only(right: 12), child: CircleAvatar(
              radius: 18, backgroundColor: const Color(AppColors.accent),
              child: Text(user.name[0].toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)))),
          ],
        ),

        SliverPadding(
          padding: const EdgeInsets.all(20),
          sliver: SliverList(delegate: SliverChildListDelegate([
            // === START LEARNING CTA ===
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(AppColors.accent), Color(0xFFFF8C5A)],
                    begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Start Learning', style: TextStyle(color: Colors.white, fontSize: 18,
                      fontWeight: FontWeight.w700, fontFamily: 'Poppins')),
                  const SizedBox(height: 4),
                  const Text('Browse by Board → Class → Subject',
                      style: TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => context.go('/browse'),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white, foregroundColor: const Color(AppColors.accent),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10)),
                    child: const Text('Browse Courses', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ])),
                const Text('📚', style: TextStyle(fontSize: 60)),
              ]),
            ),
            const SizedBox(height: 24),

            // Board quick-select
            Text('Quick Select Board', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Row(children: [
              _BoardChip('GSEB', const Color(0xFFFF6B35), () => context.go('/browse')),
              const SizedBox(width: 8),
              _BoardChip('CBSE', const Color(0xFF3B82F6), () => context.go('/browse')),
              const SizedBox(width: 8),
              _BoardChip('ICSE', const Color(0xFF22C55E), () => context.go('/browse')),
            ]),
            const SizedBox(height: 24),

            // Continue learning
            if (_loading) const ShimmerList(count: 2)
            else if (_enrollments.isNotEmpty) ...[
              SectionHeader(title: 'Continue Learning', actionLabel: 'View all',
                  onAction: () => context.go('/my-courses')),
              const SizedBox(height: 12),
              ..._enrollments.take(3).map((e) => GestureDetector(
                onTap: () => context.go('/courses/${e.courseId}'),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(AppColors.border))),
                  child: Row(children: [
                    Container(width: 48, height: 48, decoration: BoxDecoration(
                        color: const Color(AppColors.primaryLight), borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.play_arrow, color: Colors.white)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(e.course?['title'] ?? 'Course', style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Row(children: [
                        Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(value: e.progress / 100,
                                backgroundColor: const Color(AppColors.border),
                                valueColor: const AlwaysStoppedAnimation<Color>(Color(AppColors.accent)),
                                minHeight: 4))),
                        const SizedBox(width: 8),
                        Text('${e.progress.toInt()}%', style: const TextStyle(
                            fontSize: 11, color: Color(AppColors.accent), fontWeight: FontWeight.w600)),
                      ]),
                    ])),
                    const Icon(Icons.arrow_forward_ios, size: 14, color: Color(AppColors.textMuted)),
                  ]),
                ),
              )),
            ],
          ])),
        ),
      ])),
    );
  }
}

class _BoardChip extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _BoardChip(this.label, this.color, this.onTap);

  @override
  Widget build(BuildContext context) => Expanded(child: GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.3))),
      child: Center(child: Text(label, style: TextStyle(color: color,
          fontWeight: FontWeight.w800, fontSize: 15, fontFamily: 'Poppins'))),
    ),
  ));
}
