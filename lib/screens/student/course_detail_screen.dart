// lib/screens/student/course_detail_screen.dart
// Chapter-based: watch all videos → quiz → unlock next chapter
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';

class CourseDetailScreen extends StatefulWidget {
  final int courseId;
  const CourseDetailScreen({super.key, required this.courseId});
  @override State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  Course? _course;
  bool _loading = true, _enrolling = false, _isEnrolled = false;
  String? _error;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([
        ApiService.getCourse(widget.courseId),
        ApiService.getMyEnrollments(),
      ]);
      if (!mounted) return;
      setState(() {
        _course = results[0] as Course;
        _isEnrolled = (results[1] as List<Enrollment>).any((e) => e.courseId == widget.courseId);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  void _showSubscriptionPrompt() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(AppColors.accent).withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.lock_outline, size: 36,
                color: Color(AppColors.accent)),
          ),
          const SizedBox(height: 16),
          const Text('Subscription Required',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text(
            'You need an active subscription to enroll in courses.\nGet unlimited access to all videos and quizzes.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                context.go('/subscription');
              },
              icon: const Icon(Icons.lock_open_outlined),
              label: const Text('View Subscription Plans',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(AppColors.accent),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Maybe later',
                style: TextStyle(color: Colors.grey)),
          ),
        ]),
      ),
    );
  }

  Future<void> _enroll() async {
    final auth = context.read<AuthProvider>();
    if (!auth.hasActiveSubscription) { _showSubscriptionPrompt(); return; }
    setState(() => _enrolling = true);
    try {
      await ApiService.enrollCourse(widget.courseId);
      if (!mounted) return;
      setState(() { _isEnrolled = true; _enrolling = false; });
      // Reload to get unlock states
      await _load();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Enrolled! Start with Chapter 1 🎉'),
        backgroundColor: const Color(AppColors.success),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
    } catch (e) {
      if (!mounted) return;
      setState(() => _enrolling = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString()), backgroundColor: const Color(AppColors.error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
    if (_error != null) return Scaffold(appBar: AppBar(), body: ErrorBanner(message: _error!, onRetry: _load));
    final course = _course!;

    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverAppBar(
          expandedHeight: 200, pinned: true,
          backgroundColor: const Color(AppColors.primary),
          flexibleSpace: FlexibleSpaceBar(
            title: Text(course.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            background: course.thumbnail != null
              ? Image.network(course.thumbnail!, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(color: const Color(AppColors.primaryLight),
                      child: const Icon(Icons.school, color: Colors.white54, size: 60)))
              : Container(color: const Color(AppColors.primaryLight),
                  child: const Icon(Icons.school, color: Colors.white54, size: 60)),
          ),
        ),
        SliverToBoxAdapter(child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Stats row
            Row(children: [
              _badge(Icons.video_library_outlined, '${course.totalVideos} Videos'),
              const SizedBox(width: 12),
              _badge(Icons.layers_outlined, '${course.chapters.length} Chapters'),
              if (course.totalRating > 0) ...[
                const SizedBox(width: 12),
                _badge(Icons.star, course.totalRating.toStringAsFixed(1)),
              ],
            ]),
            const SizedBox(height: 12),
            if (course.description != null)
              Text(course.description!, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 20),

            // Enroll button
            if (!_isEnrolled)
              LoadingButton(label: 'Enroll Now', isLoading: _enrolling,
                  onPressed: _enroll, icon: Icons.rocket_launch_outlined)
            else
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(AppColors.success).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(AppColors.success).withValues(alpha: 0.3)),
                ),
                child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.check_circle, color: Color(AppColors.success)),
                  SizedBox(width: 8),
                  Text('Enrolled — Work through chapters below',
                      style: TextStyle(color: Color(AppColors.success), fontWeight: FontWeight.w600)),
                ]),
              ),

            const SizedBox(height: 28),
            Text('Course Content', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text('Complete each chapter\'s videos, then pass the quiz to unlock the next chapter.',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 16),

            // Chapters
            ...course.chapters.asMap().entries.map((entry) {
              final i = entry.key;
              final ch = entry.value;
              return _ChapterCard(
                chapter: ch, index: i, isEnrolled: _isEnrolled,
                onVideoTap: (mat) {
                  if (!_isEnrolled) { _enroll(); return; }
                  if (!ch.isUnlocked) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Pass the quiz for the previous chapter first!')));
                    return;
                  }
                  if (!mat.isUnlocked) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Complete the previous video first!')));
                    return;
                  }
                  context.push('/video', extra: mat);
                },
                onQuizTap: () {
                  if (!ch.allVideosDone) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Watch all videos in this chapter first!')));
                    return;
                  }
                  if (ch.quizId != null) {
                    context.go('/quiz/${ch.quizId}?chapter_id=${ch.id}');
                  }
                },
                onRefresh: _load,
              );
            }),
            const SizedBox(height: 40),
          ]),
        )),
      ]),
    );
  }

  Widget _badge(IconData icon, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 14, color: const Color(AppColors.textMuted)),
    const SizedBox(width: 4),
    Text(label, style: const TextStyle(fontSize: 12, color: Color(AppColors.textSecondary))),
  ]);
}

class _ChapterCard extends StatefulWidget {
  final Chapter chapter;
  final int index;
  final bool isEnrolled;
  final void Function(CourseContent) onVideoTap;
  final VoidCallback onQuizTap;
  final VoidCallback onRefresh;

  const _ChapterCard({required this.chapter, required this.index,
    required this.isEnrolled, required this.onVideoTap,
    required this.onQuizTap, required this.onRefresh});

  @override State<_ChapterCard> createState() => _ChapterCardState();
}

class _ChapterCardState extends State<_ChapterCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final ch = widget.chapter;
    final locked = !ch.isUnlocked;
    final done   = ch.quizPassed;
    final Color statusColor = done ? const Color(AppColors.success)
        : locked ? const Color(AppColors.textMuted)
        : const Color(AppColors.accent);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: done
            ? const Color(AppColors.success).withValues(alpha: 0.4)
            : locked ? const Color(AppColors.border) : const Color(AppColors.accent).withValues(alpha: 0.3)),
      ),
      child: Column(children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              // Chapter number circle
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12), shape: BoxShape.circle,
                  border: Border.all(color: statusColor)),
                child: Center(child: done
                  ? Icon(Icons.check, color: statusColor, size: 18)
                  : locked ? Icon(Icons.lock, color: statusColor, size: 16)
                  : Text('${widget.index + 1}',
                      style: TextStyle(color: statusColor, fontWeight: FontWeight.w700))),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(ch.title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14,
                    color: locked ? const Color(AppColors.textMuted) : const Color(AppColors.textPrimary))),
                Row(children: [
                  Text('${ch.materials.length} videos', style: const TextStyle(fontSize: 11, color: Color(AppColors.textMuted))),
                  if (ch.quizId != null) ...[
                    const Text(' · ', style: TextStyle(color: Color(AppColors.textMuted))),
                    const Text('Quiz', style: TextStyle(fontSize: 11, color: Color(AppColors.warning))),
                  ],
                ]),
              ])),
              // Progress indicator
              if (!locked) _miniProgress(ch),
              const SizedBox(width: 8),
              Icon(_expanded ? Icons.expand_less : Icons.expand_more, color: const Color(AppColors.textMuted)),
            ]),
          ),
        ),
        if (_expanded) ...[
          const Divider(height: 1),
          ...ch.materials.map((m) => _VideoRow(material: m, chapterLocked: locked,
              onTap: () => widget.onVideoTap(m))),
          // Quiz row
          if (ch.quizId != null) _QuizRow(chapter: ch, onTap: widget.onQuizTap),
          const SizedBox(height: 4),
        ],
      ]),
    );
  }

  Widget _miniProgress(Chapter ch) {
    final done = ch.materials.where((m) => m.isCompleted).length;
    final total = ch.materials.length;
    if (total == 0) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Text('$done/$total', style: const TextStyle(fontSize: 10, color: Color(AppColors.textMuted))),
      const SizedBox(height: 2),
      SizedBox(width: 50, child: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: LinearProgressIndicator(
          value: done / total,
          backgroundColor: const Color(AppColors.border),
          valueColor: AlwaysStoppedAnimation<Color>(
              ch.quizPassed ? const Color(AppColors.success) : const Color(AppColors.accent)),
          minHeight: 4,
        ),
      )),
    ]);
  }
}

class _VideoRow extends StatelessWidget {
  final CourseContent material;
  final bool chapterLocked;
  final VoidCallback onTap;
  const _VideoRow({required this.material, required this.chapterLocked, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final locked = chapterLocked || !material.isUnlocked;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              color: material.isCompleted
                  ? const Color(AppColors.success).withValues(alpha: 0.1)
                  : locked ? const Color(AppColors.border) : const Color(AppColors.accent).withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              material.isCompleted ? Icons.check_circle : locked ? Icons.lock : Icons.play_arrow,
              size: 18,
              color: material.isCompleted ? const Color(AppColors.success)
                  : locked ? const Color(AppColors.textMuted)
                  : const Color(AppColors.accent),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(material.title,
              style: TextStyle(fontSize: 13,
                  color: locked ? const Color(AppColors.textMuted) : const Color(AppColors.textPrimary)))),
          if (material.duration > 0)
            Text(material.durationFormatted,
                style: const TextStyle(fontSize: 11, color: Color(AppColors.textMuted))),
        ]),
      ),
    );
  }
}

class _QuizRow extends StatelessWidget {
  final Chapter chapter;
  final VoidCallback onTap;
  const _QuizRow({required this.chapter, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final canTake = chapter.allVideosDone && !chapter.quizPassed;
    final passed  = chapter.quizPassed;
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: passed
              ? const Color(AppColors.success).withValues(alpha: 0.08)
              : canTake
                  ? const Color(AppColors.warning).withValues(alpha: 0.08)
                  : const Color(AppColors.border).withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: passed
              ? const Color(AppColors.success).withValues(alpha: 0.3)
              : canTake ? const Color(AppColors.warning).withValues(alpha: 0.4)
              : const Color(AppColors.border)),
        ),
        child: Row(children: [
          Icon(passed ? Icons.emoji_events : canTake ? Icons.quiz : Icons.lock_outline,
              color: passed ? const Color(AppColors.success)
                  : canTake ? const Color(AppColors.warning)
                  : const Color(AppColors.textMuted), size: 20),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Chapter Quiz', style: TextStyle(
                fontWeight: FontWeight.w700, fontSize: 13,
                color: passed ? const Color(AppColors.success)
                    : canTake ? const Color(AppColors.warning)
                    : const Color(AppColors.textMuted))),
            Text(passed ? 'Passed ✓ — Next chapter unlocked'
                : canTake ? 'Tap to take the quiz'
                : 'Complete all videos first',
                style: const TextStyle(fontSize: 11, color: Color(AppColors.textMuted))),
          ])),
          if (canTake) const Icon(Icons.arrow_forward_ios, size: 14, color: Color(AppColors.warning)),
        ]),
      ),
    );
  }
}
