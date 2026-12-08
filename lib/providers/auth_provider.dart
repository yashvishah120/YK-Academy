// lib/providers/auth_provider.dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../config/app_config.dart';

enum AuthState { initial, loading, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  AuthState _state = AuthState.initial;
  User? _user;
  String? _error;
  Subscription? _subscription;

  AuthState get state => _state;
  User? get user => _user;
  String? get error => _error;
  Subscription? get subscription => _subscription;
  bool get isAuthenticated => _state == AuthState.authenticated;
  bool get isAdmin => _user?.role == 'admin';
  bool get isTeacher => _user?.role == 'teacher';
  bool get isStudent => _user?.role == 'student';
  bool get isParent => _user?.role == 'parent';
  bool get hasActiveSubscription => _subscription?.isActive == true;

  Future<void> init() async {
    _state = AuthState.loading; notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(AppConfig.tokenKey);
      final userData = prefs.getString(AppConfig.userKey);
      if (token != null && userData != null) {
        ApiService.setToken(token);
        _user = User.fromJson(jsonDecode(userData));
        _state = AuthState.authenticated;
        await _loadSubscription();
      } else { _state = AuthState.unauthenticated; }
    } catch (_) { _state = AuthState.unauthenticated; }
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _state = AuthState.loading; _error = null; notifyListeners();
    try {
      final response = await ApiService.login(email, password);
      await _saveAuth(response); await _loadSubscription(); return true;
    } on ApiException catch (e) {
      _error = e.message; _state = AuthState.unauthenticated; notifyListeners(); return false;
    } catch (_) {
      _error = 'Connection failed. Check server URL.';
      _state = AuthState.unauthenticated; notifyListeners(); return false;
    }
  }

  Future<bool> register({
    required String firstname, required String lastname,
    required String email, required String password, required String role,
    String phone = '', int? standard, String? board, String language = 'English',
    int? parentId, double? salaryPerDay, String? subjectSpecialization,
  }) async {
    _state = AuthState.loading; _error = null; notifyListeners();
    try {
      final response = await ApiService.register(
        firstname: firstname, lastname: lastname, email: email,
        password: password, role: role, phone: phone,
        standard: standard, board: board, language: language,
        parentId: parentId, salaryPerDay: salaryPerDay,
        subjectSpecialization: subjectSpecialization,
      );
      await _saveAuth(response); return true;
    } on ApiException catch (e) {
      _error = e.message; _state = AuthState.unauthenticated; notifyListeners(); return false;
    } catch (_) {
      _error = 'Connection failed.'; _state = AuthState.unauthenticated; notifyListeners(); return false;
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConfig.tokenKey); await prefs.remove(AppConfig.userKey);
    ApiService.clearToken();
    _user = null; _subscription = null; _state = AuthState.unauthenticated;
    notifyListeners();
  }

  /// Call after profile update to refresh local user data
  Future<void> updateUser(User updated) async {
    _user = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConfig.userKey, jsonEncode(updated.toJson()));
    notifyListeners();
  }

  /// Refresh user from server
  Future<void> refreshUser() async {
    try {
      final fresh = await ApiService.getMyProfile();
      await updateUser(fresh);
    } catch (_) {}
  }

  Future<void> _saveAuth(AuthResponse response) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConfig.tokenKey, response.token);
    await prefs.setString(AppConfig.userKey, jsonEncode(response.user.toJson()));
    ApiService.setToken(response.token);
    _user = response.user; _state = AuthState.authenticated; notifyListeners();
  }

  Future<void> _loadSubscription() async {
    try { _subscription = await ApiService.getMySubscription(); notifyListeners(); } catch (_) {}
  }

  Future<void> refreshSubscription() => _loadSubscription();
  void clearError() { _error = null; notifyListeners(); }
}