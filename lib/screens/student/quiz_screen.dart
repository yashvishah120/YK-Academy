// lib/screens/student/quiz_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';

class QuizScreen extends StatefulWidget {
  final int quizId;
  final int? chapterId;
  const QuizScreen({super.key, required this.quizId, this.chapterId});
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  Quiz? _quiz;
  bool _loading = true, _submitting = false;
  String? _error;
  int _currentIndex = 0;
  Timer? _timer;
  int _secondsLeft = 600;

  @override
  void initState() {
    super.initState();
    _loadQuiz();
  }

  Future<void> _loadQuiz() async {
    try {
      final quiz = await ApiService.getQuiz(widget.quizId);
      if (!mounted) return;
      setState(() {
        _quiz = quiz;
        _secondsLeft = 600;
        _loading = false;
      });
      _startTimer();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 0) {
        t.cancel();
        _submit();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  Future<void> _submit() async {
    _timer?.cancel();
    setState(() => _submitting = true);

    try {
      final answers = <String, String>{
        for (final q in _quiz!.questions) q.id.toString(): q.selectedAnswer ?? '',
      };

      final result = await ApiService.submitQuiz(
        widget.quizId,
        answers,
        chapterId: widget.chapterId, // always passed
      );

      if (!mounted) return;

      // ── FIXED: check certificate_issued from backend ──────────────────────
      if (result.certificateIssued && result.courseId != null) {
        try {
          final cert = await ApiService.issueCertificate(result.courseId!);
          if (!mounted) return;
          context.go(
            '/quiz/${widget.quizId}/result?chapter_id=${widget.chapterId ?? ""}',
            extra: result,
          );
          await Future.delayed(const Duration(milliseconds: 400));
          if (!mounted) return;
          context.push('/certificate', extra: cert);
          return;
        } catch (_) {
          // Certificate fetch failed — fall through to normal result
        }
      }

      context.go(
        '/quiz/${widget.quizId}/result?chapter_id=${widget.chapterId ?? ""}',
        extra: result,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString()),
        backgroundColor: const Color(AppColors.error),
      ));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _timerText {
    final m = _secondsLeft ~/ 60;
    final s = _secondsLeft % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Color get _timerColor => _secondsLeft < 60
      ? const Color(AppColors.error)
      : _secondsLeft < 180
      ? const Color(AppColors.warning)
      : const Color(AppColors.success);

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
          appBar: AppBar(),
          body: const Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(
          appBar: AppBar(),
          body: Center(
              child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.info_outline,
                            size: 48, color: Color(AppColors.warning)),
                        const SizedBox(height: 12),
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        ElevatedButton(
                            onPressed: () => context.go('/home'),
                            child: const Text('Go Home')),
                      ]))));
    }

    final quiz = _quiz!;
    final question = quiz.questions[_currentIndex];
    final answeredCount =
        quiz.questions.where((q) => q.selectedAnswer != null).length;
    final options = <MapEntry<String, String>>[
      MapEntry('A', question.optionA),
      MapEntry('B', question.optionB),
      if (question.optionC != null) MapEntry('C', question.optionC!),
      if (question.optionD != null) MapEntry('D', question.optionD!),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final nav = Navigator.of(context);
        showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Exit Quiz?'),
              content: const Text('Progress will be lost.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Stay')),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx, true);
                    nav.pop();
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(AppColors.error)),
                  child: const Text('Exit'),
                ),
              ],
            ));
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(quiz.title),
          actions: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: _timerColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _timerColor.withValues(alpha: 0.3)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.timer_outlined, size: 16, color: _timerColor),
                const SizedBox(width: 6),
                Text(_timerText,
                    style: TextStyle(
                        color: _timerColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 15)),
              ]),
            ),
          ],
        ),
        body: SafeArea(
          bottom: false,
          child: Column(children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Question ${_currentIndex + 1} of ${quiz.questions.length}',
                      style: const TextStyle(
                          color: Color(AppColors.textSecondary), fontSize: 13)),
                  Text('$answeredCount answered',
                      style: const TextStyle(
                          color: Color(AppColors.accent),
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                ]),
                const SizedBox(height: 8),
                ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (_currentIndex + 1) / quiz.questions.length,
                      backgroundColor: const Color(AppColors.border),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(AppColors.accent)),
                      minHeight: 6,
                    )),
              ]),
            ),
            Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border:
                              Border.all(color: const Color(AppColors.border))),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                      color: const Color(AppColors.primary)
                                          .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(6)),
                                  child: Text('Pass: ${quiz.passPercent}%',
                                      style: const TextStyle(
                                          color: Color(AppColors.primary),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600)),
                                ),
                                const SizedBox(height: 12),
                                Text(question.text,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(fontWeight: FontWeight.w600)),
                              ]),
                        ),
                        const SizedBox(height: 16),
                        ...options.map((entry) {
                          final opt = entry.key;
                          final optText = entry.value;
                          final selected = question.selectedAnswer == opt;
                          return GestureDetector(
                            onTap: () =>
                                setState(() => question.selectedAnswer = opt),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: selected
                                    ? const Color(AppColors.accent)
                                    .withValues(alpha: 0.08)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: selected
                                        ? const Color(AppColors.accent)
                                        : const Color(AppColors.border),
                                    width: selected ? 2 : 1),
                              ),
                              child: Row(children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? const Color(AppColors.accent)
                                        : const Color(AppColors.surface),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: selected
                                            ? const Color(AppColors.accent)
                                            : const Color(AppColors.border)),
                                  ),
                                  child: Center(
                                      child: Text(opt,
                                          style: TextStyle(
                                              color: selected
                                                  ? Colors.white
                                                  : const Color(
                                                  AppColors.textSecondary),
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13))),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                    child: Text(optText,
                                        style: TextStyle(
                                            fontWeight: selected
                                                ? FontWeight.w500
                                                : FontWeight.w400))),
                                if (selected)
                                  const Icon(Icons.check_circle,
                                      color: Color(AppColors.accent), size: 20),
                              ]),
                            ),
                          );
                        }),
                      ]),
                )),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                if (_currentIndex > 0) ...[
                  Expanded(
                      child: OutlinedButton.icon(
                          onPressed: () => setState(() => _currentIndex--),
                          icon: const Icon(Icons.arrow_back),
                          label: const Text('Previous'))),
                  const SizedBox(width: 12),
                ],
                Expanded(
                    child: _currentIndex < quiz.questions.length - 1
                        ? ElevatedButton.icon(
                        onPressed: () => setState(() => _currentIndex++),
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Next'))
                        : LoadingButton(
                        label: 'Submit Quiz',
                        isLoading: _submitting,
                        onPressed: _confirmSubmit,
                        icon: Icons.check)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  void _confirmSubmit() {
    final unanswered =
        _quiz!.questions.where((q) => q.selectedAnswer == null).length;
    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Submit Quiz?'),
          content: Text(unanswered > 0
              ? '$unanswered question${unanswered > 1 ? "s" : ""} unanswered. Submit anyway?'
              : 'Ready to submit?'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Review')),
            ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _submit();
                },
                child: const Text('Submit')),
          ],
        ));
  }
}