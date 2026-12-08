// lib/screens/teacher/create_course_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';

class CreateCourseScreen extends StatefulWidget {
  const CreateCourseScreen({super.key});

  @override
  State<CreateCourseScreen> createState() => _CreateCourseScreenState();
}

class _CreateCourseScreenState extends State<CreateCourseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _thumbCtrl = TextEditingController();

  // ── Board → Standard → Subject cascade ────────────────────────────────────
  static const _boards = ['GSEB', 'CBSE', 'ICSE'];

  String? _selectedBoard;
  Standard? _selectedStandard;
  Subject? _selectedSubject;

  List<Standard> _standards = [];
  List<Subject> _subjects = [];

  bool _loadingStandards = false;
  bool _loadingSubjects = false;
  bool _submitting = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _thumbCtrl.dispose();
    super.dispose();
  }

  // Step 1 → Step 2
  Future<void> _onBoardSelected(String board) async {
    setState(() {
      _selectedBoard = board;
      _selectedStandard = null;
      _selectedSubject = null;
      _standards = [];
      _subjects = [];
      _loadingStandards = true;
    });
    try {
      final stds = await ApiService.getStandardsByBoard(board);
      if (!mounted) return;
      setState(() {
        _standards = stds;
        _loadingStandards = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingStandards = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Could not load standards: $e'),
        backgroundColor: const Color(AppColors.error),
      ));
    }
  }

  // Step 2 → Step 3
  Future<void> _onStandardSelected(Standard std) async {
    setState(() {
      _selectedStandard = std;
      _selectedSubject = null;
      _subjects = [];
      _loadingSubjects = true;
    });
    try {
      final subs = await ApiService.getSubjectsByStandard(std.id);
      if (!mounted) return;
      setState(() {
        _subjects = subs;
        _loadingSubjects = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingSubjects = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Could not load subjects: $e'),
        backgroundColor: const Color(AppColors.error),
      ));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedBoard == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a board first.')));
      return;
    }
    if (_selectedStandard == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a standard (class).')));
      return;
    }
    if (_selectedSubject == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a subject.')));
      return;
    }

    setState(() => _submitting = true);
    try {
      await ApiService.createCourse({
        'title': _titleCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'standard_id': _selectedStandard!.id,
        'subject_id': _selectedSubject!.id,
        if (_thumbCtrl.text.trim().isNotEmpty)
          'thumbnail': _thumbCtrl.text.trim(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Course created successfully! 🎉'),
        backgroundColor: const Color(AppColors.success),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
      context.go('/teacher/courses');
    } catch (e) {
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString()),
        backgroundColor: const Color(AppColors.error),
      ));
    }
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  Widget _sectionLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(text,
        style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(AppColors.textSecondary))),
  );

  Widget _dropdownBox({required Widget child}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(AppColors.border)),
    ),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Course')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Course Details',
                  style: Theme.of(context).textTheme.displaySmall),
              const SizedBox(height: 24),

              // ── Basic info ────────────────────────────────────────────
              YKTextField(
                label: 'Course Title',
                hint: 'e.g. Complete Mathematics – Class 10',
                controller: _titleCtrl,
                prefix: const Icon(Icons.title),
                validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Title required' : null,
              ),
              const SizedBox(height: 16),
              YKTextField(
                label: 'Description',
                hint: 'What will students learn in this course?',
                controller: _descCtrl,
                maxLines: 4,
                prefix: const Icon(Icons.description_outlined),
                validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Description required' : null,
              ),
              const SizedBox(height: 28),

              // ── Step 1 : Board ────────────────────────────────────────
              _sectionLabel('Step 1 — Select Board'),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: _boards.map((b) {
                  final isSelected = _selectedBoard == b;
                  return ChoiceChip(
                    label: Text(b,
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : const Color(AppColors.textPrimary))),
                    selected: isSelected,
                    selectedColor: const Color(AppColors.primary),
                    backgroundColor: Colors.white,
                    side: BorderSide(
                        color: isSelected
                            ? const Color(AppColors.primary)
                            : const Color(AppColors.border)),
                    onSelected: (_) => _onBoardSelected(b),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),

              // ── Step 2 : Standard ─────────────────────────────────────
              if (_selectedBoard != null) ...[
                _sectionLabel('Step 2 — Select Class / Standard'),
                if (_loadingStandards)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_standards.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text('No standards found for $_selectedBoard.',
                        style:
                        const TextStyle(color: Color(AppColors.textMuted))),
                  )
                else
                  _dropdownBox(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<Standard>(
                        value: _selectedStandard,
                        isExpanded: true,
                        hint: const Text('Select class (5 – 12)'),
                        items: _standards
                            .map((s) => DropdownMenuItem(
                          value: s,
                          child: Text(s.name),
                        ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) _onStandardSelected(v);
                        },
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
              ],

              // ── Step 3 : Subject ──────────────────────────────────────
              if (_selectedStandard != null) ...[
                _sectionLabel('Step 3 — Select Subject'),
                if (_loadingSubjects)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_subjects.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text('No subjects found for ${_selectedStandard!.name}.',
                        style:
                        const TextStyle(color: Color(AppColors.textMuted))),
                  )
                else
                  _dropdownBox(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<Subject>(
                        value: _selectedSubject,
                        isExpanded: true,
                        hint: const Text('Select subject'),
                        items: _subjects
                            .map((s) => DropdownMenuItem(
                          value: s,
                          child: Text(s.name),
                        ))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedSubject = v),
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
              ],

              // ── Optional thumbnail ────────────────────────────────────
              YKTextField(
                label: 'Thumbnail URL (optional)',
                hint: 'https://example.com/image.jpg',
                controller: _thumbCtrl,
                keyboardType: TextInputType.url,
                prefix: const Icon(Icons.image_outlined),
              ),
              const SizedBox(height: 32),

              LoadingButton(
                label: 'Create Course',
                isLoading: _submitting,
                onPressed: _submit,
                icon: Icons.add_circle_outline,
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}