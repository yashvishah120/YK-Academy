// lib/screens/student/quiz_result_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../models/models.dart';
import '../../config/app_config.dart';
import '../../services/api_service.dart';

class QuizResultScreen extends StatefulWidget {
  final QuizResult result;
  final int? courseId;
  const QuizResultScreen({super.key, required this.result, this.courseId});

  @override
  State<QuizResultScreen> createState() => _QuizResultScreenState();
}

class _QuizResultScreenState extends State<QuizResultScreen> {
  CourseCertificate? _certificate;
  bool _loadingCert = false;

  @override
  void initState() {
    super.initState();
    // If backend already confirmed cert was issued, fetch it right away
    if (widget.result.certificateIssued && widget.result.courseId != null) {
      _fetchCertificate(widget.result.courseId!);
    }
  }

  Future<void> _fetchCertificate(int courseId) async {
    setState(() => _loadingCert = true);
    try {
      final cert = await ApiService.issueCertificate(courseId);
      if (mounted) setState(() { _certificate = cert; _loadingCert = false; });
    } catch (_) {
      if (mounted) setState(() => _loadingCert = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final passed = result.passed;
    final pct    = result.percentage;

    return Scaffold(
      body: SafeArea(child: SingleChildScrollView(child: Column(children: [
        // Header
        Container(
          width: double.infinity, padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: passed
                  ? [const Color(AppColors.success), const Color(0xFF16A34A)]
                  : [const Color(AppColors.error), const Color(0xFFDC2626)],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
          ),
          child: Column(children: [
            Container(width: 100, height: 100,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), shape: BoxShape.circle),
              child: Icon(passed ? Icons.emoji_events : Icons.refresh,
                  color: Colors.white, size: 52)),
            const SizedBox(height: 20),
            Text(passed ? '🎉 Chapter Complete!' : 'Try Again!',
                style: const TextStyle(color: Colors.white, fontSize: 26,
                    fontWeight: FontWeight.w700, fontFamily: 'Poppins')),
            const SizedBox(height: 8),
            Text(passed ? 'Next chapter is now unlocked! 🔓' : 'Score ${result.passPercent}% or more to pass.',
                style: const TextStyle(color: Colors.white70, fontSize: 15)),
          ]),
        ),

        Padding(padding: const EdgeInsets.all(24), child: Column(children: [
          // Score card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(AppColors.border)),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 16, offset: const Offset(0, 4))]),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                _scoreItem('Score', '${result.score}/${result.total}', const Color(AppColors.primary)),
                Container(width: 1, height: 50, color: const Color(AppColors.border)),
                _scoreItem('Percentage', '${pct.toStringAsFixed(1)}%',
                    passed ? const Color(AppColors.success) : const Color(AppColors.error)),
                Container(width: 1, height: 50, color: const Color(AppColors.border)),
                _scoreItem('Pass Mark', '${result.passPercent}%', const Color(AppColors.textMuted)),
              ]),
              const SizedBox(height: 20),
              ClipRRect(borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: pct / 100,
                    backgroundColor: const Color(AppColors.border),
                    valueColor: AlwaysStoppedAnimation<Color>(
                        passed ? const Color(AppColors.success) : const Color(AppColors.error)),
                    minHeight: 12,
                  )),
            ]),
          ),
          const SizedBox(height: 20),

          // Answer review
          if (result.results.isNotEmpty) ...[
            Align(alignment: Alignment.centerLeft,
                child: Text('Answer Review', style: Theme.of(context).textTheme.headlineMedium)),
            const SizedBox(height: 12),
            ...result.results.asMap().entries.map((e) {
              final idx = e.key; final a = e.value;
              final correct = a['is_correct'] == true;
              return Container(
                margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: correct ? const Color(AppColors.success).withValues(alpha: 0.06)
                      : const Color(AppColors.error).withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: correct
                      ? const Color(AppColors.success).withValues(alpha: 0.2)
                      : const Color(AppColors.error).withValues(alpha: 0.2)),
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(width: 28, height: 28,
                    decoration: BoxDecoration(
                      color: correct ? const Color(AppColors.success) : const Color(AppColors.error),
                      shape: BoxShape.circle),
                    child: Center(child: Icon(correct ? Icons.check : Icons.close,
                        color: Colors.white, size: 16))),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Q${idx + 1}: ${a['question'] ?? ''}',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 4),
                    Text('Your: ${a['your_answer'] ?? '-'}  |  Correct: ${a['correct_ans'] ?? ''}',
                        style: TextStyle(fontSize: 11,
                            color: correct ? const Color(AppColors.success) : const Color(AppColors.error))),
                    if (a['explanation'] != null && (a['explanation'] as String).isNotEmpty)
                      Padding(padding: const EdgeInsets.only(top: 4),
                          child: Text('💡 ${a['explanation']}',
                              style: const TextStyle(fontSize: 11, color: Color(AppColors.textSecondary)))),
                  ])),
                ]),
              );
            }),
            const SizedBox(height: 20),
          ],

          // Actions
          if (passed && widget.courseId != null)
            ElevatedButton.icon(
              onPressed: () => context.go('/courses/${widget.courseId}'),
              icon: const Icon(Icons.lock_open), label: const Text('Continue to Next Chapter'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 52),
                  backgroundColor: const Color(AppColors.success)),
            )
          else if (!passed)
            ElevatedButton.icon(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.refresh), label: const Text('Retry Quiz'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 52),
                  backgroundColor: const Color(AppColors.error)),
            ),
          const SizedBox(height: 12),

          // 🎓 Certificate button — shown when all chapters done
          if (result.certificateIssued || _certificate != null) ...[
            _loadingCert
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: CircularProgressIndicator(),
                  )
                : Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0D1B4B), Color(0xFF1E3A8A)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(AppColors.gold), width: 1.5),
                    ),
                    child: ElevatedButton.icon(
                      onPressed: _certificate == null
                          ? null
                          : () => context.push('/certificate', extra: _certificate),
                      icon: const Icon(Icons.workspace_premium, color: Color(AppColors.gold)),
                      label: const Text('🎓 View Your Certificate',
                          style: TextStyle(color: Colors.white,
                              fontWeight: FontWeight.w700, fontFamily: 'Poppins')),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 52),
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
            const SizedBox(height: 12),
          ],

          OutlinedButton.icon(
            onPressed: () => context.go('/home'),
            icon: const Icon(Icons.home_outlined), label: const Text('Back to Home'),
            style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 52)),
          ),
        ])),
      ]))),
    );
  }

  Widget _scoreItem(String label, String value, Color color) => Column(children: [
    Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700,
        color: color, fontFamily: 'Poppins')),
    const SizedBox(height: 4),
    Text(label, style: const TextStyle(fontSize: 12, color: Color(AppColors.textMuted))),
  ]);
}
