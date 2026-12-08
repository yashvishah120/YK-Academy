// lib/screens/teacher/manage_content_screen.dart
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';


class ManageContentScreen extends StatefulWidget {
  final int courseId;
  const ManageContentScreen({super.key, required this.courseId});
  @override
  State<ManageContentScreen> createState() => _ManageContentScreenState();
}

class _ManageContentScreenState extends State<ManageContentScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  Course? _course;
  List<Chapter> _chapters = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _tabCtrl.addListener(() { if (mounted) setState(() {}); });
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([
        ApiService.getCourse(widget.courseId),
        ApiService.getChapters(widget.courseId),
      ]);
      if (!mounted) return;
      setState(() {
        _course   = results[0] as Course;
        _chapters = results[1] as List<Chapter>;
        _loading  = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  // ── Add Chapter ──────────────────────────────────────────────────────────
  void _addChapterDialog() {
    final ctrl = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Chapter'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
              labelText: 'Chapter Title', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              try {
                await ApiService.createChapter({
                  'course_id': widget.courseId,
                  'title': ctrl.text.trim(),
                  'order': _chapters.length,
                });
                if (!mounted) return;
                _load();
              } catch (e) {
                messenger.showSnackBar(SnackBar(content: Text(e.toString())));
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  // ── Edit Chapter ─────────────────────────────────────────────────────────
  void _editChapterDialog(Chapter chapter) {
    final ctrl = TextEditingController(text: chapter.title);
    final messenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Chapter'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
              labelText: 'Chapter Title', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              try {
                await ApiService.put('/chapters/${chapter.id}', {
                  'title': ctrl.text.trim(),
                  'order': chapter.order,
                  'course_id': widget.courseId,
                });
                if (!mounted) return;
                _load();
              } catch (e) {
                messenger.showSnackBar(SnackBar(content: Text(e.toString())));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // ── Delete Chapter ────────────────────────────────────────────────────────
  Future<void> _deleteChapter(Chapter chapter) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Chapter'),
        content: Text('Delete "${chapter.title}" and all its videos?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ApiService.deleteChapter(chapter.id);
      if (!mounted) return;
      messenger.showSnackBar(
          const SnackBar(content: Text('Chapter deleted ✅'), backgroundColor: Colors.green));
      _load();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  // ── Delete Video ──────────────────────────────────────────────────────────
  Future<void> _deleteVideo(CourseContent video) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Video'),
        content: Text('Delete "${video.title}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ApiService.deleteVideo(video.id);
      if (!mounted) return;
      messenger.showSnackBar(
          const SnackBar(content: Text('Video deleted ✅'), backgroundColor: Colors.green));
      _load();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  // ── Upload Video ──────────────────────────────────────────────────────────
  Future<String?> _uploadVideo() async {
    final result = await FilePicker.pickFiles(
      type: FileType.video,
      allowMultiple: false,
      withData: true,
    );
    if (result == null) return null;
    final file  = result.files.first;
    final Uint8List? bytes = file.bytes;
    final String name = file.name;
    if (bytes == null || bytes.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not read file bytes. Try again.')));
      }
      return null;
    }
    try {
      final res = await ApiService.uploadVideoUnified(bytes: bytes, filename: name);
      final videoUrl = res['url'] as String?;
      if (videoUrl != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Video uploaded successfully ✅'),
              backgroundColor: Colors.green));
      }
      return videoUrl;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed ❌\n$e'), backgroundColor: Colors.red));
      }
      return null;
    }
  }

  // ── Add Video Dialog ──────────────────────────────────────────────────────
  void _addVideoDialog(Chapter chapter) {
    final titleCtrl = TextEditingController();
    final urlCtrl   = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add Video to "${chapter.title}"'),
        content: SingleChildScrollView(
          child: Column(children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(
                  labelText: 'Video Title', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () async {
                final url = await _uploadVideo();
                if (url != null) urlCtrl.text = url;
              },
              icon: const Icon(Icons.upload_file),
              label: const Text('Upload Video'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: urlCtrl,
              decoration: const InputDecoration(
                  labelText: 'Video URL (YouTube etc.)',
                  border: OutlineInputBorder()),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (titleCtrl.text.trim().isEmpty || urlCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              try {
                await ApiService.createVideo({
                  'chapter_id'   : chapter.id,
                  'title'        : titleCtrl.text.trim(),
                  'url'          : urlCtrl.text.trim(),
                  'material_type': 'video',
                  'order'        : chapter.materials.length,
                });
                if (!mounted) return;
                _load();
              } catch (e) {
                messenger.showSnackBar(SnackBar(content: Text(e.toString())));
              }
            },
            child: const Text('Add Video'),
          ),
        ],
      ),
    );
  }

  // ── Create Quiz Dialog ────────────────────────────────────────────────────
  void _createQuizDialog(Chapter chapter) {
    final titleCtrl = TextEditingController();
    int passPercent = 60;
    final List<Map<String, TextEditingController>> questions = [];
    final messenger = ScaffoldMessenger.of(context);

    Widget questionCard(int idx, Map<String, TextEditingController> q, StateSetter setDlg) {
      return Card(
        margin: const EdgeInsets.only(top: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Text('Q${idx + 1}', style: const TextStyle(fontWeight: FontWeight.w700)),
                const Spacer(),
                if (questions.length > 1)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                    onPressed: () => setDlg(() => questions.removeAt(idx)),
                  ),
              ]),
              TextField(controller: q['text'],
                  decoration: const InputDecoration(
                      labelText: 'Question', border: OutlineInputBorder(), isDense: true)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: TextField(controller: q['optA'],
                    decoration: const InputDecoration(
                        labelText: 'Option A', border: OutlineInputBorder(), isDense: true))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: q['optB'],
                    decoration: const InputDecoration(
                        labelText: 'Option B', border: OutlineInputBorder(), isDense: true))),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: TextField(controller: q['optC'],
                    decoration: const InputDecoration(
                        labelText: 'Option C (optional)',
                        border: OutlineInputBorder(), isDense: true))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: q['optD'],
                    decoration: const InputDecoration(
                        labelText: 'Option D (optional)',
                        border: OutlineInputBorder(), isDense: true))),
              ]),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: q['answer']!.text.isEmpty ? 'A' : q['answer']!.text,
                decoration: const InputDecoration(
                    labelText: 'Correct Answer',
                    border: OutlineInputBorder(), isDense: true),
                items: ['A', 'B', 'C', 'D']
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (v) { if (v != null) setDlg(() => q['answer']!.text = v); },
              ),
            ],
          ),
        ),
      );
    }

    Map<String, TextEditingController> newQuestion() => {
      'text'  : TextEditingController(),
      'optA'  : TextEditingController(),
      'optB'  : TextEditingController(),
      'optC'  : TextEditingController(),
      'optD'  : TextEditingController(),
      'answer': TextEditingController(text: 'A'),
    };

    questions.add(newQuestion());

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text('Create Quiz for "${chapter.title}"'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Quiz Title', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 14),
                  Text('Pass Percentage: $passPercent%',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Slider(
                    value: passPercent.toDouble(),
                    min: 30, max: 100, divisions: 14,
                    label: '$passPercent%',
                    onChanged: (v) => setDlg(() => passPercent = v.round()),
                  ),
                  const Divider(),
                  const Text('Questions',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  ...questions.asMap().entries.map(
                        (e) => questionCard(e.key, e.value, setDlg)),
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: () => setDlg(() => questions.add(newQuestion())),
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text('Add Another Question'),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(AppColors.warning).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Students must pass this quiz to unlock the next chapter.',
                      style: TextStyle(fontSize: 12, color: Color(AppColors.textSecondary)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) {
                  messenger.showSnackBar(
                      const SnackBar(content: Text('Quiz title is required.')));
                  return;
                }
                for (int i = 0; i < questions.length; i++) {
                  final q = questions[i];
                  if (q['text']!.text.trim().isEmpty ||
                      q['optA']!.text.trim().isEmpty ||
                      q['optB']!.text.trim().isEmpty) {
                    messenger.showSnackBar(SnackBar(
                        content: Text(
                            'Q${i + 1}: question text and options A & B are required.')));
                    return;
                  }
                }
                Navigator.pop(ctx);
                try {
                  final questionPayload = questions.map((q) => {
                    'text'    : q['text']!.text.trim(),
                    'option_a': q['optA']!.text.trim(),
                    'option_b': q['optB']!.text.trim(),
                    if (q['optC']!.text.trim().isNotEmpty) 'option_c': q['optC']!.text.trim(),
                    if (q['optD']!.text.trim().isNotEmpty) 'option_d': q['optD']!.text.trim(),
                    'answer'  : q['answer']!.text,
                  }).toList();

                  final quiz = await ApiService.createQuiz({
                    'title'       : titleCtrl.text.trim(),
                    'pass_percent': passPercent,
                    'questions'   : questionPayload,
                  });
                  await ApiService.assignQuiz(chapter.id, quiz.id);
                  if (!mounted) return;
                  messenger.showSnackBar(const SnackBar(
                    content: Text('Quiz created and linked to chapter ✅'),
                    backgroundColor: Colors.green,
                  ));
                  _load();
                } catch (e) {
                  messenger.showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },
              child: const Text('Create & Link'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_course?.title ?? 'Manage Content'),
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(text: 'Chapters & Videos'),
            Tab(text: 'Quizzes'),
          ],
        ),
        actions: [
          if (!(_course?.isPublished ?? true))
            TextButton.icon(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                try {
                  await ApiService.publishCourse(widget.courseId);
                  if (!mounted) return;
                  messenger.showSnackBar(
                      const SnackBar(content: Text('Course published ✅')));
                  _load();
                } catch (e) {
                  if (!mounted) return;
                  messenger.showSnackBar(
                      SnackBar(content: Text('Error: ${e.toString()}')));
                }
              },
              icon: const Icon(Icons.publish, color: Colors.white),
              label: const Text('Publish', style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorBanner(message: _error!, onRetry: _load)
              : TabBarView(
                  controller: _tabCtrl,
                  children: [_chaptersTab(), _quizzesTab()],
                ),
      floatingActionButton: _tabCtrl.index == 0
          ? FloatingActionButton(
              onPressed: _addChapterDialog,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  // ── Chapters Tab ──────────────────────────────────────────────────────────
  Widget _chaptersTab() {
    if (_chapters.isEmpty) {
      return EmptyState(
          icon: Icons.video_library_outlined,
          title: 'No chapters yet',
          subtitle: 'Add chapters to organise content',
          actionLabel: 'Add Chapter',
          onAction: _addChapterDialog);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _chapters.length,
      itemBuilder: (ctx, i) {
        final ch = _chapters[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(AppColors.border))),
          child: ExpansionTile(
            leading: CircleAvatar(
                backgroundColor: const Color(AppColors.primary).withValues(alpha: 0.1),
                child: Text('${i + 1}',
                    style: const TextStyle(
                        color: Color(AppColors.primary), fontWeight: FontWeight.w700))),
            title: Text(ch.title,
                style: const TextStyle(fontWeight: FontWeight.w700),
                overflow: TextOverflow.ellipsis),
            subtitle: Row(children: [
              Text('${ch.materials.length} videos',
                  style: const TextStyle(fontSize: 12)),
              if (ch.quizId != null) ...[
                const SizedBox(width: 8),
                const Icon(Icons.quiz, size: 14, color: Color(AppColors.warning)),
                const Text(' Quiz linked',
                    style: TextStyle(fontSize: 12, color: Color(AppColors.warning))),
              ] else ...[
                const SizedBox(width: 8),
                const Text('No quiz',
                    style: TextStyle(fontSize: 12, color: Color(AppColors.textMuted))),
              ],
            ]),
            // ── Chapter actions (edit + delete) ──────────────────────────
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18,
                    color: Color(AppColors.primary)),
                tooltip: 'Edit Chapter',
                onPressed: () => _editChapterDialog(ch),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                tooltip: 'Delete Chapter',
                onPressed: () => _deleteChapter(ch),
              ),
            ]),
            children: [
              // ── Video list ────────────────────────────────────────────
              ...ch.materials.map((m) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.play_circle_outline,
                        color: Color(AppColors.accent)),
                    title: Text(m.title,
                        style: const TextStyle(fontSize: 13),
                        overflow: TextOverflow.ellipsis),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline,
                          size: 18, color: Colors.red),
                      tooltip: 'Delete Video',
                      onPressed: () => _deleteVideo(m),
                    ),
                  )),
              // ── Add video / Add quiz buttons ──────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _addVideoDialog(ch),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Add Video'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: ch.quizId == null ? () => _createQuizDialog(ch) : null,
                      icon: const Icon(Icons.quiz,
                          size: 16, color: Color(AppColors.warning)),
                      label: Text(
                        ch.quizId == null ? 'Add Quiz' : 'Quiz Added ✅',
                        style: TextStyle(
                            color: ch.quizId == null
                                ? const Color(AppColors.warning)
                                : const Color(AppColors.textMuted)),
                      ),
                      style: OutlinedButton.styleFrom(
                          side: BorderSide(
                              color: ch.quizId == null
                                  ? const Color(AppColors.warning)
                                  : const Color(AppColors.border))),
                    ),
                  ),
                ]),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Quizzes Tab ───────────────────────────────────────────────────────────
  Widget _quizzesTab() {
    final chaptersWithQuiz = _chapters.where((ch) => ch.quizId != null).toList();
    if (chaptersWithQuiz.isEmpty) {
      return const EmptyState(
          icon: Icons.quiz_outlined,
          title: 'No chapter quizzes yet',
          subtitle: 'Add quizzes from the Chapters tab to unlock sequential learning');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: chaptersWithQuiz.length,
      itemBuilder: (ctx, i) {
        final ch = chaptersWithQuiz[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(AppColors.border))),
          child: Row(children: [
            const Icon(Icons.quiz_outlined, color: Color(AppColors.warning), size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${ch.title} — Quiz',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                        overflow: TextOverflow.ellipsis),
                    Text('Quiz ID: ${ch.quizId} · Unlocks next chapter on pass',
                        style: const TextStyle(
                            fontSize: 12, color: Color(AppColors.textMuted)),
                        overflow: TextOverflow.ellipsis),
                  ]),
            ),
            const Icon(Icons.check_circle, color: Color(AppColors.success)),
          ]),
        );
      },
    );
  }
}
