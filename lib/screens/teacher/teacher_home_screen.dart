// lib/screens/teacher/teacher_home_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';
import '../courses/teacher_create_course_screen.dart';
import 'course_students_screen.dart';

class TeacherHomeScreen extends StatefulWidget {
  const TeacherHomeScreen({super.key});
  @override State<TeacherHomeScreen> createState() => _TeacherHomeScreenState();
}

class _TeacherHomeScreenState extends State<TeacherHomeScreen> {
  int _tabIndex = 0;
  List<Course> _courses = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final courses = await ApiService.getTeacherCourses();
      if (!mounted) return;
      setState(() { _courses = courses; _loading = false; });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _createCourse() {
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => const TeacherCreateCourseScreen(existingCourse: null),
    )).then((_) => _load());
  }

  void _editCourse(Course course) {
    final courseMap = <String, dynamic>{
      'id': course.id, 'title': course.title, 'description': course.description,
      'thumbnail': course.thumbnail, 'standard_id': course.standardId,
      'subject_id': course.subjectId, 'is_published': course.isPublished,
      'total_videos': course.totalVideos,
      'chapters': course.chapters.map((ch) => {
        'id': ch.id, 'title': ch.title, 'order': ch.order,
      }).toList(),
    };
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => TeacherCreateCourseScreen(existingCourse: courseMap),
    )).then((_) => _load());
  }

  Future<void> _deleteCourse(Course c) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Course'),
        content: Text('Delete "${c.title}"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    try {
      await ApiService.delete('/courses/${c.id}');
      _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Course deleted'), backgroundColor: Colors.green));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
    }
  }

  Future<void> _publishCourse(int courseId) async {
    try {
      await ApiService.publishCourse(courseId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Course published! ✅'), backgroundColor: Colors.green));
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final isWide = MediaQuery.of(context).size.width > 700;

    return Scaffold(
      appBar: AppBar(
        title: Text(user != null ? 'Teacher: ${user.firstname}' : 'Teacher'),
        backgroundColor: const Color(AppColors.primary),
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () async => await auth.logout(),
          ),
        ],
      ),
      floatingActionButton: _tabIndex == 0
          ? FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('New Course'),
        backgroundColor: const Color(AppColors.primary),
        onPressed: _createCourse,
      )
          : null,
      body: isWide ? _wideLayout(user) : _mobileLayout(user),
      bottomNavigationBar: isWide ? null : NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.library_books_outlined),
              selectedIcon: Icon(Icons.library_books), label: 'My Courses'),
          NavigationDestination(icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _wideLayout(user) => Row(children: [
    Container(width: 200, color: const Color(AppColors.surface),
        child: ListView(children: [
          const SizedBox(height: 20),
          _navTile(Icons.library_books, 'My Courses', 0),
          _navTile(Icons.person, 'Profile', 1),
        ])),
    Expanded(child: _content(user)),
  ]);

  Widget _mobileLayout(user) => _content(user);

  Widget _navTile(IconData icon, String label, int i) => ListTile(
    leading: Icon(icon, color: _tabIndex == i ? const Color(AppColors.primary) : Colors.grey),
    title: Text(label, style: TextStyle(
        color: _tabIndex == i ? const Color(AppColors.primary) : Colors.black87)),
    selected: _tabIndex == i,
    onTap: () => setState(() => _tabIndex = i),
  );

  Widget _content(user) {
    switch (_tabIndex) {
      case 0: return _coursesTab();
      case 1: return _TeacherProfileTab(onReload: _load);
      default: return _coursesTab();
    }
  }

  Widget _coursesTab() => _loading
      ? const Center(child: CircularProgressIndicator())
      : RefreshIndicator(
    onRefresh: _load,
    child: _courses.isEmpty
        ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.library_books_outlined, size: 80, color: Colors.grey),
      const SizedBox(height: 16),
      const Text('No courses yet', style: TextStyle(color: Colors.grey, fontSize: 16)),
      const SizedBox(height: 12),
      ElevatedButton.icon(
        icon: const Icon(Icons.add), label: const Text('Create Course'),
        onPressed: _createCourse,
        style: ElevatedButton.styleFrom(
            backgroundColor: const Color(AppColors.primary), foregroundColor: Colors.white),
      ),
    ]))
        : ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _courses.length,
      itemBuilder: (_, i) => _courseCard(_courses[i]),
    ),
  );

  Widget _courseCard(Course c) {
    final isPublished  = c.isPublished;
    final chapterCount = c.chapters.length;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(c.title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                maxLines: 2, overflow: TextOverflow.ellipsis)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isPublished
                    ? Colors.green.withValues(alpha: 0.12)
                    : Colors.orange.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(isPublished ? 'Published' : 'Draft',
                  style: TextStyle(fontSize: 11,
                      color: isPublished ? Colors.green : Colors.orange,
                      fontWeight: FontWeight.bold)),
            ),
          ]),
          const SizedBox(height: 6),
          Text('$chapterCount chapter${chapterCount == 1 ? "" : "s"} · ${c.totalVideos} videos',
              style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: OutlinedButton.icon(
                icon: const Icon(Icons.edit, size: 16), label: const Text('Edit'),
                onPressed: () => _editCourse(c))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(
                icon: const Icon(Icons.add_box, size: 16), label: const Text('Chapters'),
                onPressed: () => context.push('/teacher/courses/${c.id}/content').then((_) => _load()))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(
                icon: const Icon(Icons.delete_outline, size: 16),
                label: const Text('Delete'),
                style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red, side: const BorderSide(color: Colors.red)),
                onPressed: () => _deleteCourse(c))),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: OutlinedButton.icon(
                icon: const Icon(Icons.people_outline, size: 16),
                label: const Text('Students'),
                style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(AppColors.primary),
                    side: const BorderSide(color: Color(AppColors.primary))),
                onPressed: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => CourseStudentsScreen(courseId: c.id, courseTitle: c.title))))),
            if (!isPublished) ...[
              const SizedBox(width: 8),
              Expanded(child: ElevatedButton.icon(
                  icon: const Icon(Icons.publish, size: 16), label: const Text('Publish'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green, foregroundColor: Colors.white),
                  onPressed: () => _publishCourse(c.id))),
            ],
          ]),
        ]),
      ),
    );
  }
}

// ── Teacher Profile Tab (editable, shows salary & subject) ──────────────────
class _TeacherProfileTab extends StatefulWidget {
  final VoidCallback onReload;
  const _TeacherProfileTab({required this.onReload});
  @override State<_TeacherProfileTab> createState() => _TeacherProfileTabState();
}

class _TeacherProfileTabState extends State<_TeacherProfileTab> {
  final _firstCtrl   = TextEditingController();
  final _lastCtrl    = TextEditingController();
  final _phoneCtrl   = TextEditingController();
  final _oldPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();

  bool _editing      = false;
  bool _saving       = false;
  bool _showPass     = false;
  bool _changingPass = false;
  String _subject    = 'Mathematics';
  double _salary     = 400;

  @override void dispose() {
    _firstCtrl.dispose(); _lastCtrl.dispose(); _phoneCtrl.dispose();
    _oldPassCtrl.dispose(); _newPassCtrl.dispose();
    super.dispose();
  }

  void _startEdit(User user) {
    _firstCtrl.text = user.firstname;
    _lastCtrl.text  = user.lastname;
    _phoneCtrl.text = user.phone ?? '';
    _subject = user.subjectSpecialization ?? 'Mathematics';
    _salary  = user.salary ?? 400;
    setState(() => _editing = true);
  }

  Map<String, double> get _range =>
      ApiService.subjectSalaryRanges[_subject] ?? {'min': 200, 'max': 500};

  void _onSubjectChanged(String s) {
    final r = ApiService.subjectSalaryRanges[s] ?? {'min': 200, 'max': 500};
    setState(() {
      _subject = s;
      _salary  = _salary.clamp(r['min']!, r['max']!).toDouble();
    });
  }

  Future<void> _save(AuthProvider auth) async {
    setState(() => _saving = true);
    try {
      final updated = await ApiService.updateMyProfile({
        'firstname': _firstCtrl.text.trim(),
        'lastname':  _lastCtrl.text.trim(),
        'phone':     _phoneCtrl.text.trim(),
        'subject_specialization': _subject,
        'salary': _salary,
      });
      await auth.updateUser(updated);
      if (!mounted) return;
      setState(() { _saving = false; _editing = false; });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Profile updated'), backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString()), backgroundColor: const Color(AppColors.error)));
    }
  }

  Future<void> _changePassword() async {
    if (_oldPassCtrl.text.isEmpty || _newPassCtrl.text.isEmpty) return;
    setState(() => _changingPass = true);
    try {
      await ApiService.changePassword(_oldPassCtrl.text, _newPassCtrl.text);
      if (!mounted) return;
      setState(() { _changingPass = false; _showPass = false; });
      _oldPassCtrl.clear(); _newPassCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Password updated'), backgroundColor: Colors.green));
    } catch (e) {
      if (!mounted) return;
      setState(() => _changingPass = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString()), backgroundColor: const Color(AppColors.error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user!;
    final range = _range;

    return ListView(padding: const EdgeInsets.all(20), children: [
      // Avatar header
      Center(child: Column(children: [
        CircleAvatar(
          radius: 44, backgroundColor: const Color(AppColors.primary),
          child: Text('${user.firstname[0]}${user.lastname[0]}',
              style: const TextStyle(fontSize: 28, color: Colors.white, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 12),
        Text(user.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        Text(user.email, style: const TextStyle(color: Colors.grey)),
        const SizedBox(height: 6),
        if (user.subjectSpecialization != null)
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                  color: const Color(AppColors.accent).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20)),
              child: Text('${user.subjectSpecialization} Teacher',
                  style: const TextStyle(color: Color(AppColors.accent), fontWeight: FontWeight.w600))),
        if (!_editing)
          TextButton.icon(
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Edit Profile'),
            onPressed: () => _startEdit(user),
          ),
      ])),
      const SizedBox(height: 20),

      // Edit form
      if (_editing) ...[
        _card('Edit Profile', [
          Padding(padding: const EdgeInsets.all(16), child: Column(children: [
            Row(children: [
              Expanded(child: YKTextField(label: 'First Name', controller: _firstCtrl,
                  prefix: const Icon(Icons.person_outline, size: 18))),
              const SizedBox(width: 12),
              Expanded(child: YKTextField(label: 'Last Name', controller: _lastCtrl)),
            ]),
            const SizedBox(height: 12),
            YKTextField(label: 'Phone', controller: _phoneCtrl,
                prefix: const Icon(Icons.phone_outlined, size: 18),
                keyboardType: TextInputType.phone),
            const SizedBox(height: 16),

            // Subject dropdown
            Text('Subject Specialization', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(AppColors.border))),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _subject, isExpanded: true,
                  items: ApiService.subjectSalaryRanges.keys.map((s) =>
                      DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) { if (v != null) _onSubjectChanged(v); },
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Salary slider
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Daily Salary Rate', style: Theme.of(context).textTheme.headlineSmall),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(AppColors.success).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(AppColors.success).withValues(alpha: 0.3)),
                ),
                child: Text('₹${_salary.toInt()}/day',
                    style: const TextStyle(fontWeight: FontWeight.w700,
                        color: Color(AppColors.success), fontSize: 15)),
              ),
            ]),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('₹${range['min']!.toInt()}',
                  style: const TextStyle(fontSize: 12, color: Color(AppColors.textMuted))),
              Text('Range for $_subject',
                  style: const TextStyle(fontSize: 11, color: Color(AppColors.textMuted))),
              Text('₹${range['max']!.toInt()}',
                  style: const TextStyle(fontSize: 12, color: Color(AppColors.textMuted))),
            ]),
            Slider(
              value: _salary, min: range['min']!, max: range['max']!,
              divisions: ((range['max']! - range['min']!) ~/ 10),
              activeColor: const Color(AppColors.accent),
              onChanged: (v) => setState(() => _salary = v),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: OutlinedButton(
                  onPressed: () => setState(() => _editing = false), child: const Text('Cancel'))),
              const SizedBox(width: 12),
              Expanded(child: LoadingButton(
                  label: 'Save Changes', isLoading: _saving,
                  onPressed: () => _save(auth))),
            ]),
          ])),
        ]),
        const SizedBox(height: 16),
      ],

      // Info cards (read-only)
      if (!_editing) ...[
        _card('Account Info', [
          _row(Icons.person_outline, 'Name', user.name, const Color(AppColors.primary)),
          const Divider(height: 1),
          _row(Icons.email_outlined, 'Email', user.email, const Color(AppColors.primary)),
          if (user.phone != null) ...[
            const Divider(height: 1),
            _row(Icons.phone_outlined, 'Phone', user.phone!, const Color(AppColors.primary)),
          ],
        ]),
        const SizedBox(height: 16),

        _card('Teaching Info', [
          _row(Icons.subject, 'Subject',
              user.subjectSpecialization ?? 'Not set', const Color(AppColors.accent)),
          const Divider(height: 1),
          _row(Icons.payments_outlined, 'Daily Salary',
              user.salary != null
                  ? '₹${user.salary!.toInt()}/day  (est. ₹${(user.salary! * 26).toInt()}/month)'
                  : 'Not set',
              const Color(AppColors.success)),
        ]),
        const SizedBox(height: 16),
      ],

      // Password change
      _card('Security', [
        InkWell(
          onTap: () => setState(() => _showPass = !_showPass),
          child: _row(Icons.lock_outline, 'Change Password',
              _showPass ? 'Tap to collapse' : 'Tap to change',
              const Color(AppColors.warning)),
        ),
        if (_showPass) ...[
          const Divider(height: 1),
          Padding(padding: const EdgeInsets.all(16), child: Column(children: [
            YKTextField(label: 'Current Password', controller: _oldPassCtrl,
                obscureText: true, prefix: const Icon(Icons.lock_outline, size: 18)),
            const SizedBox(height: 12),
            YKTextField(label: 'New Password', controller: _newPassCtrl,
                obscureText: true, prefix: const Icon(Icons.lock_reset, size: 18)),
            const SizedBox(height: 16),
            LoadingButton(label: 'Update Password', isLoading: _changingPass,
                onPressed: _changePassword),
          ])),
        ],
      ]),
      const SizedBox(height: 32),
    ]);
  }

  Widget _row(IconData icon, String label, String value, Color color) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(children: [
          Icon(icon, color: color, size: 20), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 11, color: Color(AppColors.textMuted))),
            Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500,
                color: Color(AppColors.textPrimary))),
          ])),
        ]),
      );

  Widget _card(String title, List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
      Container(
        width: double.infinity,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(AppColors.border))),
        child: Column(children: children),
      ),
    ],
  );
}