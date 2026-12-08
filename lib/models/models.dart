// lib/models/models.dart
import '../config/app_config.dart';

class User {
  final int id;
  final String email;
  final String firstname;
  final String lastname;
  final String role;
  final String? phone;
  final String? avatar;
  final bool isActive;
  final String? createdAt;
  final int? standard;
  final String? board;
  final String? language;
  final int? parentId;
  final double? salary;
  final String? subjectSpecialization;

  User({
    required this.id, required this.email, required this.firstname,
    required this.lastname, required this.role, this.phone, this.avatar,
    this.isActive = true, this.createdAt, this.standard, this.board,
    this.language, this.parentId, this.salary, this.subjectSpecialization,
  });

  String get name => '$firstname $lastname';

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: (json['id'] as num?)?.toInt() ?? 0,
    email: json['email'] ?? '',
    firstname: json['firstname'] ?? '',
    lastname: json['lastname'] ?? '',
    role: json['role'] ?? '',
    phone: json['phone'],
    avatar: json['avatar'],
    isActive: json['is_active'] ?? true,
    createdAt: json['created_at'],
    standard: (json['standard'] as num?)?.toInt(),
    board: json['board'],
    language: json['language'],
    parentId: (json['parent_id'] as num?)?.toInt(),
    salary: json['salary'] != null ? (json['salary'] as num).toDouble() : null,
    subjectSpecialization: json['subject_specialization'],
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'email': email, 'firstname': firstname, 'lastname': lastname,
    'role': role, 'phone': phone, 'avatar': avatar, 'is_active': isActive,
    'created_at': createdAt, 'standard': standard, 'board': board,
    'language': language, 'parent_id': parentId, 'salary': salary,
    'subject_specialization': subjectSpecialization,
  };
}

class Standard {
  final int id;
  final String name;
  final int number;
  final String board;
  Standard({required this.id, required this.name, required this.number, required this.board});
  factory Standard.fromJson(Map<String, dynamic> json) => Standard(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] ?? '',
      number: (json['number'] as num?)?.toInt() ?? 0,
      board: json['board'] ?? '');
}

class Subject {
  final int id;
  final String name;
  final String? icon;
  final String? color;
  final int standardId;
  Subject({required this.id, required this.name, this.icon, this.color, required this.standardId});
  factory Subject.fromJson(Map<String, dynamic> json) => Subject(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] ?? '',
      icon: json['icon'],
      color: json['color'],
      standardId: (json['standard_id'] as num?)?.toInt() ?? 0);
}

class Course {
  final int id;
  final String title;
  final String? description;
  final String? thumbnail;
  final int? standardId;
  final int? subjectId;
  final int? teacherId;
  final bool isPublished;
  final int totalVideos;
  final double totalRating;
  final List<Chapter> chapters;

  Course({required this.id, required this.title, this.description, this.thumbnail,
    this.standardId, this.subjectId, this.teacherId, this.isPublished = false,
    this.totalVideos = 0, this.totalRating = 0.0, this.chapters = const []});

  factory Course.fromJson(Map<String, dynamic> json) => Course(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] ?? '',
      description: json['description'],
      thumbnail: json['thumbnail'],
      standardId: (json['standard_id'] as num?)?.toInt(),
      subjectId: (json['subject_id'] as num?)?.toInt(),
      teacherId: (json['teacher_id'] as num?)?.toInt(),
      isPublished: json['is_published'] ?? false,
      totalVideos: (json['total_videos'] as num?)?.toInt() ?? 0,
      totalRating: (json['total_rating'] as num?)?.toDouble() ?? 0.0,
      chapters: (json['chapters'] as List? ?? []).map((c) => Chapter.fromJson(c)).toList());
}

class Chapter {
  final int id;
  final String title;
  final int order;
  final int? quizId;
  final bool isUnlocked;
  final bool allVideosDone;
  final bool quizPassed;
  final List<CourseContent> materials;

  Chapter({required this.id, required this.title, required this.order, this.quizId,
    this.isUnlocked = true, this.allVideosDone = false, this.quizPassed = false,
    this.materials = const []});

  factory Chapter.fromJson(Map<String, dynamic> json) => Chapter(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] ?? '',
      order: (json['order'] as num?)?.toInt() ?? 0,
      quizId: (json['quiz_id'] as num?)?.toInt(),
      isUnlocked: json['is_unlocked'] ?? true,
      allVideosDone: json['all_videos_done'] ?? false,
      quizPassed: json['quiz_passed'] ?? false,
      materials: (json['materials'] as List? ?? []).map((m) => CourseContent.fromJson(m)).toList());
}

class CourseContent {
  final int id;
  final String title;
  final String materialType;
  final String? url;
  final int duration;
  final int order;
  final bool isFree;
  final int? chapterId;
  final bool isCompleted;
  final bool isUnlocked;
  final int watchedSecs;
  final String? teacherName;
  final int? teacherId;

  CourseContent({required this.id, required this.title, this.materialType = 'video',
    this.url, this.duration = 0, this.order = 0, this.isFree = false,
    this.chapterId, this.isCompleted = false, this.isUnlocked = true, this.watchedSecs = 0,
    this.teacherName, this.teacherId});

  String get durationFormatted {
    final m = duration ~/ 60; final s = duration % 60;
    return '${m}m ${s.toString().padLeft(2,'0')}s';
  }

  factory CourseContent.fromJson(Map<String, dynamic> json) => CourseContent(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] ?? '',
      materialType: json['material_type'] ?? 'video',
      url: AppConfig.resolveMediaUrl(json['url'] as String?),
      duration: (json['duration'] as num?)?.toInt() ?? 0,
      order: (json['order'] as num?)?.toInt() ?? 0,
      isFree: json['is_free'] ?? false,
      chapterId: (json['chapter_id'] as num?)?.toInt(),
      isCompleted: json['is_completed'] ?? false,
      isUnlocked: json['is_unlocked'] ?? true,
      watchedSecs: (json['watched_secs'] as num?)?.toInt() ?? 0,
      teacherName: json['teacher_name'],
      teacherId: (json['teacher_id'] as num?)?.toInt());
}

typedef Video = CourseContent;

class Quiz {
  final int id;
  final String title;
  final int passPercent;
  final List<Question> questions;
  Quiz({required this.id, required this.title, this.passPercent = 50, this.questions = const []});
  factory Quiz.fromJson(Map<String, dynamic> json) => Quiz(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] ?? '',
      passPercent: (json['pass_percent'] as num?)?.toInt() ?? 50,
      questions: (json['questions'] as List? ?? []).map((q) => Question.fromJson(q)).toList());
}

class Question {
  final int id;
  final String text;
  final String optionA;
  final String optionB;
  final String? optionC;
  final String? optionD;
  String? selectedAnswer;

  Question({required this.id, required this.text, required this.optionA,
    required this.optionB, this.optionC, this.optionD, this.selectedAnswer});

  factory Question.fromJson(Map<String, dynamic> json) => Question(
      id: (json['id'] as num?)?.toInt() ?? 0,
      text: json['text'] ?? '',
      optionA: json['option_a'] ?? '',
      optionB: json['option_b'] ?? '',
      optionC: json['option_c'],
      optionD: json['option_d']);
}

class QuizResult {
  final int score;
  final int total;
  final double percentage;
  final bool passed;
  final int passPercent;
  final List<Map<String, dynamic>> results;
  final bool certificateIssued;
  final int? courseId;
  QuizResult({required this.score, required this.total, required this.percentage,
    required this.passed, this.passPercent = 50, this.results = const [],
    this.certificateIssued = false, this.courseId});
  factory QuizResult.fromJson(Map<String, dynamic> json) => QuizResult(
      score: (json['score'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
      passed: json['passed'] ?? false,
      passPercent: (json['pass_percent'] as num?)?.toInt() ?? 50,
      results: List<Map<String, dynamic>>.from(json['results'] ?? []),
      certificateIssued: json['certificate_issued'] ?? false,
      courseId: (json['course_id'] as num?)?.toInt());
}

class Enrollment {
  final int id;
  final int courseId;
  final double progress;
  final double? rating;
  final String? review;
  final Map<String, dynamic>? course;

  Enrollment({required this.id, required this.courseId, this.progress = 0,
    this.rating, this.review, this.course});

  factory Enrollment.fromJson(Map<String, dynamic> json) => Enrollment(
      id: (json['id'] as num?)?.toInt() ?? 0,
      courseId: (json['course_id'] as num?)?.toInt() ?? 0,
      progress: (json['progress'] as num?)?.toDouble() ?? 0.0,
      rating: json['rating'] != null ? (json['rating'] as num).toDouble() : null,
      review: json['review'],
      course: json['course'] as Map<String, dynamic>?);
}

class Subscription {
  final int id;
  final String type;
  final String status;
  final double price;
  final String startDate;
  final String endDate;
  final int? standardId;
  final String? standardName;
  final String? board;

  const Subscription({
    required this.id, required this.type, required this.status,
    required this.price, required this.startDate, required this.endDate,
    this.standardId, this.standardName, this.board,
  });

  bool get isActive => status == 'active';
  int get daysRemaining {
    try { return DateTime.parse(endDate).difference(DateTime.now()).inDays; } catch (_) { return 0; }
  }
  String get label =>
      '${board ?? ''} ${standardName ?? ''} — ${type == "monthly" ? "Monthly" : "Yearly"}';

  factory Subscription.fromJson(Map<String, dynamic> json) => Subscription(
    id: (json['id'] as num?)?.toInt() ?? 0,
    type: json['type'] ?? 'monthly',
    status: json['status'] ?? 'expired',
    price: (json['price'] as num?)?.toDouble() ?? 0.0,
    startDate: json['start_date'] ?? '',
    endDate: json['end_date'] ?? '',
    standardId: (json['standard_id'] as num?)?.toInt(),
    standardName: json['standard_name'],
    board: json['board'],
  );
}

class SubscriptionStatus {
  final bool isActive;
  final int daysLeft;
  final String? plan;
  final String? endDate;
  final String? board;
  final int? standardId;
  final int count;
  final List<Subscription> subscriptions;

  const SubscriptionStatus({
    required this.isActive, required this.daysLeft,
    this.plan, this.endDate, this.board, this.standardId,
    this.count = 0, this.subscriptions = const [],
  });

  factory SubscriptionStatus.fromJson(Map<String, dynamic> j) => SubscriptionStatus(
    isActive: j['is_active'] ?? false,
    daysLeft: (j['days_left'] as num?)?.toInt() ?? 0,
    plan: j['plan'],
    endDate: j['end_date'],
    board: j['board'],
    standardId: (j['standard_id'] as num?)?.toInt(),
    count: (j['count'] as num?)?.toInt() ?? 0,
    subscriptions: (j['subscriptions'] as List<dynamic>? ?? [])
        .map((e) => Subscription.fromJson(e as Map<String, dynamic>)).toList(),
  );
}

class Faq {
  final int id; final String question; final String answer;
  Faq({required this.id, required this.question, required this.answer});
  factory Faq.fromJson(Map<String, dynamic> json) => Faq(
      id: (json['id'] as num?)?.toInt() ?? 0,
      question: json['question'] ?? '',
      answer: json['answer'] ?? '');
}

class DashboardStats {
  final int totalStudents, totalTeachers, totalParents, totalCourses,
      totalEnrollments, activeSubscriptions;
  final double totalSalaryExpense;
  DashboardStats({required this.totalStudents, required this.totalTeachers,
    required this.totalParents, required this.totalCourses,
    required this.totalEnrollments, required this.activeSubscriptions,
    this.totalSalaryExpense = 0.0});
  factory DashboardStats.fromJson(Map<String, dynamic> json) => DashboardStats(
      totalStudents: (json['total_students'] as num?)?.toInt() ?? 0,
      totalTeachers: (json['total_teachers'] as num?)?.toInt() ?? 0,
      totalParents: (json['total_parents'] as num?)?.toInt() ?? 0,
      totalCourses: (json['total_courses'] as num?)?.toInt() ?? 0,
      totalEnrollments: (json['total_enrollments'] as num?)?.toInt() ?? 0,
      activeSubscriptions: (json['active_subscriptions'] as num?)?.toInt() ?? 0,
      totalSalaryExpense: (json['total_salary_expense'] as num?)?.toDouble() ?? 0.0);
}

class AuthResponse {
  final String token; final User user;
  AuthResponse({required this.token, required this.user});
  factory AuthResponse.fromJson(Map<String, dynamic> json) =>
      AuthResponse(token: json['token'], user: User.fromJson(json['user']));
}

class CourseCertificate {
  final int id;
  final int courseId;
  final String? courseTitle;
  final int studentId;
  final String? studentName;
  final String issuedAt;
  final String? certificateUrl;

  CourseCertificate({
    required this.id,
    required this.courseId,
    this.courseTitle,
    required this.studentId,
    this.studentName,
    required this.issuedAt,
    this.certificateUrl,
  });

  factory CourseCertificate.fromJson(Map<String, dynamic> json) =>
      CourseCertificate(
        id: (json['id'] as num?)?.toInt() ?? 0,
        courseId: (json['course_id'] as num?)?.toInt() ?? 0,
        courseTitle: json['course_title'],
        studentId: (json['student_id'] as num?)?.toInt() ?? 0,
        studentName: json['student_name'],
        issuedAt: json['issued_at'] ?? '',
        certificateUrl: json['certificate_url'],
      );
}