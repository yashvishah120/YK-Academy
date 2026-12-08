// lib/screens/auth/splash_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../config/app_config.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;
  late Animation<double> _slideAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
    _fadeAnim  = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _ctrl, curve: const Interval(0, 0.6, curve: Curves.easeOut)));
    _scaleAnim = Tween<double>(begin: 0.75, end: 1.0).animate(
        CurvedAnimation(parent: _ctrl, curve: const Interval(0, 0.7, curve: Curves.elasticOut)));
    _slideAnim = Tween<double>(begin: 30, end: 0).animate(
        CurvedAnimation(parent: _ctrl, curve: const Interval(0.3, 0.8, curve: Curves.easeOut)));
    _ctrl.forward();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    // Wait for animation
    await Future.delayed(const Duration(milliseconds: 2200));
    if (!mounted) return;

    final auth = context.read<AuthProvider>();

    // Wait for AuthProvider.init() to finish (max 3 seconds)
    int waited = 0;
    while ((auth.state == AuthState.initial || auth.state == AuthState.loading) && waited < 3000) {
      await Future.delayed(const Duration(milliseconds: 50));
      waited += 50;
      if (!mounted) return;
    }

    if (!mounted) return;

    if (auth.isAuthenticated) {
      switch (auth.user?.role) {
        case 'admin':   context.go('/admin');        break;
        case 'teacher': context.go('/teacher');      break;
        case 'parent':  context.go('/parent/home'); break;
        default:        context.go('/home');
      }
    } else {
      context.go('/auth/login');
    }
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(AppColors.primary), Color(AppColors.primaryLight), Color(0xFF0F172A)],
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 2),

              // FIX: Logo using Icon fallback (no Image.asset — assets may not exist)
              FadeTransition(
                opacity: _fadeAnim,
                child: ScaleTransition(
                  scale: _scaleAnim,
                  child: Container(
                    width: 160, height: 160,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(AppColors.accent), Color(0xFF2D3561)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(36),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(AppColors.accent).withOpacity(0.4),
                          blurRadius: 40, spreadRadius: 6, offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Text('YK',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 64,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Poppins',
                          letterSpacing: -2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 32),

              AnimatedBuilder(
                animation: _slideAnim,
                builder: (_, child) => Transform.translate(offset: Offset(0, _slideAnim.value), child: child),
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: Column(
                    children: [
                      const Text('YK Academy',
                        style: TextStyle(color: Colors.white, fontSize: 34,
                          fontWeight: FontWeight.w800, fontFamily: 'Poppins', letterSpacing: 0.5)),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(AppColors.accent).withOpacity(0.18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(AppColors.accent).withOpacity(0.3)),
                        ),
                        child: const Text('Learn  •  Grow  •  Excel',
                          style: TextStyle(color: Colors.white70, fontSize: 13,
                            fontFamily: 'Poppins', letterSpacing: 1.5)),
                      ),
                    ],
                  ),
                ),
              ),

              const Spacer(flex: 2),

              FadeTransition(
                opacity: _fadeAnim,
                child: Column(
                  children: [
                    const SizedBox(
                      width: 26, height: 26,
                      child: CircularProgressIndicator(
                        color: Color(AppColors.accent), strokeWidth: 2.5),
                    ),
                    const SizedBox(height: 12),
                    Text('v${AppConfig.appVersion}',
                      style: const TextStyle(color: Colors.white30, fontSize: 11, fontFamily: 'Poppins')),
                  ],
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
