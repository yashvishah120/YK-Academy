// lib/screens/student/course_list_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';

class CourseListScreen extends StatefulWidget {
  const CourseListScreen({super.key});

  @override
  State<CourseListScreen> createState() => _CourseListScreenState();
}

class _CourseListScreenState extends State<CourseListScreen> {
  List<Course> _courses = [];
  List<Standard> _standards = [];   // FIX: loaded from backend, not hardcoded strings
  bool _loading = true;
  String? _error;
  final _searchCtrl = TextEditingController();
  int? _selectedStandardId;         // FIX: int ID, not string name

  @override
  void initState() {
    super.initState();
    _loadStandards();
  }

  /// Load standards from backend first, then load courses
  Future<void> _loadStandards() async {
    try {
      final standards = await ApiService.getStandards();
      if (mounted) setState(() => _standards = standards);
    } catch (_) {
      // Non-fatal: filters just won't show standard names
    }
    await _loadCourses();
  }

  Future<void> _loadCourses() async {
    setState(() { _loading = true; _error = null; });
    try {
      // FIX: pass standardId (int) not standard (string)
      final courses = await ApiService.getCourses(
        standardId: _selectedStandardId,
        search: _searchCtrl.text.isNotEmpty ? _searchCtrl.text : null,
      );
      setState(() { _courses = courses; _loading = false; });
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore Courses'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _searchCtrl,
              onSubmitted: (_) => _loadCourses(),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search courses...',
                hintStyle: const TextStyle(color: Colors.white54),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.15),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                prefixIcon: const Icon(Icons.search, color: Colors.white70),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.white70),
                        onPressed: () { _searchCtrl.clear(); _loadCourses(); },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
        children: [
          // Standard filter chips — built from real Standard objects with IDs
          Container(
            height: 50,
            color: Colors.white,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                _filterChip(
                  'All',
                  _selectedStandardId == null,
                  () {
                    setState(() => _selectedStandardId = null);
                    _loadCourses();
                  },
                ),
                const SizedBox(width: 8),
                // FIX: use Standard.id for filtering, Standard.name for display
                ..._standards.map((s) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _filterChip(
                    s.name,
                    _selectedStandardId == s.id,
                    () {
                      setState(() =>
                          _selectedStandardId = _selectedStandardId == s.id ? null : s.id);
                      _loadCourses();
                    },
                  ),
                )),
              ],
            ),
          ),
          const Divider(height: 1),

          // Course list
          Expanded(
            child: _loading
                ? const Padding(padding: EdgeInsets.all(20), child: ShimmerList())
                : _error != null
                    ? ErrorBanner(message: _error!, onRetry: _loadCourses)
                    : _courses.isEmpty
                        ? EmptyState(
                            icon: Icons.search_off,
                            title: 'No courses found',
                            subtitle: 'Try different filters',
                            actionLabel: 'Clear filters',
                            onAction: () {
                              setState(() {
                                _selectedStandardId = null;
                                _searchCtrl.clear();
                              });
                              _loadCourses();
                            },
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _courses.length,
                            itemBuilder: (ctx, i) => CourseCard(
                              title: _courses[i].title,
                              subject: '',
                              standard: _standards
                                  .where((s) => s.id == _courses[i].standardId)
                                  .map((s) => s.name)
                                  .firstOrNull ?? '',
                              thumbnailUrl: _courses[i].thumbnail,
                              totalVideos: _courses[i].totalVideos,
                              onTap: () => context.go('/courses/${_courses[i].id}'),
                            ),
                          ),
          ),
        ],
        ),
      ),
    );
  }

  Widget _filterChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(AppColors.accent) : const Color(AppColors.surface),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? const Color(AppColors.accent) : const Color(AppColors.border),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : const Color(AppColors.textSecondary),
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
