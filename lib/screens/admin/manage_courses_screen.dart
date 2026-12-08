// lib/screens/admin/manage_courses_screen.dart
import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';
import '../../config/app_config.dart';
import '../../widgets/common_widgets.dart';
import 'edit_course_screen.dart';

class ManageCoursesScreen extends StatefulWidget {
  const ManageCoursesScreen({super.key});

  @override
  State<ManageCoursesScreen> createState() => _ManageCoursesScreenState();
}

class _ManageCoursesScreenState extends State<ManageCoursesScreen> {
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
      final data = await ApiService.getAllCoursesAdmin();
      if (!mounted) return;
      setState(() {
        _courses = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  // ✅ Publish / Unpublish
  Future<void> _togglePublish(Course c) async {
    final messenger = ScaffoldMessenger.of(context);

    try {
      if (c.isPublished) {
        await ApiService.unpublishCourse(c.id);
      } else {
        await ApiService.publishCourse(c.id);
      }

      await _load();

      if (!mounted) return;

      messenger.showSnackBar(SnackBar(
        content: Text(
            c.isPublished ? 'Course unpublished' : 'Course published ✅'),
        backgroundColor: c.isPublished ? Colors.orange : Colors.green,
      ));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  // ✅ DELETE COURSE (FIXED: safe context usage)
  Future<void> _deleteCourse(Course c) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Course"),
        content: Text("Are you sure you want to delete '${c.title}'?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      await ApiService.deleteCourse(c.id);
      await _load();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Course deleted ✅"),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  // ✅ EDIT COURSE
  void _editCourse(Course c) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditCourseScreen(course: c),
      ),
    );

    _load();
  }

  // ✅ DETAILS + ACTIONS
  void _showCourseDetails(Course c) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 20),

            Text(c.title,
                style: Theme.of(context).textTheme.headlineMedium),

            const SizedBox(height: 8),

            if (c.description != null && c.description!.isNotEmpty)
              Text(c.description!,
                  style: const TextStyle(color: Colors.grey)),

            const SizedBox(height: 16),

            _detailRow(Icons.play_circle_outline,
                '${c.totalVideos} videos'),

            _detailRow(
              Icons.star_outline,
              c.totalRating > 0
                  ? '${c.totalRating.toStringAsFixed(1)} rating'
                  : 'No ratings yet',
            ),

            _detailRow(
              c.isPublished
                  ? Icons.visibility
                  : Icons.visibility_off,
              c.isPublished ? 'Published' : 'Unpublished',
            ),

            const SizedBox(height: 24),

            // ✅ Publish button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  _togglePublish(c);
                },
                icon: Icon(c.isPublished
                    ? Icons.visibility_off
                    : Icons.publish),
                label:
                Text(c.isPublished ? 'Unpublish' : 'Publish'),
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                  c.isPublished ? Colors.orange : Colors.green,
                ),
              ),
            ),

            const SizedBox(height: 12),

            // ✅ Edit + Delete buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _editCourse(c);
                    },
                    icon: const Icon(Icons.edit),
                    label: const Text("Edit"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _deleteCourse(c);
                    },
                    icon:
                    const Icon(Icons.delete, color: Colors.red),
                    label: const Text(
                      "Delete",
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Icon(icon,
            size: 18,
            color: const Color(AppColors.textMuted)),
        const SizedBox(width: 10),
        Text(text,
            style: const TextStyle(fontSize: 14)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('All Courses')),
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
            ? const EmptyState(
          icon: Icons.school_outlined,
          title: 'No courses yet',
          subtitle:
          'Teachers can create courses from their dashboard',
        )
            : ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _courses.length,
          itemBuilder: (ctx, i) {
            final c = _courses[i];

            return InkWell(
              onTap: () => _showCourseDetails(c),
              borderRadius:
              BorderRadius.circular(12),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                  BorderRadius.circular(12),
                  border: Border.all(
                      color:
                      const Color(AppColors.border)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(
                            AppColors.primaryLight),
                        borderRadius:
                        BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.school,
                          color: Colors.white,
                          size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.title,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall,
                            maxLines: 1,
                            overflow:
                            TextOverflow.ellipsis,
                          ),
                          Text(
                            '${c.totalVideos} videos · Tap to manage',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        Container(
                          padding:
                          const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3),
                          decoration: BoxDecoration(
                            color: c.isPublished
                                ? const Color(
                                AppColors.success)
                                .withValues(alpha: 0.1)
                                : Colors.orange
                                .withValues(alpha: 0.1),
                            borderRadius:
                            BorderRadius.circular(8),
                          ),
                          child: Text(
                            c.isPublished
                                ? 'Published'
                                : 'Draft',
                            style: TextStyle(
                              color: c.isPublished
                                  ? const Color(
                                  AppColors.success)
                                  : Colors.orange,
                              fontSize: 11,
                              fontWeight:
                              FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Icon(Icons.chevron_right,
                            size: 16,
                            color: Colors.grey),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}