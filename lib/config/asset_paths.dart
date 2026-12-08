// lib/config/asset_paths.dart
// YK Academy — Asset paths

class Assets {
  // ── App Logo (YK Academy logo) ────────────────────────────────────
  static const String appLogo       = 'assets/images/app_logo.png';
  static const String appIcon       = 'assets/images/app_icon.png';
  static const String splashLogo    = 'assets/images/splash_logo.png';
  static const String splashBg      = 'assets/images/splash_bg.png';
  static const String placeholder   = 'assets/images/placeholder.png';

  // Onboarding
  static const String onboard1      = 'assets/images/onboard_1.png';
  static const String onboard2      = 'assets/images/onboard_2.png';
  static const String onboard3      = 'assets/images/onboard_3.png';

  // Empty states
  static const String emptyCourses  = 'assets/images/empty_courses.png';
  static const String emptyQuiz     = 'assets/images/empty_quiz.png';
  static const String emptySearch   = 'assets/images/empty_search.png';
  static const String emptyEnrolled = 'assets/images/empty_enrolled.png';

  // Subscription backgrounds
  static const String subMonthly    = 'assets/images/sub_monthly.png';
  static const String subYearly     = 'assets/images/sub_yearly.png';

  // Course thumbnails (use as fallback when no URL is set)
  static const Map<String, String> thumbs = {
    'Mathematics':    'assets/images/thumb_mathematics.png',
    'Science':        'assets/images/thumb_science.png',
    'English':        'assets/images/thumb_english.png',
    'Physics':        'assets/images/thumb_physics.png',
    'Chemistry':      'assets/images/thumb_chemistry.png',
    'Biology':        'assets/images/thumb_biology.png',
    'History':        'assets/images/thumb_history.png',
    'Geography':      'assets/images/thumb_geography.png',
    'Computer Science': 'assets/images/thumb_computer.png',
  };

  // ── Icons ─────────────────────────────────────────────────────────
  static const String icPlay   = 'assets/icons/ic_play.png';
  static const String icLock   = 'assets/icons/ic_lock.png';
  static const String icCheck  = 'assets/icons/ic_check.png';
  static const String icQuiz   = 'assets/icons/ic_quiz.png';
  static const String icStar   = 'assets/icons/ic_star.png';
  static const String icCrown  = 'assets/icons/ic_crown.png';
  static const String icBook   = 'assets/icons/ic_book.png';
  static const String icVideo  = 'assets/icons/ic_video.png';

  // ── Animations (Lottie JSON) ──────────────────────────────────────
  static const String animSuccess = 'assets/animations/success.json';
  static const String animLoading = 'assets/animations/loading.json';
  static const String animQuiz    = 'assets/animations/quiz.json';

  // ── Helper: get thumbnail for subject ────────────────────────────
  static String thumbFor(String subject) =>
      thumbs[subject] ?? placeholder;
}
