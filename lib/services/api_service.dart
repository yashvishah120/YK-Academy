// lib/services/api_service.dart
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/models.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class ApiService {
  static String? _token;

  static String? get token => _token;

  static void setToken(String t) => _token = t;

  static void clearToken() => _token = null;

  static Map<String, String> get _headers =>
      {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  // ================= COMMON =================

  static Future<dynamic> _handle(http.Response res) async {
    if (res.statusCode == 204) return null; // No Content
    final bodyStr = res.body.trim();
    if (bodyStr.isEmpty) {
      if (res.statusCode >= 200 && res.statusCode < 300) return null;
      throw ApiException('Empty response from server', res.statusCode);
    }
    final body = jsonDecode(bodyStr);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return body;
    }

    throw ApiException(
      (body['detail'] ?? 'Request failed').toString(),
      res.statusCode,
    );
  }

  static Future<dynamic> get(String path) async =>
      _handle(await http.get(
          Uri.parse('${AppConfig.baseUrl}$path'), headers: _headers));

  static Future<dynamic> post(String path, Map<String, dynamic> data) async =>
      _handle(await http.post(Uri.parse('${AppConfig.baseUrl}$path'),
          headers: _headers, body: jsonEncode(data)));

  static Future<dynamic> put(String path, Map<String, dynamic> data) async =>
      _handle(await http.put(Uri.parse('${AppConfig.baseUrl}$path'),
          headers: _headers, body: jsonEncode(data)));

  static Future<dynamic> delete(String path) async =>
      _handle(await http.delete(
          Uri.parse('${AppConfig.baseUrl}$path'), headers: _headers));

  // ================= AUTH =================

  static Future<AuthResponse> login(String email, String password) async =>
      AuthResponse.fromJson(
        await post('/auth/login', {'email': email, 'password': password}),
      );

  static Future<AuthResponse> register({
    required String firstname,
    required String lastname,
    required String email,
    required String password,
    required String role,
    String phone = '',
    int? standard,
    String? board,
    String language = 'English',
    int? parentId,
    double? salaryPerDay,
    String? subjectSpecialization,
  }) async =>
      AuthResponse.fromJson(await post('/auth/register', {
        'firstname': firstname,
        'lastname': lastname,
        'email': email,
        'password': password,
        'role': role,
        'phone': phone,
        'language': language,
        if (standard != null) 'standard': standard,
        if (board != null) 'board': board,
        if (parentId != null) 'parent_id': parentId,
        if (salaryPerDay != null) 'salary': salaryPerDay,
        if (subjectSpecialization != null)
          'subject_specialization': subjectSpecialization,
      }));

  static Future<void> changePassword(String current, String newPass) async =>
      await put('/auth/change-password', {
        'current_password': current,
        'new_password': newPass
      });

  static Future<void> forgotPassword({
    required String email,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (newPassword != confirmPassword) {
      throw ApiException("Passwords do not match");
    }

    await post('/auth/forgot-password', {
      'email': email,
      'new_password': newPassword,
      'confirm_password': confirmPassword,
    });
  }

  // ================= USERS =================

  static Future<User> getMyProfile() async =>
      User.fromJson(await get('/users/me'));

  static Future<User> updateMyProfile(Map<String, dynamic> data) async =>
      User.fromJson(await put('/users/me', data));

  static Future<List<User>> getMyChildren() async {
    final data = await get('/users/me/children');
    return (data as List).map((u) => User.fromJson(u)).toList();
  }

  static Future<List<User>> getUserChildren(int userId) async {
    final data = await get('/users/$userId/children');
    return (data as List).map((u) => User.fromJson(u)).toList();
  }

  // ================= COURSES =================

  static Future<List<String>> getBoards() async {
    // Backend: GET /api/courses/boards
    final data = await get('/courses/boards');
    return (data as List).map((b) => b.toString()).toList();
  }

  static Future<List<Standard>> getStandards() async {
    // Admin standards list
    final data = await get('/admin/standards');
    return (data as List).map((s) => Standard.fromJson(s)).toList();
  }

  static Future<List<Standard>> getStandardsByBoard(String board) async {
    final encoded = Uri.encodeComponent(board);
    final data = await get('/courses/browse/standards?board=$encoded');
    return (data as List).map((s) => Standard.fromJson(s)).toList();
  }

  static Future<List<Subject>> getSubjectsByStandard(int standardId) async {
    final data = await get('/courses/browse/subjects?standard_id=$standardId');
    return (data as List).map((s) => Subject.fromJson(s)).toList();
  }

  static Future<List<Course>> getCourses({
    int? standardId,
    int? subjectId,
    String? search,
  }) async {
    final params = <String, String>{};

    if (standardId != null) params['standard_id'] = standardId.toString();
    if (subjectId != null) params['subject_id'] = subjectId.toString();
    if (search != null) params['search'] = search;

    final query = params.isNotEmpty
        ? '?${params.entries.map((e) => '${e.key}=${Uri.encodeComponent(
        e.value)}').join('&')}'
        : '';

    final data = await get('/courses$query');
    return (data as List).map((c) => Course.fromJson(c)).toList();
  }

  static Future<Course> getCourse(int id) async =>
      Course.fromJson(await get('/courses/$id'));

  static Future<Course> createCourse(Map<String, dynamic> d) async =>
      Course.fromJson(await post('/courses/', d));

  static Future<void> publishCourse(int id) async =>
      await put('/courses/$id/publish', {});

  static Future<void> unpublishCourse(int id) async =>
      await put('/courses/$id/unpublish', {});

  static Future<void> updateCourse(int id, Map<String, dynamic> data) async {
    await put('/courses/$id', data);
  }

  static Future<void> deleteCourse(int id) async {
    await delete('/courses/$id');
  }

  // ================= TEACHER =================

  static Future<List<Course>> getTeacherCourses() async {
    final data = await get('/courses/teacher/my');
    return (data as List).map((c) => Course.fromJson(c)).toList();
  }

  static Future<List<Map<String, dynamic>>> getCourseStudentsWithProgress(
      int courseId) async {
    final data = await get('/teacher/courses/$courseId/students');
    return (data as List).map((s) => s as Map<String, dynamic>).toList();
  }

  // ================= ADMIN =================

  static Future<DashboardStats> getAdminStats() async =>
      DashboardStats.fromJson(await get('/admin/dashboard'));

  static Future<List<Course>> getAllCoursesAdmin() async {
    final data = await get('/admin/courses');
    return (data as List).map((c) => Course.fromJson(c)).toList();
  }

  static Future<List<User>> getAllUsers({String? role}) async {
    final query = role != null ? '?role=$role' : '';
    final data = await get('/admin/users$query');
    return (data as List).map((u) => User.fromJson(u)).toList();
  }

  static Future<User> createUser(Map<String, dynamic> data) async =>
      User.fromJson(await post('/admin/create-user', data));

  static Future<User> updateUser(int id, Map<String, dynamic> data) async =>
      User.fromJson(await put('/admin/users/$id', data));

  static Future<void> deleteUser(int id) async =>
      await delete('/admin/users/$id');

  static Future<void> toggleUserActive(int id) async =>
      await put('/admin/users/$id/toggle-active', {});

  static Future<void> updateTeacherSalary(int id, double salary) async =>
      await put('/admin/users/$id/salary', {'salary': salary});

  static Future<List<Subscription>> getAllSubscriptions() async {
    final data = await get('/admin/subscriptions');
    return (data as List).map((s) =>
        Subscription.fromJson(s as Map<String, dynamic>)).toList();
  }

  static Future<List<Map<String, dynamic>>> getTeacherReport() async {
    final data = await get('/admin/reports/teachers');
    return (data as List).map((e) => e as Map<String, dynamic>).toList();
  }

  static Future<Map<String, dynamic>> getSalaryReport() async {
    final data = await get('/admin/reports/salary');
    return data as Map<String, dynamic>;
  }

  static Future<List<Map<String, dynamic>>> getStudentReport() async {
    final data = await get('/admin/reports/students');
    return (data as List).map((e) => e as Map<String, dynamic>).toList();
  }

  /// Synchronous subject → salary range map used by register & teacher screens.
  static const Map<String, Map<String, double>> subjectSalaryRanges = {
    'Mathematics': {'min': 300, 'max': 700},
    'Science': {'min': 300, 'max': 650},
    'English': {'min': 250, 'max': 600},
    'Social Science': {'min': 250, 'max': 550},
    'Hindi': {'min': 200, 'max': 500},
    'Gujarati': {'min': 200, 'max': 500},
    'Computer': {'min': 350, 'max': 750},
    'Physics': {'min': 350, 'max': 750},
    'Chemistry': {'min': 350, 'max': 700},
    'Biology': {'min': 300, 'max': 650},
    'Accounts': {'min': 300, 'max': 650},
    'Economics': {'min': 250, 'max': 600},
    'History': {'min': 200, 'max': 500},
    'Geography': {'min': 200, 'max': 500},
  };

  // ================= CHAPTERS =================

  static Future<List<Chapter>> getChapters(int courseId) async {
    final data = await get('/chapters/?course_id=$courseId');
    return (data as List).map((c) =>
        Chapter.fromJson(c as Map<String, dynamic>)).toList();
  }

  static Future<Chapter> createChapter(Map<String, dynamic> data) async =>
      Chapter.fromJson(await post('/chapters/', data) as Map<String, dynamic>);

  static Future<void> assignQuiz(int chapterId, int quizId) async =>
      await put('/chapters/$chapterId/assign-quiz', {'quiz_id': quizId});

  // ================= VIDEOS =================

  static Future<Map<String, dynamic>> createVideo(
      Map<String, dynamic> data) async =>
      await post('/videos/', data) as Map<String, dynamic>;

  static Future<void> updateVideoProgress(int materialId, {
    required int watchedSecs,
    bool isCompleted = false,
  }) async {
    final uri = Uri.parse(
      '${AppConfig.baseUrl}/videos/$materialId/progress'
          '?watched_secs=$watchedSecs&is_completed=$isCompleted',
    );
    await _handle(await http.post(uri, headers: _headers));
  }

  // ================= VIDEO UPLOAD =================

  static Future<Map<String, dynamic>> uploadVideoUnified({
    required Uint8List bytes,
    required String filename,
  }) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/videos/upload/');
    final request = http.MultipartRequest('POST', uri);

    if (_token != null) {
      request.headers['Authorization'] = 'Bearer $_token';
    }

    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: filename),
    );

    final streamed = await request.send();
    final body = await streamed.stream.bytesToString();

    if (streamed.statusCode != 200) {
      throw ApiException(body, streamed.statusCode);
    }

    return jsonDecode(body);
  }

  // ================= QUIZ =================

  static Future<Quiz> getQuiz(int quizId) async =>
      Quiz.fromJson(await get('/quiz/$quizId'));

  static Future<QuizResult> submitQuiz(int quizId,
      Map<String, String> answers, {
        int? chapterId,
      }) async {
    final body = <String, dynamic>{'answers': answers};
    if (chapterId != null) body['chapter_id'] = chapterId;
    return QuizResult.fromJson(await post('/quiz/$quizId/submit', body));
  }

  static Future<Quiz> createQuiz(Map<String, dynamic> data) async =>
      Quiz.fromJson(await post('/quiz/', data) as Map<String, dynamic>);

  static Future<List<Map<String, dynamic>>> getMyQuizResults() async {
    final data = await get('/quiz/my-results');
    return (data as List).map((q) => q as Map<String, dynamic>).toList();
  }

  static Future<List<Map<String, dynamic>>> getChildQuizResults(
      int studentId) async {
    final data = await get('/quiz/student/$studentId/results');
    return (data as List).map((q) => q as Map<String, dynamic>).toList();
  }

  // ================= ENROLLMENT =================

  static Future<void> enrollCourse(int courseId) async =>
      await post('/enrollment/', {'course_id': courseId});

  static Future<List<Enrollment>> getMyEnrollments() async {
    final data = await get('/enrollment/my');
    return (data as List).map((e) => Enrollment.fromJson(e)).toList();
  }

  static Future<List<Enrollment>> getStudentEnrollments(int studentId) async {
    final data = await get('/enrollment/student/$studentId');
    return (data as List).map((e) => Enrollment.fromJson(e)).toList();
  }

  // ================= SUBSCRIPTION =================

  static Future<Subscription?> getMySubscription() async {
    try {
      final data = await get('/subscription/active');
      if (data == null) return null;
      // Backend returns: {"is_active": bool, "subscriptions": [...]}
      if (data is Map<String, dynamic>) {
        final subs = data['subscriptions'] as List?;
        if (subs != null && subs.isNotEmpty) {
          return Subscription.fromJson(subs.first as Map<String, dynamic>);
        }
        return null;
      }
      // Fallback: legacy list format
      if (data is List && data.isNotEmpty) {
        return Subscription.fromJson(data.first as Map<String, dynamic>);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<SubscriptionStatus> getSubscriptionStatus() async {
    final data = await get('/subscription/status');
    return SubscriptionStatus.fromJson(data as Map<String, dynamic>);
  }

  static Future<void> subscribe(String type, {
    required String board,
    required int standardId,
  }) async {
    await post('/subscription/subscribe', {
      'type': type,
      'board': board,
      'standard_id': standardId,
    });
  }

  // ================= FAQ =================

  static Future<List<Faq>> getFaqs() async {
    final data = await get('/faq');
    return (data as List).map((f) => Faq.fromJson(f)).toList();
  }

  static Future<Faq> createFaq(Map<String, dynamic> data) async =>
      Faq.fromJson(await post('/faq/', data));

  static Future<Faq> updateFaq(int id, Map<String, dynamic> data) async =>
      Faq.fromJson(await put('/faq/$id', data));

  static Future<void> deleteFaq(int id) async => await delete('/faq/$id');

  static Future<void> deleteChapter(int id) async =>
      await delete('/chapters/$id');

  static Future<void> deleteVideo(int id) async => await delete('/videos/$id');

  // ================= CERTIFICATES =================

  // ================= CERTIFICATES =================

  static Future<CourseCertificate> issueCertificate(int courseId) async =>
      CourseCertificate.fromJson(
        await post('/certificates/issue/$courseId', {})
        as Map<String, dynamic>,
      );

  static Future<List<CourseCertificate>> getMyCertificates() async {
    final data = await get('/certificates/my');
    return (data as List)
        .map((c) => CourseCertificate.fromJson(c as Map<String, dynamic>))
        .toList();
  }

  static Future<Map<String, dynamic>> checkCertificate(int courseId) async =>
      await get('/certificates/check/$courseId')
      as Map<String, dynamic>;
}