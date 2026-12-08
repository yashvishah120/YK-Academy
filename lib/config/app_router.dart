// lib/config/app_router.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../models/models.dart';
import '../screens/auth/splash_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/student/student_shell.dart';
import '../screens/student/home_screen.dart';
import '../screens/student/browse_screen.dart';
import '../screens/student/course_detail_screen.dart';
import '../screens/student/video_player_screen.dart';
import '../screens/student/quiz_screen.dart';
import '../screens/student/quiz_result_screen.dart';
import '../screens/student/certificate_screen.dart';
import '../screens/student/profile_screen.dart';
import '../screens/student/my_courses_screen.dart';
import '../screens/student/subscription_screen.dart';
import '../screens/teacher/teacher_shell.dart';
import '../screens/teacher/teacher_home_screen.dart';
import '../screens/teacher/teacher_courses_screen.dart';
import '../screens/teacher/create_course_screen.dart';
import '../screens/teacher/manage_content_screen.dart';
import '../screens/admin/admin_shell.dart';
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/admin/manage_users_screen.dart';
import '../screens/admin/manage_courses_screen.dart';
import '../screens/admin/manage_faq_screen.dart';
import '../screens/admin/admin_subscriptions_screen.dart';
import '../screens/admin/admin_reports_screen.dart';
import '../screens/parent/parent_shell.dart';
import '../screens/parent/parent_screen.dart';
import '../screens/parent/profile_screen.dart';
import '../screens/auth/forgot_password_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _studentShellKey  = GlobalKey<NavigatorState>();

GoRouter createRouter(AuthProvider auth) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: auth,
    redirect: (context, state) {
      final authState = auth.state;
      final isAuthRoute = state.matchedLocation.startsWith('/auth');
      final isSplash = state.matchedLocation == '/splash';

      // During initial load only — stay on splash
      if (isSplash && (authState == AuthState.initial || authState == AuthState.loading)) {
        return null;
      }

      // Once auth is resolved
      final isAuth = auth.isAuthenticated;
      if (isSplash && authState != AuthState.initial && authState != AuthState.loading) {
        // Splash will handle its own navigation via _checkAuth
        return null;
      }
      if (!isAuth && !isAuthRoute && !isSplash) return '/auth/login';
      if (isAuth && isAuthRoute) return _homeForRole(auth.user?.role);
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (c, s) => const SplashScreen()),
      GoRoute(path: '/auth/login', builder: (c, s) => const LoginScreen()),
      GoRoute(path: '/auth/register', builder: (c, s) => const RegisterScreen()),
      GoRoute(path: '/auth/forgot-password', builder: (c, s) => const ForgotPasswordScreen()),

      // ── Student Shell ────────────────────────────────────────────────
      ShellRoute(
        navigatorKey: _studentShellKey,
        builder: (c, s, child) => StudentShell(child: child),
        routes: [
          GoRoute(path: '/home', builder: (c, s) => const StudentHomeScreen()),
          GoRoute(path: '/browse', builder: (c, s) => const BrowseScreen()),
          GoRoute(path: '/courses/:id', builder: (c, s) => CourseDetailScreen(
              courseId: int.parse(s.pathParameters['id']!))),
          GoRoute(
            path: '/video',
            builder: (context, state) {
              final video = state.extra as CourseContent;
              return VideoPlayerScreen(video: video);
            },
          ),
          GoRoute(path: '/quiz/:id', builder: (c, s) {
            final chapterIdStr = s.uri.queryParameters['chapter_id'];
            final chapterId = chapterIdStr != null && chapterIdStr.isNotEmpty
                ? int.tryParse(chapterIdStr) : null;
            return QuizScreen(
                quizId: int.parse(s.pathParameters['id']!),
                chapterId: chapterId);
          }),
          GoRoute(path: '/quiz/:id/result', builder: (c, s) {
            final courseIdStr = s.uri.queryParameters['course_id'];
            return QuizResultScreen(
                result: s.extra as QuizResult,
                courseId: courseIdStr != null ? int.tryParse(courseIdStr) : null);
          }),
          GoRoute(path: '/my-courses', builder: (c, s) => const MyCoursesScreen()),
          GoRoute(path: '/subscription', builder: (c, s) => const SubscriptionScreen()),
          GoRoute(path: '/profile', builder: (c, s) => const ProfileScreen()),
          GoRoute(
            path: '/certificate',
            builder: (c, s) => CertificateScreen(
              certificate: s.extra as CourseCertificate,
            ),
          ),
        ],
      ),

      // ── Teacher Shell ────────────────────────────────────────────────
      ShellRoute(
        builder: (c, s, child) => TeacherShell(child: child),
        routes: [
          GoRoute(path: '/teacher', builder: (c, s) => const TeacherHomeScreen()),
          GoRoute(path: '/teacher/courses', builder: (c, s) => const TeacherCoursesScreen()),
          GoRoute(path: '/teacher/courses/create', builder: (c, s) => const CreateCourseScreen()),
          GoRoute(
            path: '/teacher/courses/:id/content',
            builder: (c, s) => ManageContentScreen(
                courseId: int.parse(s.pathParameters['id']!)),
          ),
          GoRoute(path: '/teacher/profile', builder: (c, s) => const ProfileScreen()),
        ],
      ),

      // ── Admin Shell ──────────────────────────────────────────────────
      ShellRoute(
        builder: (c, s, child) => AdminShell(child: child),
        routes: [
          GoRoute(path: '/admin', builder: (c, s) => const AdminDashboardScreen()),
          GoRoute(path: '/admin/users', builder: (c, s) => const ManageUsersScreen()),
          GoRoute(path: '/admin/courses', builder: (c, s) => const ManageCoursesScreen()),
          GoRoute(path: '/admin/subscriptions', builder: (c, s) => const AdminSubscriptionsScreen()),
          GoRoute(path: '/admin/faq', builder: (c, s) => const ManageFaqScreen()),
          GoRoute(path: '/admin/profile', builder: (c, s) => const ProfileScreen()),
          GoRoute(path: '/admin/reports', builder: (c, s) => const AdminReportsScreen()),
          GoRoute(path: '/admin/standards', builder: (c, s) => const ManageUsersScreen()),
        ],
      ),

      // ── Parent Shell ─────────────────────────────────────────────────
      ShellRoute(
        builder: (c, s, child) => ParentShell(child: child),
        routes: [
          GoRoute(path: '/parent/home', builder: (c, s) => const ParentScreen()),
          GoRoute(path: '/parent/profile', builder: (c, s) => const ParentProfileScreen()),
        ],
      ),

      // legacy redirect
      GoRoute(path: '/parent', redirect: (_, __) => '/parent/home'),
    ],
  );
}

String _homeForRole(String? role) {
  switch (role) {
    case 'admin':   return '/admin';
    case 'teacher': return '/teacher';
    case 'parent':  return '/parent/home';
    default:        return '/home';
  }
}
