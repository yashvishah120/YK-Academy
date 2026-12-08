// lib/screens/teacher/course_students_screen.dart
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../config/app_config.dart';

class CourseStudentsScreen extends StatefulWidget {
  final int courseId;
  final String courseTitle;
  const CourseStudentsScreen({super.key, required this.courseId, required this.courseTitle});
  @override State<CourseStudentsScreen> createState() => _CourseStudentsScreenState();
}

class _CourseStudentsScreenState extends State<CourseStudentsScreen> {
  List<Map<String, dynamic>> _students = [];
  bool _loading = true;
  String? _error;
  String _search = '';

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiService.getCourseStudentsWithProgress(widget.courseId);
      if (!mounted) return;
      setState(() { _students = data; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  List<Map<String, dynamic>> get _filtered {
    if (_search.isEmpty) return _students;
    final q = _search.toLowerCase();
    return _students.where((s) =>
      (s['name'] ?? '').toString().toLowerCase().contains(q) ||
      (s['email'] ?? '').toString().toLowerCase().contains(q)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final total = _students.length;
    final completed = _students.where((s) => ((s['progress'] ?? 0) as num) >= 100).length;
    final avg = total == 0 ? 0.0
        : _students.map((s) => (s['progress'] ?? 0.0) as num).reduce((a, b) => a + b) / total;

    return Scaffold(
      backgroundColor: const Color(AppColors.surface),
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Enrolled Students', style: TextStyle(fontSize: 16)),
          Text(widget.courseTitle,
              style: const TextStyle(fontSize: 11, color: Colors.white70),
              overflow: TextOverflow.ellipsis),
        ]),
        backgroundColor: const Color(AppColors.primary),
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 12),
                  Text(_error!, textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 16),
                  ElevatedButton(onPressed: _load, child: const Text('Retry')),
                ]))
              : Column(children: [
                  // Summary bar
                  Container(
                    color: const Color(AppColors.primary),
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: Row(children: [
                      _stat('$total', 'Enrolled'),
                      _vline(), _stat('${avg.toInt()}%', 'Avg Progress'),
                      _vline(), _stat('$completed', 'Completed'),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Search students…',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        filled: true, fillColor: Colors.white,
                      ),
                      onChanged: (v) => setState(() => _search = v),
                    ),
                  ),
                  Expanded(
                    child: _filtered.isEmpty
                        ? const Center(child: Text('No students found',
                            style: TextStyle(color: Colors.grey)))
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                              itemCount: _filtered.length,
                              itemBuilder: (_, i) => _StudentCard(student: _filtered[i]),
                            )),
                  ),
                ]),
    );
  }

  Widget _stat(String val, String lbl) => Expanded(child: Column(children: [
    Text(val, style: const TextStyle(color: Colors.white, fontSize: 22,
        fontWeight: FontWeight.w800)),
    Text(lbl, style: const TextStyle(color: Colors.white60, fontSize: 11)),
  ]));
  Widget _vline() => Container(width: 1, height: 36, color: Colors.white24,
      margin: const EdgeInsets.symmetric(horizontal: 8));
}

class _StudentCard extends StatefulWidget {
  final Map<String, dynamic> student;
  const _StudentCard({required this.student});
  @override State<_StudentCard> createState() => _StudentCardState();
}

class _StudentCardState extends State<_StudentCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.student;
    final name     = s['name'] ?? s['email'] ?? 'Student';
    final email    = s['email'] ?? '';
    final progress = ((s['progress'] ?? 0.0) as num).toDouble();
    final qPassed  = s['quizzes_passed'] ?? 0;
    final qTotal   = s['total_quizzes'] ?? 0;
    final board    = s['board'] ?? '';
    final standard = s['standard'];
    final quizResults = (s['quiz_results'] as List? ?? []).cast<Map<String, dynamic>>();

    final pc = progress >= 80 ? const Color(AppColors.success)
        : progress >= 40 ? const Color(AppColors.warning)
        : const Color(AppColors.accent);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(AppColors.border)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(children: [
        // Card header
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
          child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [
            Row(children: [
              CircleAvatar(radius: 22,
                  backgroundColor: const Color(AppColors.primary),
                  child: Text(name[0].toUpperCase(),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16))),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                Text(email, style: const TextStyle(color: Colors.grey, fontSize: 11)),
                if (board.isNotEmpty || standard != null)
                  Text('$board${standard != null ? " · Cl.$standard" : ""}',
                      style: const TextStyle(fontSize: 11, color: Color(AppColors.accent),
                          fontWeight: FontWeight.w600)),
              ])),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: pc.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10)),
                  child: Text('${progress.toInt()}%',
                      style: TextStyle(color: pc, fontWeight: FontWeight.w800, fontSize: 15)),
                ),
                const SizedBox(height: 4),
                Icon(_expanded ? Icons.expand_less : Icons.expand_more,
                    size: 18, color: const Color(AppColors.textMuted)),
              ]),
            ]),
            const SizedBox(height: 10),
            ClipRRect(borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress / 100, minHeight: 6,
                  backgroundColor: const Color(AppColors.border),
                  valueColor: AlwaysStoppedAnimation<Color>(pc),
                )),
            const SizedBox(height: 8),
            Row(children: [
              _chip(Icons.quiz_outlined, '$qPassed/$qTotal quizzes passed', const Color(AppColors.success)),
            ]),
          ])),
        ),

        // Expanded quiz results
        if (_expanded && quizResults.isNotEmpty) ...[
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
            child: Row(children: [
              const Icon(Icons.quiz_outlined, size: 14, color: Color(AppColors.primary)),
              const SizedBox(width: 6),
              Text('Quiz Scores (${quizResults.length})',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13,
                      color: Color(AppColors.primary))),
            ]),
          ),
          ...quizResults.map((qr) {
            final passed = qr['passed'] == true;
            final score = qr['score'] ?? 0;
            final total = qr['total'] ?? 0;
            final pct = (qr['percentage'] ?? 0).toDouble();
            return Container(
              margin: const EdgeInsets.fromLTRB(14, 4, 14, 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: passed
                    ? const Color(AppColors.success).withValues(alpha: 0.06)
                    : const Color(AppColors.error).withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: passed
                        ? const Color(AppColors.success).withValues(alpha: 0.3)
                        : const Color(AppColors.error).withValues(alpha: 0.3)),
              ),
              child: Row(children: [
                Icon(passed ? Icons.check_circle_outline : Icons.cancel_outlined,
                    size: 16,
                    color: passed ? const Color(AppColors.success) : const Color(AppColors.error)),
                const SizedBox(width: 8),
                Expanded(child: Text('Chapter Quiz',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                Text('$score/$total',
                    style: TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 14,
                        color: passed ? const Color(AppColors.success) : const Color(AppColors.error))),
                const SizedBox(width: 6),
                Text('(${pct.toInt()}%)',
                    style: const TextStyle(fontSize: 11, color: Color(AppColors.textMuted))),
              ]),
            );
          }),
          const SizedBox(height: 8),
        ],
        if (_expanded && quizResults.isEmpty)
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 8, 14, 12),
            child: Text('No quiz attempts yet.',
                style: TextStyle(fontSize: 12, color: Color(AppColors.textMuted))),
          ),
      ]),
    );
  }

  Widget _chip(IconData icon, String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 13, color: color),
      const SizedBox(width: 4),
      Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
    ]),
  );
}
