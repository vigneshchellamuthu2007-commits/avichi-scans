import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_scan_app/core/theme/app_theme.dart';
import 'package:smart_scan_app/features/auth/auth_service.dart';
import 'package:smart_scan_app/presentation/home_screen.dart';
import 'package:smart_scan_app/presentation/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Firebase unavailable — local auth will handle login
  }
  runApp(const AvichiScansApp());
}

class AvichiScansApp extends StatelessWidget {
  const AvichiScansApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Avichi Scans',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme.copyWith(
        textTheme: GoogleFonts.interTextTheme(AppTheme.lightTheme.textTheme),
      ),
      home: const _Splash(),
    );
  }
}

// ── Splash screen ──────────────────────────────────────────────────────────
class _Splash extends StatefulWidget {
  const _Splash();
  @override
  State<_Splash> createState() => _SplashState();
}

class _SplashState extends State<_Splash> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1400), _route);
  }

  Future<void> _route() async {
    if (!mounted) return;

    // ── Check for Firebase session ────────────────────────────────────────
    final firebaseUser = FirebaseAuthService.currentUser;

    // ── Check for local session (fallback when Firebase not configured) ───
    final localSession = await FirebaseAuthService.getLocalSession();

    if (firebaseUser != null || localSession != null) {
      // Build staff object from Firebase user or local session
      StaffUser staff;
      if (firebaseUser != null) {
        final email = firebaseUser.email ?? '';
        staff = StaffUser(
          staffId:    email,
          name:       email.split('@').first,
          department: 'Staff Portal',
        );
      } else {
        // local session
        staff = localSession!;
      }

      // Try silent Google Drive sign-in
      try { await GoogleAuthService.signInSilently(); } catch (_) {}

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => HomeScreen(staff: staff)),
      );
    } else {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1a1870), Color(0xFF2C2B81)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 110, height: 110,
                decoration: const BoxDecoration(
                    color: Colors.white, shape: BoxShape.circle),
                padding: const EdgeInsets.all(14),
                child: Image.asset(
                  'assets/images/logo.png',
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                      Icons.document_scanner,
                      size: 64,
                      color: Color(0xFF2C2B81)),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Avichi Scans',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1),
              ),
              const SizedBox(height: 8),
              Text(
                'Avichi College of Arts & Science',
                style: TextStyle(
                    color: Colors.white.withAlpha(180), fontSize: 13),
              ),
              const SizedBox(height: 48),
              const CircularProgressIndicator(color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
