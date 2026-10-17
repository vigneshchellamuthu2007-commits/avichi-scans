import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_scan_app/features/auth/auth_service.dart';
import 'package:smart_scan_app/features/auth/local_user_store.dart';
import 'package:smart_scan_app/presentation/home_screen.dart';
import 'package:smart_scan_app/presentation/register_screen.dart';

/// Staff Portal Login Screen.
/// • Authenticates against locally registered accounts (via LocalUserStore).
/// • Falls back to hardcoded staff credentials (FirebaseAuthService local list).
/// • ONE-TIME login — session persists via SharedPreferences.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>(); 

  final _usernameCtrl = TextEditingController();
  final _pwdCtrl = TextEditingController();

  bool _isLoading = false;
  bool _obscurePwd = true;
  String? _errorMsg;

  late final AnimationController _animCtrl;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _usernameCtrl.dispose();
    _pwdCtrl.dispose();
    super.dispose();
  }

  // ── Login ─────────────────────────────────────────────────────────────────
  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });
    HapticFeedback.lightImpact();

    try {
      final username = _usernameCtrl.text.trim();
      final password = _pwdCtrl.text.trim();

      // ── 1. Check locally registered accounts (created via Register screen) ─
      final localUsername = await LocalUserStore.authenticate(
        username: username,
        password: password,
      );

      if (localUsername != null) {
        // Persist local session
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('local_session_active', true);
        await prefs.setString('local_session_email', localUsername);
        await prefs.setString('local_session_name', localUsername);

        HapticFeedback.heavyImpact();
        if (!mounted) return;

        _navigateHome(StaffUser(
          staffId: localUsername,
          name: localUsername,
          department: 'Staff Portal',
        ));
        return;
      }

      // ── 2. Fallback: hardcoded staff list / Firebase ───────────────────────
      final firebaseUser =
          await FirebaseAuthService.signIn(username, password);
      if (!mounted) return;
      final localSession = await FirebaseAuthService.getLocalSession();

      if (firebaseUser != null || localSession != null) {
        HapticFeedback.heavyImpact();
        final staff = firebaseUser != null
            ? StaffUser(
                staffId: firebaseUser.email ?? '',
                name: (firebaseUser.email ?? '').split('@').first,
                department: 'Staff Portal',
              )
            : localSession!;
        _navigateHome(staff);
      } else {
        HapticFeedback.vibrate();
        setState(() =>
            _errorMsg = 'Incorrect username or password. Please try again.');
      }
    } catch (e) {
      if (!mounted) return;
      HapticFeedback.vibrate();
      setState(() =>
          _errorMsg = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _navigateHome(StaffUser staff) {
    Navigator.pushAndRemoveUntil(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => HomeScreen(staff: staff),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ),
      (_) => false,
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1a1870), Color(0xFF2C2B81), Color(0xFF3D3CC0)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: FadeTransition(
                opacity: _fadeAnim,
                child: SlideTransition(
                  position: _slideAnim,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // ── Logo ───────────────────────────────────────────
                      Container(
                        width: 110,
                        height: 110,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withAlpha(60),
                                blurRadius: 24,
                                offset: const Offset(0, 10))
                          ],
                        ),
                        padding: const EdgeInsets.all(12),
                        child: Image.asset(
                          'assets/images/logo.png',
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                              Icons.document_scanner,
                              size: 64,
                              color: Color(0xFF2C2B81)),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ── App name ───────────────────────────────────────
                      const Text(
                        'Avichi Scans',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 5),
                        decoration: BoxDecoration(
                            color: Colors.white.withAlpha(40),
                            borderRadius: BorderRadius.circular(20)),
                        child: const Text(
                          'Login',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5),
                        ),
                      ),
                      const SizedBox(height: 40),

                      // ── Login Card ─────────────────────────────────────
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withAlpha(40),
                                blurRadius: 28,
                                offset: const Offset(0, 12))
                          ],
                        ),
                        padding: const EdgeInsets.all(28),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Card heading
                              const Center(
                                child: Text(
                                  'Welcome Back',
                                  style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF2C2B81)),
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Center(
                                child: Text(
                                  'Login with your Username & Password',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: Colors.grey, fontSize: 13),
                                ),
                              ),
                              const SizedBox(height: 24),

                              // ── Error banner ────────────────────────────
                              if (_errorMsg != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                      color: Colors.red.shade50,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                          color: Colors.red.shade200)),
                                  child: Row(children: [
                                    Icon(Icons.error_outline,
                                        color: Colors.red.shade600, size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                        child: Text(_errorMsg!,
                                            style: TextStyle(
                                                color: Colors.red.shade700,
                                                fontSize: 12))),
                                  ]),
                                ),
                                const SizedBox(height: 20),
                              ],

                              // ── Username ────────────────────────────────
                              _label('Username'),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _usernameCtrl,
                                keyboardType: TextInputType.text,
                                textInputAction: TextInputAction.next,
                                autocorrect: false,
                                decoration: _inputDeco(
                                  hint: 'Enter your username',
                                  icon: Icons.person_outline,
                                ),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Please enter your username';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 18),

                              // ── Password ────────────────────────────────
                              _label('Password'),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _pwdCtrl,
                                obscureText: _obscurePwd,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _login(),
                                decoration: _inputDeco(
                                  hint: 'Enter your password',
                                  icon: Icons.lock_outline,
                                  suffix: IconButton(
                                    icon: Icon(
                                        _obscurePwd
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        size: 20,
                                        color: Colors.grey),
                                    onPressed: () => setState(
                                        () => _obscurePwd = !_obscurePwd),
                                  ),
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? 'Please enter your password'
                                        : null,
                              ),
                              const SizedBox(height: 28),

                              // ── Login button ────────────────────────────
                              SizedBox(
                                width: double.infinity,
                                height: 54,
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _login,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF2C2B81),
                                    foregroundColor: Colors.white,
                                    disabledBackgroundColor:
                                        Colors.grey.shade300,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(14)),
                                    elevation: 2,
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2.5))
                                      : const Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.login, size: 20),
                                            SizedBox(width: 10),
                                            Text('Login',
                                                style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight:
                                                        FontWeight.bold,
                                                    letterSpacing: 0.5)),
                                          ],
                                        ),
                                ),
                              ),

                              // ── Session note ────────────────────────────
                              const SizedBox(height: 18),
                              Center(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.check_circle_outline,
                                        size: 14,
                                        color: Colors.green.shade600),
                                    const SizedBox(width: 6),
                                    Text(
                                      'One-time login — session stays active',
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.green.shade700),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 16),

                              // ── Create Account link ─────────────────────
                              Center(
                                child: TextButton(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const RegisterScreen()),
                                  ),
                                  child: RichText(
                                    text: const TextSpan(
                                      text: "Don't have an account? ",
                                      style: TextStyle(
                                          color: Colors.grey, fontSize: 13),
                                      children: [
                                        TextSpan(
                                          text: 'Create Account',
                                          style: TextStyle(
                                              color: Color(0xFF2C2B81),
                                              fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),
                      Text(
                        '© Avichi College of Arts & Science',
                        style: TextStyle(
                            color: Colors.white.withAlpha(140), fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Text(
        text,
        style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF2C2B81)),
      );

  InputDecoration _inputDeco({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) =>
      InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
        prefixIcon: Icon(icon, size: 20, color: const Color(0xFF2C2B81)),
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
                const BorderSide(color: Color(0xFF2C2B81), width: 2)),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      );
}
