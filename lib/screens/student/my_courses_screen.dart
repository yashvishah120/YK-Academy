// lib/screens/student/my_courses_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';

class MyCoursesScreen extends StatefulWidget {
  const MyCoursesScreen({super.key});
  @override State<MyCoursesScreen> createState() => _MyCoursesScreenState();
}

class _MyCoursesScreenState extends State<MyCoursesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  List<Enrollment> _enrollments = [];
  List<Map<String, dynamic>> _quizResults = [];
  List<CourseCertificate> _certificates = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _load();
  }

  @override void dispose() { _tabs.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      // Each future handles its own error so one failing API doesn't
      // blank the other two tabs.
      final enrollFuture = ApiService.getMyEnrollments().catchError((e) {
        debugPrint('Enrollments load error: $e');
        return <Enrollment>[];
      });
      final quizFuture = ApiService.getMyQuizResults().catchError((e) {
        debugPrint('Quiz results load error: $e');
        return <Map<String, dynamic>>[];
      });
      final certFuture = ApiService.getMyCertificates().catchError((e) {
        debugPrint('Certificates load error: $e');
        return <CourseCertificate>[];
      });

      final results = await Future.wait([enrollFuture, quizFuture, certFuture]);
      if (!mounted) return;
      setState(() {
        _enrollments  = results[0] as List<Enrollment>;
        _quizResults  = results[1] as List<Map<String, dynamic>>;
        _certificates = results[2] as List<CourseCertificate>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Summary stats
    final total = _enrollments.length;
    final completed = _enrollments.where((e) => e.progress >= 100).length;
    final avgProg = total == 0 ? 0.0
        : _enrollments.map((e) => e.progress).reduce((a, b) => a + b) / total;
    final qPassed = _quizResults.where((q) => q['passed'] == true).length;

    return Scaffold(
      backgroundColor: const Color(AppColors.surface),
      appBar: AppBar(
        title: const Text('My Learning'),
        backgroundColor: const Color(AppColors.primary),
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: const Color(AppColors.gold),
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(icon: Icon(Icons.book_outlined), text: 'Courses'),
            Tab(icon: Icon(Icons.quiz_outlined), text: 'Quiz Results'),
            Tab(icon: Icon(Icons.workspace_premium_outlined), text: 'Certificates'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorBanner(message: _error!, onRetry: _load)
              : Column(children: [
                  // Stats bar
                  Container(
                    color: const Color(AppColors.primary),
                    padding: const EdgeInsets.fromLTRB(0, 0, 0, 16),
                    child: Row(children: [
                      _stat('$total', 'Enrolled'),
                      _vline(),
                      _stat('${avgProg.toInt()}%', 'Avg Progress'),
                      _vline(),
                      _stat('$completed', 'Completed'),
                      _vline(),
                      _stat('$qPassed', 'Quizzes Passed'),
                    ]),
                  ),
                  Expanded(child: RefreshIndicator(
                    onRefresh: _load,
                    child: TabBarView(controller: _tabs, children: [
                      _CoursesTab(enrollments: _enrollments),
                      _QuizTab(quizResults: _quizResults),
                      _CertificatesTab(certificates: _certificates),
                    ]),
                  )),
                ]),
    );
  }

  Widget _stat(String val, String lbl) => Expanded(child: Column(children: [
    Text(val, style: const TextStyle(color: Colors.white, fontSize: 20,
        fontWeight: FontWeight.w800, fontFamily: 'Poppins')),
    Text(lbl, style: const TextStyle(color: Colors.white60, fontSize: 10)),
  ]));
  Widget _vline() => Container(width: 1, height: 32, color: Colors.white24,
      margin: const EdgeInsets.symmetric(horizontal: 4));
}


// ── Progress Chart ─────────────────────────────────────────────────────────────
class _ProgressChartBar extends StatelessWidget {
  final String label;
  final double value;   // 0–100
  final Color color;
  const _ProgressChartBar({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        SizedBox(width: 110,
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Color(AppColors.textSecondary)))),
        const SizedBox(width: 8),
        Expanded(
          child: Stack(children: [
            Container(height: 18,
                decoration: BoxDecoration(
                  color: const Color(AppColors.border),
                  borderRadius: BorderRadius.circular(4))),
            FractionallySizedBox(
              widthFactor: (value / 100).clamp(0.0, 1.0),
              child: Container(height: 18,
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
            ),
          ]),
        ),
        const SizedBox(width: 8),
        SizedBox(width: 36,
          child: Text('${value.toInt()}%',
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color))),
      ]),
    );
  }
}

class _StudentProgressChart extends StatelessWidget {
  final List<Enrollment> enrollments;
  const _StudentProgressChart({required this.enrollments});

  @override
  Widget build(BuildContext context) {
    if (enrollments.isEmpty) return const SizedBox.shrink();
    final notStarted  = enrollments.where((e) => e.progress == 0).length;
    final inProgress  = enrollments.where((e) => e.progress > 0 && e.progress < 100).length;
    final completed   = enrollments.where((e) => e.progress >= 100).length;
    final total       = enrollments.length;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(AppColors.border)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.bar_chart_rounded, size: 18, color: Color(AppColors.primary)),
          const SizedBox(width: 6),
          const Text('Progress Overview',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14,
                  color: Color(AppColors.textPrimary))),
          const Spacer(),
          Text('$total courses',
              style: const TextStyle(fontSize: 12, color: Color(AppColors.textMuted))),
        ]),
        const SizedBox(height: 14),
        _ProgressChartBar(
          label: '✅ Completed',
          value: total > 0 ? (completed / total * 100) : 0,
          color: const Color(AppColors.success),
        ),
        _ProgressChartBar(
          label: '▶ In Progress',
          value: total > 0 ? (inProgress / total * 100) : 0,
          color: const Color(AppColors.warning),
        ),
        _ProgressChartBar(
          label: '⏸ Not Started',
          value: total > 0 ? (notStarted / total * 100) : 0,
          color: const Color(AppColors.accent),
        ),
        const SizedBox(height: 12),
        // Individual course bars
        const Divider(),
        const Text('Per-Course Progress',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                color: Color(AppColors.textSecondary))),
        const SizedBox(height: 8),
        ...enrollments.map((e) {
          final prog = e.progress;
          final color = prog >= 100 ? const Color(AppColors.success)
              : prog >= 60 ? const Color(AppColors.warning)
              : const Color(AppColors.accent);
          final title = e.course?['title'] ?? 'Course ${e.courseId}';
          return _ProgressChartBar(label: title, value: prog, color: color);
        }),
      ]),
    );
  }
}

// ── Courses Tab ───────────────────────────────────────────────────────────────
class _CoursesTab extends StatelessWidget {
  final List<Enrollment> enrollments;
  const _CoursesTab({required this.enrollments});

  @override
  Widget build(BuildContext context) {
    if (enrollments.isEmpty) {
      return EmptyState(
      icon: Icons.book_outlined,
      title: 'No courses yet',
      subtitle: 'Enroll in courses to start learning',
      actionLabel: 'Browse Courses',
      onAction: () => context.go('/browse'),
    );
    }

    return CustomScrollView(slivers: [
      SliverToBoxAdapter(child: _StudentProgressChart(enrollments: enrollments)),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        sliver: SliverList(delegate: SliverChildBuilderDelegate(
          (_, i) {
        final e = enrollments[i];
        final prog = e.progress;
        final Color pc = prog >= 100 ? const Color(AppColors.success)
            : prog >= 60 ? const Color(AppColors.warning)
            : const Color(AppColors.accent);

        return GestureDetector(
          onTap: () => context.go('/courses/${e.courseId}'),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(AppColors.border)),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 6, offset: const Offset(0, 2))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 46, height: 46,
                  decoration: BoxDecoration(
                    color: const Color(AppColors.primaryLight),
                    borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.play_arrow, color: Colors.white, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(e.course?['title'] ?? 'Course ${e.courseId}',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  _statusBadge(prog),
                ])),
                Text('${prog.toInt()}%',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: pc)),
              ]),
              const SizedBox(height: 12),
              ClipRRect(borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: prog / 100, minHeight: 8,
                    backgroundColor: const Color(AppColors.border),
                    valueColor: AlwaysStoppedAnimation<Color>(pc),
                  )),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(prog >= 100 ? 'Course completed 🎉'
                    : prog > 0 ? 'Keep going!'
                    : 'Start learning →',
                    style: TextStyle(fontSize: 12, color: pc, fontWeight: FontWeight.w600)),
                const Icon(Icons.arrow_forward_ios, size: 13, color: Color(AppColors.textMuted)),
              ]),
            ]),
          ),
        );
          },
          childCount: enrollments.length,
        )),
      ),
    ]);
  }

  Widget _statusBadge(double prog) {
    final label = prog >= 100 ? 'Completed' : prog > 0 ? 'In Progress' : 'Not Started';
    final color = prog >= 100 ? const Color(AppColors.success)
        : prog > 0 ? const Color(AppColors.warning)
        : const Color(AppColors.textMuted);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(6)),
      child: Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
    );
  }
}

// ── Quiz Results Tab ──────────────────────────────────────────────────────────
class _QuizTab extends StatelessWidget {
  final List<Map<String, dynamic>> quizResults;
  const _QuizTab({required this.quizResults});

  @override
  Widget build(BuildContext context) {
    if (quizResults.isEmpty) {
      return const EmptyState(
      icon: Icons.quiz_outlined,
      title: 'No quiz attempts yet',
      subtitle: 'Complete chapter videos to unlock quizzes',
    );
    }

    final passed = quizResults.where((q) => q['passed'] == true).length;
    final total  = quizResults.length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Summary card
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(AppColors.primary), Color(0xFF1E3A5F)]),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(children: [
            const Icon(Icons.emoji_events, color: Color(AppColors.gold), size: 36),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Quiz Performance', style: TextStyle(color: Colors.white,
                  fontWeight: FontWeight.w700, fontSize: 15)),
              Text('$passed out of $total quizzes passed',
                  style: const TextStyle(color: Colors.white70, fontSize: 13)),
            ])),
            Column(children: [
              Text('${total == 0 ? 0 : (passed * 100 / total).toInt()}%',
                  style: const TextStyle(color: Color(AppColors.gold),
                      fontWeight: FontWeight.w800, fontSize: 26)),
              const Text('Pass Rate', style: TextStyle(color: Colors.white60, fontSize: 11)),
            ]),
          ]),
        ),
        ...quizResults.map((q) => _QuizCard(quiz: q)),
      ],
    );
  }
}

class _QuizCard extends StatelessWidget {
  final Map<String, dynamic> quiz;
  const _QuizCard({required this.quiz});

  @override
  Widget build(BuildContext context) {
    final passed  = quiz['passed'] == true;
    final pct     = ((quiz['percentage'] ?? 0) as num).toDouble();
    final score   = quiz['score'] ?? 0;
    final total   = quiz['total'] ?? 0;
    final title   = quiz['quiz_title'] ?? quiz['chapter_title'] ?? 'Quiz';
    final course  = quiz['course_title'] ?? '';
    final date    = (quiz['attempted_at'] ?? quiz['created_at'] ?? '').toString().split('T').first;

    final Color c = passed ? const Color(AppColors.success) : const Color(AppColors.error);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.withValues(alpha: 0.25)),
      ),
      child: Row(children: [
        Container(width: 42, height: 42,
            decoration: BoxDecoration(color: c, shape: BoxShape.circle),
            child: Icon(passed ? Icons.check : Icons.close, color: Colors.white, size: 20)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          if (course.isNotEmpty)
            Text(course, style: const TextStyle(fontSize: 11, color: Color(AppColors.textMuted))),
          if (date.isNotEmpty)
            Text(date, style: const TextStyle(fontSize: 11, color: Color(AppColors.textMuted))),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('$score / $total',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: c)),
          Text('${pct.toInt()}%',
              style: const TextStyle(fontSize: 11, color: Color(AppColors.textMuted))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: c.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(4)),
            child: Text(passed ? 'PASSED' : 'FAILED',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: c)),
          ),
        ]),
      ]),
    );
  }
}

// ── Certificates Tab ──────────────────────────────────────────────────────────
class _CertificatesTab extends StatelessWidget {
  final List<CourseCertificate> certificates;
  const _CertificatesTab({required this.certificates});

  String _formatDate(String raw) {
    try {
      final dt = DateTime.parse(raw);
      const months = ['Jan','Feb','Mar','Apr','May','Jun',
                      'Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return raw.split('T').first;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (certificates.isEmpty) {
      return const EmptyState(
        icon: Icons.workspace_premium_outlined,
        title: 'No certificates yet',
        subtitle: 'Complete all chapter quizzes in a course to earn a certificate',
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Summary header
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0D1B4B), Color(0xFF1E3A8A)],
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(children: [
            const Icon(Icons.workspace_premium, color: Color(AppColors.gold), size: 36),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Your Certificates',
                  style: TextStyle(color: Colors.white,
                      fontWeight: FontWeight.w700, fontSize: 15, fontFamily: 'Poppins')),
              Text('${certificates.length} certificate${certificates.length == 1 ? '' : 's'} earned',
                  style: const TextStyle(color: Colors.white70, fontSize: 13, fontFamily: 'Poppins')),
            ])),
            Column(children: [
              Text('${certificates.length}',
                  style: const TextStyle(color: Color(AppColors.gold),
                      fontWeight: FontWeight.w800, fontSize: 26, fontFamily: 'Poppins')),
              const Text('Earned', style: TextStyle(color: Colors.white60, fontSize: 11)),
            ]),
          ]),
        ),

        ...certificates.map((cert) => GestureDetector(
          onTap: () => context.push('/certificate', extra: cert),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(AppColors.gold).withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(AppColors.gold).withValues(alpha: 0.35)),
              boxShadow: [BoxShadow(
                color: const Color(AppColors.gold).withValues(alpha: 0.08),
                blurRadius: 8, offset: const Offset(0, 3),
              )],
            ),
            child: Row(children: [
              Container(
                width: 48, height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(AppColors.gold), Color(0xFFE6AC00)],
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.emoji_events_rounded, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(cert.courseTitle ?? 'Course',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14,
                        color: Color(AppColors.textPrimary), fontFamily: 'Poppins'),
                    maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Text('Issued on ${_formatDate(cert.issuedAt)}',
                    style: const TextStyle(fontSize: 11,
                        color: Color(AppColors.textMuted), fontFamily: 'Poppins')),
                const SizedBox(height: 3),
                Text('ID: YK-${cert.id.toString().padLeft(6, '0')}',
                    style: const TextStyle(fontSize: 11,
                        color: Color(AppColors.textMuted), fontFamily: 'Poppins')),
              ])),
              Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(AppColors.gold).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('VIEW',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800,
                          color: Color(AppColors.gold), fontFamily: 'Poppins')),
                ),
                const SizedBox(height: 4),
                const Icon(Icons.arrow_forward_ios, size: 12, color: Color(AppColors.textMuted)),
              ]),
            ]),
          ),
        )),
      ],
    );
  }
}
