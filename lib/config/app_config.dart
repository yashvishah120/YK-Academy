// lib/config/app_config.dart
import 'package:flutter/foundation.dart' show kIsWeb;

class AppConfig {
  // ─── Change this ONE value for real-device testing ───────────────────────
  // Emulator (Android): 10.0.2.2  |  Real device: your PC's LAN IP e.g. 192.168.1.5
  static const String _localIp = '172.20.10.3';

  // ─── Base API URL ─────────────────────────────────────────────────────────
  static String get baseUrl =>
      kIsWeb ? 'http://localhost:8000/api' : 'http://$_localIp:8000/api';

  // ─── Server root (no /api) — resolves uploaded file paths ────────────────
  static String get serverUrl =>
      kIsWeb ? 'http://localhost:8000' : 'http://$_localIp:8000';

  /// Converts any raw path/URL from backend into a full URL the app can load.
  /// • Already http/https  → unchanged
  /// • "uploads/videos/x.mp4" or "/uploads/…" → prepended with serverUrl
  static String resolveMediaUrl(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    final path = raw.startsWith('/') ? raw : '/$raw';
    return '$serverUrl$path';
  }

  // ─── App Info ─────────────────────────────────────────────────────────────
  static const String appName    = 'YK Academy';
  static const String appVersion = '1.0.0';

  // ─── Subscription prices ──────────────────────────────────────────────────
  static const int monthlyPrice = 299;
  static const int yearlyPrice  = 2499;

  // ─── Pagination ───────────────────────────────────────────────────────────
  static const int pageSize = 20;

  // ─── Token / storage keys ─────────────────────────────────────────────────
  static const String tokenKey = 'auth_token';
  static const String userKey  = 'user_data';
  static const String roleKey  = 'user_role';
}

// ─────────────────────────────────────────────────────────────────────────────
class AppColors {
  static const int primary      = 0xFF1A1F3C;
  static const int primaryLight = 0xFF2D3561;
  static const int accent       = 0xFFFF6B35;
  static const int accentLight  = 0xFFFF8C5A;
  static const int gold         = 0xFFFFB830;
  static const int success      = 0xFF22C55E;
  static const int warning      = 0xFFF59E0B;
  static const int error        = 0xFFEF4444;
  static const int info         = 0xFF3B82F6;
  static const int surface      = 0xFFF8F9FF;
  static const int card         = 0xFFFFFFFF;
  static const int border       = 0xFFE2E8F0;
  static const int textPrimary  = 0xFF1A1F3C;
  static const int textSecondary= 0xFF64748B;
  static const int textMuted    = 0xFF94A3B8;
}

// ─────────────────────────────────────────────────────────────────────────────
class AppTextStyles {
  static const String displayFont = 'Poppins';
  static const String bodyFont    = 'Poppins';
}
