// lib/screens/student/browse_screen.dart
// Flow: Board → Standard → Subject → Courses
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';

class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key});
  @override State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  // Step: 0=Board, 1=Standard, 2=Subject, 3=Courses
  int _step = 0;
  String? _board;
  Standard? _standard;
  Subject? _subject;

  List<Standard> _standards = [];
  List<Subject>  _subjects  = [];
  List<Course>   _courses   = [];
  bool _loading = false;

  static const _boards = [
    {'name': 'GSEB', 'full': 'Gujarat State Examination Board', 'color': 0xFFFF6B35, 'icon': '🏫'},
    {'name': 'CBSE', 'full': 'Central Board of Secondary Education', 'color': 0xFF3B82F6, 'icon': '🏛️'},
    {'name': 'ICSE', 'full': 'Indian Certificate of Secondary Education', 'color': 0xFF22C55E, 'icon': '📚'},
  ];

  Future<void> _selectBoard(String board) async {
    setState(() { _board = board; _loading = true; });
    final stds = await ApiService.getStandardsByBoard(board);
    setState(() { _standards = stds; _loading = false; _step = 1; });
  }

  Future<void> _selectStandard(Standard std) async {
    setState(() { _standard = std; _loading = true; });
    final subs = await ApiService.getSubjectsByStandard(std.id);
    setState(() { _subjects = subs; _loading = false; _step = 2; });
  }

  Future<void> _selectSubject(Subject sub) async {
    setState(() { _subject = sub; _loading = true; });
    final courses = await ApiService.getCourses(
        standardId: _standard!.id, subjectId: sub.id);
    setState(() { _courses = courses; _loading = false; _step = 3; });
  }

  void _goBack() {
    setState(() {
      if (_step == 3) { _step = 2; _courses = []; }
      else if (_step == 2) { _step = 1; _subjects = []; }
      else if (_step == 1) { _step = 0; _standards = []; _board = null; }
    });
  }

  String get _title {
    if (_step == 0) return 'Select Board';
    if (_step == 1) return '$_board · Select Class';
    if (_step == 2) return '${_standard?.name} · Select Subject';
    return '${_subject?.name} Courses';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        leading: _step > 0
          ? IconButton(icon: const Icon(Icons.arrow_back), onPressed: _goBack)
          : null,
        backgroundColor: const Color(AppColors.primary),
        foregroundColor: Colors.white,
      ),
      body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _buildStep(),
    );
  }

  Widget _buildStep() {
    if (_step == 0) return _boardStep();
    if (_step == 1) return _standardStep();
    if (_step == 2) return _subjectStep();
    return _courseStep();
  }

  Widget _boardStep() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Choose your board', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('Select the board you study under', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 24),
          ..._boards.map((b) => _boardCard(b['name'] as String, b['full'] as String,
              Color(b['color'] as int), b['icon'] as String)),
        ],
      ),
    );
  }

  Widget _boardCard(String name, String full, Color color, String icon) {
    return GestureDetector(
      onTap: () => _selectBoard(name),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [color, color.withValues(alpha: 0.7)],
              begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Row(children: [
          Text(icon, style: const TextStyle(fontSize: 40)),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: const TextStyle(color: Colors.white, fontSize: 24,
                fontWeight: FontWeight.w800, fontFamily: 'Poppins')),
            Text(full, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ])),
          const Icon(Icons.arrow_forward_ios, color: Colors.white70),
        ]),
      ),
    );
  }

  Widget _standardStep() {
    return GridView.builder(
      padding: const EdgeInsets.all(20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.1),
      itemCount: _standards.length,
      itemBuilder: (ctx, i) {
        final s = _standards[i];
        return GestureDetector(
          onTap: () => _selectStandard(s),
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(AppColors.primary), Color(AppColors.primaryLight)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('${s.number}', style: const TextStyle(color: Colors.white,
                  fontSize: 32, fontWeight: FontWeight.w800, fontFamily: 'Poppins')),
              const Text('Class', style: TextStyle(color: Colors.white70, fontSize: 12)),
            ]),
          ),
        );
      },
    );
  }

  Widget _subjectStep() {
    return GridView.builder(
      padding: const EdgeInsets.all(20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, crossAxisSpacing: 14, mainAxisSpacing: 14, childAspectRatio: 1.3),
      itemCount: _subjects.length,
      itemBuilder: (ctx, i) {
        final s = _subjects[i];
        final color = _hexColor(s.color) ?? const Color(AppColors.accent);
        return GestureDetector(
          onTap: () => _selectSubject(s),
          child: Container(
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(s.icon ?? '📖', style: const TextStyle(fontSize: 36)),
              const SizedBox(height: 8),
              Text(s.name, style: TextStyle(color: color, fontSize: 14,
                  fontWeight: FontWeight.w700, fontFamily: 'Poppins'),
                  textAlign: TextAlign.center),
            ]),
          ),
        );
      },
    );
  }

  Widget _courseStep() {
    if (_courses.isEmpty) {
      return EmptyState(
        icon: Icons.school_outlined,
        title: 'No courses yet',
        subtitle: 'Courses for ${_subject?.name} · ${_standard?.name} will appear here',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _courses.length,
      itemBuilder: (ctx, i) {
        final c = _courses[i];
        return GestureDetector(
          onTap: () => context.go('/courses/${c.id}'),
          child: Container(
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(AppColors.border)),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8, offset: const Offset(0, 2))],
            ),
            child: Row(children: [
              ClipRRect(
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
                child: Container(
                  width: 90, height: 90,
                  color: const Color(AppColors.primaryLight),
                  child: c.thumbnail != null
                    ? Image.network(c.thumbnail!, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.school, color: Colors.white, size: 36))
                    : const Icon(Icons.school, color: Colors.white, size: 36),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(c.title, style: const TextStyle(fontWeight: FontWeight.w700,
                        fontSize: 14, fontFamily: 'Poppins'), maxLines: 2, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Row(children: [
                      const Icon(Icons.play_circle_outline, size: 14, color: Color(AppColors.textMuted)),
                      const SizedBox(width: 4),
                      Text('${c.totalVideos} videos',
                          style: const TextStyle(fontSize: 12, color: Color(AppColors.textMuted))),
                      const SizedBox(width: 12),
                      const Icon(Icons.book_outlined, size: 14, color: Color(AppColors.textMuted)),
                      const SizedBox(width: 4),
                      Text('${c.chapters.length} chapters',
                          style: const TextStyle(fontSize: 12, color: Color(AppColors.textMuted))),
                    ]),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(AppColors.success).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text('Enroll Now →',
                          style: TextStyle(color: Color(AppColors.success), fontSize: 11,
                              fontWeight: FontWeight.w600)),
                    ),
                  ]),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }

  Color? _hexColor(String? hex) {
    if (hex == null) return null;
    try { return Color(int.parse(hex.replaceFirst('#', '0xFF'))); } catch (_) { return null; }
  }
}
