// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'config/app_theme.dart';
import 'config/app_router.dart';
import 'providers/auth_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Allow google_fonts to fetch Poppins at runtime so every widget that uses
  // fontFamily: 'Poppins' resolves correctly and Flutter never falls back to Noto.
  GoogleFonts.config.allowRuntimeFetching = true;

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const YKAcademyApp());
}

class YKAcademyApp extends StatefulWidget {
  const YKAcademyApp({super.key});

  @override
  State<YKAcademyApp> createState() => _YKAcademyAppState();
}

class _YKAcademyAppState extends State<YKAcademyApp> {
  late final AuthProvider _authProvider;

  @override
  void initState() {
    super.initState();
    _authProvider = AuthProvider();
    _authProvider.init();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _authProvider,
      child: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          final router = createRouter(auth);
          return MaterialApp.router(
            title: 'YK Academy',

            debugShowCheckedModeBanner: false,
            // Apply GoogleFonts Poppins as the app-wide text theme so every
            // Text widget — including those with hardcoded fontFamily:'Poppins'
            // — resolves through google_fonts and never triggers the Noto warning.
            theme: AppTheme.lightTheme.copyWith(
              textTheme: GoogleFonts.poppinsTextTheme(
                AppTheme.lightTheme.textTheme,
              ),
            ),
            routerConfig: router,
          );
        },
      ),
    );
  }
}