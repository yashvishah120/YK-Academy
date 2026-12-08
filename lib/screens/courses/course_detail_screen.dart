// ─────────────────────────────────────────────────────────────────────────────
//  CourseDetailScreen — with enrollment guard (board+standard subscription check)
//  Works on web (responsive) + mobile
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../services/api_service.dart';
import '../../config/app_config.dart';

class CourseDetailScreen extends StatefulWidget {
  final int courseId;

  const CourseDetailScreen({
    super.key,
    required this.courseId,
  });

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  Map<String, dynamic>? _course;
  bool _loading         = true;
  bool _enrolling       = false;
  bool _isEnrolled      = false;
  bool _hasSubForCourse = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Map<String, String> get _headers => {
    'Content-Type' : 'application/json',
    if (ApiService.token != null) 'Authorization': 'Bearer ${ApiService.token}',
  };

  Future<void> _loadAll() async {
    try {
      // Load course + enrollment status in parallel
      final results = await Future.wait([
        http.get(Uri.parse('${AppConfig.baseUrl}/courses/${widget.courseId}'), headers: _headers),
        http.get(Uri.parse('${AppConfig.baseUrl}/enrollment/my'),            headers: _headers),
      ]);

      final courseRes    = results[0];
      final enrollRes    = results[1];

      if (courseRes.statusCode != 200) throw Exception('Course not found');
      final course = jsonDecode(courseRes.body) as Map<String, dynamic>;

      // Check enrollment
      bool isEnrolled = false;
      if (enrollRes.statusCode == 200) {
        final enrollments = jsonDecode(enrollRes.body) as List;
        isEnrolled = enrollments.any((e) => e['course_id'] == widget.courseId);
      }

      // Check subscription for this course's standard
      bool hasSub = false;
      final stdId = course['standard_id'];
      if (stdId != null) {
        final subRes = await http.get(
          Uri.parse('${AppConfig.baseUrl}/subscription/check?course_standard_id=$stdId'),
          headers: _headers,
        );
        if (subRes.statusCode == 200) {
          hasSub = jsonDecode(subRes.body)['has_access'] == true;
        }
      } else {
        // Course has no standard restriction — any active sub works
        final activeRes = await http.get(
          Uri.parse('${AppConfig.baseUrl}/subscription/active'),
          headers: _headers,
        );
        if (activeRes.statusCode == 200) {
          hasSub = (jsonDecode(activeRes.body)['is_active'] == true);
        }
      }

      if (mounted) {
        setState(() {
          _course          = course;
          _isEnrolled      = isEnrolled;
          _hasSubForCourse = hasSub;
          _loading         = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _loading = false; _error = e.toString(); });
    }
  }

  Future<void> _enroll() async {
    if (!_hasSubForCourse) {
      _showSubscribePrompt();
      return;
    }
    setState(() => _enrolling = true);
    try {
      final res = await http.post(
        Uri.parse('${AppConfig.baseUrl}/enrollment/'),
        headers: _headers,
        body: jsonEncode({'course_id': widget.courseId}),
      );
      if (res.statusCode == 201) {
        setState(() { _isEnrolled = true; _enrolling = false; });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enrolled successfully! 🎉'), backgroundColor: Colors.green),
        );
      } else {
        final err = jsonDecode(res.body);
        final detail = err['detail'] ?? 'Enrollment failed';
        setState(() => _enrolling = false);
        // If it's a subscription error, prompt to subscribe
        if (detail.toString().toLowerCase().contains('subscription')) {
          _showSubscribePrompt(detail);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(detail), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      setState(() => _enrolling = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
      );
    }
  }

  void _showSubscribePrompt([String? message]) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.lock, color: Color(0xFF6C63FF)),
          SizedBox(width: 8),
          Text('Subscription Required'),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message ??
                'This course requires an active subscription for '
                '${_course?['board'] ?? ''} ${_course?['standard_name'] ?? ''}.',
            ),
            const SizedBox(height: 10),
            const Text(
              'Subscribe now to get access to all courses in your board and standard.',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C63FF)),
            onPressed: () {
              Navigator.pop(context);
              context.push('/subscription');
            },
            child: const Text('Subscribe', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ── build ──

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 700;
    return Scaffold(
      appBar: AppBar(
        title: Text(_course?['title'] ?? 'Course Detail'),
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        leading: BackButton(onPressed: () => context.pop()),
        actions: [
          if (_isEnrolled)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Chip(
                label: Text('Enrolled', style: TextStyle(color: Colors.white, fontSize: 12)),
                backgroundColor: Colors.green,
                padding: EdgeInsets.zero,
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildError()
              : _buildBody(isWide),
    );
  }

  Widget _buildError() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 60, color: Colors.red),
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _loadAll, child: const Text('Retry')),
          ],
        ),
      );

  Widget _buildBody(bool isWide) {
    final course = _course!;
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isWide ? 80 : 16, vertical: 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Thumbnail
              if (course['thumbnail'] != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    '${AppConfig.baseUrl}${course["thumbnail"]}',
                    height: 200, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 200,
                      decoration: BoxDecoration(
                        color: const Color(0xFF6C63FF).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.play_circle, size: 60, color: Color(0xFF6C63FF)),
                    ),
                  ),
                ),
              const SizedBox(height: 16),

              // Board/Standard badge
              if (course['board'] != null || course['standard_name'] != null)
                Wrap(spacing: 8, children: [
                  if (course['board'] != null)
                    _tag(course['board'], const Color(0xFF6C63FF)),
                  if (course['standard_name'] != null)
                    _tag(course['standard_name'], Colors.teal),
                ]),
              const SizedBox(height: 12),

              // Title & Description
              Text(course['title'] ?? '', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              if (course['description'] != null) ...[
                const SizedBox(height: 8),
                Text(course['description'], style: const TextStyle(color: Colors.grey, fontSize: 14)),
              ],
              const SizedBox(height: 20),

              // Subscription warning
              if (!_hasSubForCourse && !_isEnrolled)
                Container(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.amber.shade300),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: Colors.amber),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'You need a subscription for '
                          '${course['board'] ?? ''} ${course['standard_name'] ?? ''} '
                          'to enroll in this course.',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),

              // Enroll / Go to Course button
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  icon: _isEnrolled
                      ? const Icon(Icons.play_arrow)
                      : _hasSubForCourse
                          ? const Icon(Icons.school)
                          : const Icon(Icons.lock),
                  label: _enrolling
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(
                          _isEnrolled
                              ? 'Continue Learning'
                              : _hasSubForCourse
                                  ? 'Enroll Now — Free'
                                  : 'Subscribe to Enroll',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isEnrolled
                        ? Colors.green
                        : _hasSubForCourse
                            ? const Color(0xFF6C63FF)
                            : Colors.grey.shade700,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _enrolling ? null : _enroll,
                ),
              ),
              const SizedBox(height: 24),

              // Chapters
              const Text('Course Content', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              ...(course['chapters'] as List? ?? []).map((ch) => _buildChapterTile(ch)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tag(String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
        child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
      );

  Widget _buildChapterTile(Map<String, dynamic> ch) {
    final unlocked = ch['is_unlocked'] == true;
    final materials = ch['materials'] as List? ?? [];
    return ExpansionTile(
      leading: Icon(
        unlocked ? Icons.lock_open : Icons.lock_outline,
        color: unlocked ? const Color(0xFF6C63FF) : Colors.grey,
      ),
      title: Text(ch['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text('${materials.length} video${materials.length == 1 ? "" : "s"}'),
      children: materials.map<Widget>((m) => _buildMaterialTile(m, unlocked)).toList(),
    );
  }

  Widget _buildMaterialTile(Map<String, dynamic> m, bool chapterUnlocked) {
    final vidUnlocked = m['is_unlocked'] == true;
    final completed   = m['is_completed'] == true;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      leading: Icon(
        completed ? Icons.check_circle : vidUnlocked ? Icons.play_circle_outline : Icons.lock_outline,
        color: completed ? Colors.green : vidUnlocked ? const Color(0xFF6C63FF) : Colors.grey,
      ),
      title: Text(m['title'] ?? '', style: const TextStyle(fontSize: 14)),
      trailing: m['duration'] != null && m['duration'] > 0
          ? Text('${(m['duration'] as int) ~/ 60}m', style: const TextStyle(color: Colors.grey, fontSize: 12))
          : null,
    );
  }
}
