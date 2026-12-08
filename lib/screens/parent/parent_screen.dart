// lib/screens/parent/parent_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';

class ParentScreen extends StatefulWidget {
  const ParentScreen({super.key});
  @override State<ParentScreen> createState() => _ParentScreenState();
}

class _ParentScreenState extends State<ParentScreen> {
  List<User> _children = [];
  Map<int, List<Enrollment>> _enrollments = {};
  Map<int, List<Map<String, dynamic>>> _quizResults = {};
  bool _loading = true;
  String? _error;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final children = await ApiService.getMyChildren();
      final enrollMap = <int, List<Enrollment>>{};
      final quizMap   = <int, List<Map<String, dynamic>>>{};
      for (final child in children) {
        try { enrollMap[child.id] = await ApiService.getStudentEnrollments(child.id); }
        catch (_) { enrollMap[child.id] = []; }
        try { quizMap[child.id] = await ApiService.getChildQuizResults(child.id); }
        catch (_) { quizMap[child.id] = []; }
      }
      if (!mounted) return;
      setState(() {
        _children = children; _enrollments = enrollMap;
        _quizResults = quizMap; _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user!;
    return Scaffold(
      backgroundColor: const Color(AppColors.surface),
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(slivers: [
          SliverAppBar(
            expandedHeight: 150, pinned: true,
            backgroundColor: const Color(AppColors.primary),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(gradient: LinearGradient(
                    colors: [Color(AppColors.primary), Color(0xFF1E3A5F)],
                    begin: Alignment.topLeft, end: Alignment.bottomRight)),
                padding: const EdgeInsets.fromLTRB(20, 60, 20, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end, children: [
                      const Row(children: [
                        Icon(Icons.family_restroom, color: Color(AppColors.gold), size: 26),
                        SizedBox(width: 10),
                        Text('Parent Dashboard', style: TextStyle(color: Colors.white,
                            fontSize: 20, fontWeight: FontWeight.w700, fontFamily: 'Poppins')),
                      ]),
                      const SizedBox(height: 4),
                      Text('Welcome, ${user.name}', overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white60, fontSize: 13)),
                    ]),
              ),
            ),
            actions: [
              IconButton(icon: const Icon(Icons.logout, color: Colors.white),
                  onPressed: () async => await auth.logout()),
            ],
          ),

          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(delegate: SliverChildListDelegate([
              if (_error != null) ErrorBanner(message: _error!, onRetry: _load),
              if (_loading)
                const ShimmerList(count: 3, itemHeight: 160)
              else if (_children.isEmpty)
                _NoChildrenCard(userId: user.id)
              else ...[
                  Text('My Children (${_children.length})',
                      style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 4),
                  const Text('Tap a child card to expand their full progress report',
                      style: TextStyle(fontSize: 12, color: Color(AppColors.textMuted))),
                  const SizedBox(height: 14),
                  ..._children.map((child) => _ChildCard(
                    child: child,
                    enrollments: _enrollments[child.id] ?? [],
                    quizResults: _quizResults[child.id] ?? [],
                  )),
                ],
            ])),
          ),
        ]),
      ),
    );
  }
}

// ── No Children placeholder ──────────────────────────────────────────────────
class _NoChildrenCard extends StatelessWidget {
  final int userId;
  const _NoChildrenCard({required this.userId});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(AppColors.border))),
    child: Column(children: [
      const Icon(Icons.people_outline, size: 48, color: Color(AppColors.textMuted)),
      const SizedBox(height: 12),
      const Text('No children linked yet',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
      const SizedBox(height: 8),
      const Text('Ask your child to register using your Parent ID below.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(AppColors.textSecondary), fontSize: 13)),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: const Color(AppColors.accent).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.badge_outlined, color: Color(AppColors.accent)),
          const SizedBox(width: 8),
          Text('Your Parent ID: $userId',
              style: const TextStyle(color: Color(AppColors.accent),
                  fontWeight: FontWeight.w700, fontSize: 16)),
        ]),
      ),
    ]),
  );
}

// ── Child Card (expandable) ──────────────────────────────────────────────────
class _ChildCard extends StatefulWidget {
  final User child;
  final List<Enrollment> enrollments;
  final List<Map<String, dynamic>> quizResults;
  const _ChildCard({required this.child, required this.enrollments, required this.quizResults});
  @override State<_ChildCard> createState() => _ChildCardState();
}

class _ChildCardState extends State<_ChildCard> {
  bool _expanded = false;
  int _tab = 0; // 0=courses, 1=quizzes

  @override
  Widget build(BuildContext context) {
    final child = widget.child;
    final enroll = widget.enrollments;
    final quizzes = widget.quizResults;

    final avgProgress = enroll.isEmpty ? 0.0
        : enroll.map((e) => e.progress).reduce((a, b) => a + b) / enroll.length;
    final quizPassed = quizzes.where((q) => q['passed'] == true).length;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(AppColors.border)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header tap to expand
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
            Row(children: [
              CircleAvatar(radius: 26, backgroundColor: const Color(AppColors.primary),
                  child: Text(child.name[0].toUpperCase(),
                      style: const TextStyle(color: Colors.white,
                          fontWeight: FontWeight.w700, fontSize: 20))),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(child.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                Text(child.email, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                if (child.standard != null || child.board != null)
                  Text('${child.board ?? ""} · Class ${child.standard ?? ""}',
                      style: const TextStyle(fontSize: 12,
                          color: Color(AppColors.accent), fontWeight: FontWeight.w600)),
                if (child.parentId != null)
                  Text('Parent ID linked ✓',
                      style: const TextStyle(fontSize: 11, color: Color(AppColors.success))),
              ])),
              Icon(_expanded ? Icons.expand_less : Icons.expand_more,
                  color: const Color(AppColors.textMuted)),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              _summaryChip(Icons.book_outlined, '${enroll.length}', 'Courses',
                  const Color(AppColors.primary)),
              const SizedBox(width: 8),
              _summaryChip(Icons.trending_up_outlined, '${avgProgress.toInt()}%', 'Progress',
                  const Color(AppColors.accent)),
              const SizedBox(width: 8),
              _summaryChip(Icons.quiz_outlined, '$quizPassed/${quizzes.length}', 'Quizzes Passed',
                  const Color(AppColors.success)),
            ]),
          ])),
        ),

        // Expanded detail — FIX: no Flexible inside Column, use shrinkWrap ListView
        if (_expanded) ...[
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(children: [
              _tabBtn('Courses', 0),
              const SizedBox(width: 8),
              _tabBtn('Quiz Results', 1),
            ]),
          ),
          const SizedBox(height: 8),
          // KEY FIX: render content inline without Flexible/Expanded
          if (_tab == 0)
            _CoursesTab(enrollments: enroll)
          else
            _QuizTab(quizResults: quizzes),
          const SizedBox(height: 12),
        ],
      ]),
    );
  }

  Widget _tabBtn(String label, int idx) {
    final sel = _tab == idx;
    return GestureDetector(
      onTap: () => setState(() => _tab = idx),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: sel ? const Color(AppColors.primary) : const Color(AppColors.surface),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: sel ? const Color(AppColors.primary) : const Color(AppColors.border)),
        ),
        child: Text(label, style: TextStyle(
          fontSize: 12, fontWeight: FontWeight.w600,
          color: sel ? Colors.white : const Color(AppColors.textSecondary),
        )),
      ),
    );
  }

  Widget _summaryChip(IconData icon, String val, String lbl, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
      child: Column(children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(height: 4),
        Text(val, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: color)),
        Text(lbl, style: const TextStyle(fontSize: 10, color: Color(AppColors.textMuted))),
      ]),
    ),
  );
}

// ── Courses tab — FIX: no Flexible, pure Column + shrinkWrap ListView ────────
class _CoursesTab extends StatelessWidget {
  final List<Enrollment> enrollments;
  const _CoursesTab({required this.enrollments});

  @override
  Widget build(BuildContext context) {
    if (enrollments.isEmpty) return const Padding(
      padding: EdgeInsets.all(16),
      child: Text('Not enrolled in any courses yet.',
          style: TextStyle(color: Color(AppColors.textMuted))),
    );

    final completed  = enrollments.where((e) => e.progress >= 100).length;
    final inProgress = enrollments.where((e) => e.progress > 0 && e.progress < 100).length;
    final notStarted = enrollments.where((e) => e.progress == 0).length;
    final avgProg    = enrollments.map((e) => e.progress).reduce((a, b) => a + b) / enrollments.length;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Mini summary bar
      Container(
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(AppColors.primary).withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(AppColors.primary).withValues(alpha: 0.15)),
        ),
        child: Row(children: [
          _miniStat('${avgProg.toInt()}%', 'Avg', const Color(AppColors.accent)),
          _miniStat('$completed', 'Done ✅', const Color(AppColors.success)),
          _miniStat('$inProgress', 'Active ▶', const Color(AppColors.warning)),
          _miniStat('$notStarted', 'New ⏸', const Color(AppColors.textMuted)),
        ]),
      ),
      // Course list — shrinkWrap so it doesn't need parent height
      ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: enrollments.length,
        itemBuilder: (_, i) {
          final e    = enrollments[i];
          final prog = e.progress;
          final Color pc = prog >= 80 ? const Color(AppColors.success)
              : prog >= 40 ? const Color(AppColors.warning)
              : const Color(AppColors.accent);

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(AppColors.surface), borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(AppColors.border)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.menu_book_outlined, size: 18, color: Color(AppColors.primary)),
                const SizedBox(width: 8),
                Expanded(child: Text(e.course?['title'] ?? 'Course ${e.courseId}',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    overflow: TextOverflow.ellipsis)),
                Text('${prog.toInt()}%',
                    style: TextStyle(fontWeight: FontWeight.w800, color: pc, fontSize: 14)),
              ]),
              const SizedBox(height: 8),
              ClipRRect(borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: prog / 100, minHeight: 6,
                    backgroundColor: const Color(AppColors.border),
                    valueColor: AlwaysStoppedAnimation<Color>(pc),
                  )),
              const SizedBox(height: 6),
              _tag(prog >= 100 ? '✅ Completed' : prog > 0 ? '▶ In Progress' : '⏸ Not Started',
                  prog >= 100 ? const Color(AppColors.success) : const Color(AppColors.textMuted)),
            ]),
          );
        },
      ),
    ]);
  }

  Widget _miniStat(String val, String lbl, Color color) => Expanded(
    child: Column(children: [
      Text(val, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: color)),
      Text(lbl, style: const TextStyle(fontSize: 10, color: Color(AppColors.textMuted))),
    ]),
  );

  Widget _tag(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6)),
    child: Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
  );
}

// ── Quiz results tab ─────────────────────────────────────────────────────────
class _QuizTab extends StatelessWidget {
  final List<Map<String, dynamic>> quizResults;
  const _QuizTab({required this.quizResults});

  @override
  Widget build(BuildContext context) {
    if (quizResults.isEmpty) return const Padding(
      padding: EdgeInsets.all(16),
      child: Text('No quiz attempts yet.',
          style: TextStyle(color: Color(AppColors.textMuted))),
    );

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: quizResults.length,
      itemBuilder: (_, i) {
        final q      = quizResults[i];
        final passed = q['passed'] == true;
        final pct    = ((q['percentage'] ?? 0) as num).toDouble();
        final score  = q['score'] ?? 0;
        final total  = q['total'] ?? 0;
        final title  = q['quiz_title'] ?? q['chapter_title'] ?? 'Quiz';
        final course = q['course_title'] ?? '';
        final date   = q['attempted_at'] ?? q['created_at'] ?? '';

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: passed
                ? const Color(AppColors.success).withValues(alpha: 0.05)
                : const Color(AppColors.error).withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: passed
                    ? const Color(AppColors.success).withValues(alpha: 0.3)
                    : const Color(AppColors.error).withValues(alpha: 0.3)),
          ),
          child: Row(children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                  color: passed ? const Color(AppColors.success) : const Color(AppColors.error),
                  shape: BoxShape.circle),
              child: Icon(passed ? Icons.check : Icons.close, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              if (course.isNotEmpty)
                Text(course, style: const TextStyle(fontSize: 11, color: Color(AppColors.textMuted))),
              if (date.isNotEmpty)
                Text(date.toString().split('T').first,
                    style: const TextStyle(fontSize: 11, color: Color(AppColors.textMuted))),
            ])),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('$score/$total',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16,
                      color: passed ? const Color(AppColors.success) : const Color(AppColors.error))),
              Text('${pct.toInt()}%',
                  style: const TextStyle(fontSize: 11, color: Color(AppColors.textMuted))),
              Text(passed ? 'PASSED' : 'FAILED',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800,
                      color: passed ? const Color(AppColors.success) : const Color(AppColors.error))),
            ]),
          ]),
        );
      },
    );
  }
}