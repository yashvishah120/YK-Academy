// ─────────────────────────────────────────────────────────────────────────────
//  TeacherCreateCourseScreen — board → standard → subject cascade picker
//  Uses PUBLIC endpoints: /api/courses/browse/standards & /api/courses/browse/subjects
//  Works on web (responsive) + mobile
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../services/api_service.dart';
import '../../config/app_config.dart';

class TeacherCreateCourseScreen extends StatefulWidget {
  /// If editing existing course, pass its data
  final Map<String, dynamic>? existingCourse;

  const TeacherCreateCourseScreen({
    super.key,
    this.existingCourse,
  });

  @override
  State<TeacherCreateCourseScreen> createState() => _TeacherCreateCourseScreenState();
}

class _TeacherCreateCourseScreenState extends State<TeacherCreateCourseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl  = TextEditingController();

  final List<String> _boards = ['GSEB', 'CBSE', 'ICSE'];
  List<Map<String, dynamic>> _standards = [];
  List<Map<String, dynamic>> _subjects  = [];

  String? _selectedBoard;
  int?    _selectedStandardId;
  String? _selectedStandardName;
  int?    _selectedSubjectId;

  bool _loadingStandards = false;
  bool _loadingSubjects  = false;
  bool _saving           = false;
  String? _error;
  String? _success;
  int?    _createdCourseId;

  bool get _isEdit => widget.existingCourse != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      final c = widget.existingCourse!;
      _titleCtrl.text     = c['title'] ?? '';
      _descCtrl.text      = c['description'] ?? '';
      _selectedStandardId = c['standard_id'];
      _selectedSubjectId  = c['subject_id'];
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Map<String, String> get _authHeaders => {
    'Content-Type' : 'application/json',
    if (ApiService.token != null) 'Authorization': 'Bearer ${ApiService.token}',
  };

  // ── Network ──

  Future<void> _fetchStandards(String board) async {
    setState(() {
      _loadingStandards      = true;
      _standards             = [];
      _selectedStandardId    = null;
      _selectedStandardName  = null;
      _subjects              = [];
      _selectedSubjectId     = null;
    });
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.baseUrl}/courses/browse/standards?board=${Uri.encodeComponent(board)}'),
      );
      if (res.statusCode == 200 && mounted) {
        setState(() {
          _standards        = List<Map<String, dynamic>>.from(jsonDecode(res.body));
          _loadingStandards = false;
        });
      } else {
        setState(() => _loadingStandards = false);
      }
    } catch (e) {
      setState(() { _loadingStandards = false; _error = 'Could not load standards: $e'; });
    }
  }

  Future<void> _fetchSubjects(int standardId) async {
    setState(() { _loadingSubjects = true; _subjects = []; _selectedSubjectId = null; });
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.baseUrl}/courses/browse/subjects?standard_id=$standardId'),
      );
      if (res.statusCode == 200 && mounted) {
        setState(() {
          _subjects        = List<Map<String, dynamic>>.from(jsonDecode(res.body));
          _loadingSubjects = false;
        });
      } else {
        setState(() => _loadingSubjects = false);
      }
    } catch (e) {
      setState(() { _loadingSubjects = false; _error = 'Could not load subjects: $e'; });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _saving = true; _error = null; _success = null; });

    final body = jsonEncode({
      'title'       : _titleCtrl.text.trim(),
      'description' : _descCtrl.text.trim(),
      'standard_id' : _selectedStandardId,
      'subject_id'  : _selectedSubjectId,
    });

    try {
      final http.Response res;
      if (_isEdit) {
        res = await http.put(
          Uri.parse('${AppConfig.baseUrl}/courses/${widget.existingCourse!['id']}'),
          headers: _authHeaders, body: body,
        );
      } else {
        res = await http.post(
          Uri.parse('${AppConfig.baseUrl}/courses/'),
          headers: _authHeaders, body: body,
        );
      }

      if ((res.statusCode == 201 || res.statusCode == 200) && mounted) {
        final data = jsonDecode(res.body);
        setState(() {
          _saving         = false;
          _success        = _isEdit ? 'Course updated!' : 'Course created!';
          _createdCourseId = data['id'];
        });
        if (!_isEdit) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Course created! Now add chapters & videos.'),
              backgroundColor: Colors.green,
              action: SnackBarAction(
                label: 'Add Chapters',
                textColor: Colors.white,
                onPressed: () {
                  context.push('/teacher/courses/$_createdCourseId/content');
                },
              ),
            ),
          );
        }
      } else {
        final err = jsonDecode(res.body);
        setState(() { _saving = false; _error = err['detail'] ?? 'Save failed'; });
      }
    } catch (e) {
      setState(() { _saving = false; _error = e.toString(); });
    }
  }

  // ── UI ──

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 700;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Course' : 'Create Course'),
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        leading: BackButton(onPressed: () => Navigator.of(context).pop()),
        actions: [
          if (_createdCourseId != null)
            TextButton.icon(
              icon: const Icon(Icons.add_box, color: Colors.white),
              label: const Text('Add Chapters', style: TextStyle(color: Colors.white)),
              onPressed: () => context.push('/teacher/courses/$_createdCourseId/content'),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: isWide ? 100 : 20, vertical: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sectionTitle('Course Info'),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _titleCtrl,
                    decoration: _input('Course Title', Icons.book),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Title is required' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _descCtrl,
                    decoration: _input('Description (optional)', Icons.description),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 24),
                  _sectionTitle('Board & Standard'),
                  const SizedBox(height: 4),
                  const Text(
                    'Select the board and class for this course. Students must have a matching subscription to enroll.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 12),
                  _buildBoardSelector(),
                  const SizedBox(height: 14),
                  _buildStandardDropdown(),
                  const SizedBox(height: 14),
                  _buildSubjectDropdown(),
                  const SizedBox(height: 24),
                  if (_error != null) _buildAlert(_error!, Colors.red),
                  if (_success != null) _buildAlert(_success!, Colors.green),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6C63FF),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _saving
                          ? const SizedBox(width: 22, height: 22,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text(
                              _isEdit ? 'Update Course' : 'Create Course',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (!_isEdit) _buildNextStepsCard(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String t) => Text(t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16));

  InputDecoration _input(String hint, IconData icon) => InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      );

  Widget _buildAlert(String msg, Color color) => Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Text(msg, style: TextStyle(color: color)),
      );

  Widget _buildBoardSelector() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Select Board', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            children: _boards.map((b) {
              final sel = _selectedBoard == b;
              return ChoiceChip(
                label: Text(b),
                selected: sel,
                onSelected: (_) {
                  setState(() => _selectedBoard = b);
                  _fetchStandards(b);
                },
                selectedColor: const Color(0xFF6C63FF),
                labelStyle: TextStyle(color: sel ? Colors.white : Colors.black87, fontWeight: FontWeight.w600),
              );
            }).toList(),
          ),
        ],
      );

  Widget _buildStandardDropdown() {
    if (_selectedBoard == null) {
      return const Text('← Select a board to see standards', style: TextStyle(color: Colors.grey));
    }
    if (_loadingStandards) return const Center(child: CircularProgressIndicator());
    if (_standards.isEmpty) {
      return _buildAlert(
        'No standards found for $_selectedBoard.\n'
        'Ask your admin to run POST /api/admin/seed to populate data.',
        Colors.orange,
      );
    }
    return DropdownButtonFormField<int>(
      initialValue: _selectedStandardId,
      hint: const Text('Select Standard / Class'),
      decoration: _input('Standard', Icons.class_),
      items: _standards.map((s) => DropdownMenuItem<int>(
        value: s['id'] as int,
        child: Text('${s['name']} — $_selectedBoard'),
      )).toList(),
      onChanged: (id) {
        final s = _standards.firstWhere((s) => s['id'] == id);
        setState(() { _selectedStandardId = id; _selectedStandardName = s['name']; });
        _fetchSubjects(id!);
      },
    );
  }

  Widget _buildSubjectDropdown() {
    if (_selectedStandardId == null) return const SizedBox.shrink();
    if (_loadingSubjects) return const Center(child: CircularProgressIndicator());
    if (_subjects.isEmpty) {
      return _buildAlert('No subjects found for this standard.', Colors.orange);
    }
    return DropdownButtonFormField<int>(
      initialValue: _selectedSubjectId,
      hint: const Text('Select Subject (optional)'),
      decoration: _input('Subject', Icons.subject),
      items: [
        const DropdownMenuItem<int>(value: null, child: Text('— No specific subject —')),
        ..._subjects.map((s) => DropdownMenuItem<int>(
          value: s['id'] as int,
          child: Row(children: [
            Text(s['icon'] ?? '📚'),
            const SizedBox(width: 8),
            Text(s['name']),
          ]),
        )),
      ],
      onChanged: (id) => setState(() => _selectedSubjectId = id),
    );
  }

  Widget _buildNextStepsCard() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.blue.shade200),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('📋 After creating:', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 6),
            Text('1. Add chapters to your course'),
            Text('2. Upload videos for each chapter'),
            Text('3. Add MCQ quizzes to unlock next chapter'),
            Text('4. Publish the course when ready'),
          ],
        ),
      );
}
