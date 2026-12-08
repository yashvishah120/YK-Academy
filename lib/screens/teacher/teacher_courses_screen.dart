// lib/screens/teacher/teacher_courses_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';

class TeacherCoursesScreen extends StatefulWidget {
  const TeacherCoursesScreen({super.key});

  @override
  State<TeacherCoursesScreen> createState() => _TeacherCoursesScreenState();
}

class _TeacherCoursesScreenState extends State<TeacherCoursesScreen> {
  List<Course> _courses = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ApiService.getTeacherCourses();
      setState(() {
        _courses = data;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _publishCourse(int courseId) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ApiService.publishCourse(courseId);
      await _load();
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Course published! Students can now see it.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Color colorWithOpacity(Color color, double opacity) {
    final r = (color.r * 255.0).round().clamp(0, 255);
    final g = (color.g * 255.0).round().clamp(0, 255);
    final b = (color.b * 255.0).round().clamp(0, 255);
    final a = (opacity * 255.0).round().clamp(0, 255);
    return Color.fromARGB(a, r, g, b);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => context.go('/teacher/courses/create'),
            tooltip: 'Create Course',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Padding(
          padding: EdgeInsets.all(20),
          child: ShimmerList(),
        )
            : _error != null
            ? ErrorBanner(message: _error!, onRetry: _load)
            : _courses.isEmpty
            ? EmptyState(
          icon: Icons.video_library_outlined,
          title: 'No courses yet',
          subtitle: 'Create your first course to get started',
          actionLabel: 'Create Course',
          onAction: () => context.go('/teacher/courses/create'),
        )
            : ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _courses.length,
          itemBuilder: (ctx, i) {
            final c = _courses[i];
            return _TeacherCourseCard(
              course: c,
              onManage: () =>
                  context.go('/teacher/courses/${c.id}/content'),
              onPublish: () => _publishCourse(c.id),
              colorWithOpacity: colorWithOpacity,
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/teacher/courses/create'),
        backgroundColor: const Color(AppColors.accent),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'New Course',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _TeacherCourseCard extends StatelessWidget {
  final Course course;
  final VoidCallback onManage;
  final VoidCallback? onPublish;
  final Color Function(Color, double) colorWithOpacity;

  const _TeacherCourseCard({
    required this.course,
    required this.onManage,
    this.onPublish,
    required this.colorWithOpacity,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = course.isPublished
        ? colorWithOpacity(const Color(AppColors.success), 0.1)
        : colorWithOpacity(const Color(AppColors.error), 0.1);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  course.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  course.isPublished ? 'Active' : 'Inactive',
                  style: TextStyle(
                    color: course.isPublished
                        ? const Color(AppColors.success)
                        : const Color(AppColors.error),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _stat(Icons.play_circle_outline, '${course.totalVideos} videos'),
              const SizedBox(width: 16),
              _stat(
                Icons.star_outline,
                course.totalRating > 0
                    ? course.totalRating.toStringAsFixed(1)
                    : 'No ratings',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onManage,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Manage'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(AppColors.primary),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              if (!course.isPublished && onPublish != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onPublish,
                    icon: const Icon(Icons.publish, size: 18),
                    label: const Text('Publish'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(AppColors.success),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: const Color(AppColors.textMuted)),
        const SizedBox(width: 4),
        Text(label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(AppColors.textSecondary),
            )),
      ],
    );
  }
}