import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smart_scan_app/features/auth/local_user_store.dart';
import 'package:smart_scan_app/presentation/login_screen.dart';

/// Account creation screen — stores username + hashed password locally.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _pwdCtrl = TextEditingController();
  final _confirmPwdCtrl = TextEditingController();

  bool _obscurePwd = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  String? _errorMsg;
  String? _successMsg;

  late final AnimationController _animCtrl;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _fadeAnim =
        CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim =
        Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero)
            .animate(
                CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _usernameCtrl.dispose();
    _pwdCtrl.dispose();
    _confirmPwdCtrl.dispose();
    super.dispose();
  }

  // ── Password strength ─────────────────────────────────────────────────────
  int _strengthLevel(String pwd) {
    if (pwd.isEmpty) return 0;
    int score = 0;
    if (pwd.length >= 6) score++;
    if (pwd.length >= 10) score++;
    if (RegExp(r'[A-Z]').hasMatch(pwd)) score++;
    if (RegExp(r'[0-9]').hasMatch(pwd)) score++;
    if (RegExp(r'[!@#\$&*~]').hasMatch(pwd)) score++;
    return score;
  }

  Color _strengthColor(int level) {
    if (level <= 1) return Colors.red.shade400;
    if (level == 2) return Colors.orange.shade400;
    if (level == 3) return Colors.yellow.shade700;
    return Colors.green.shade500;
  }

  String _strengthLabel(int level) {
    if (level <= 1) return 'Weak';
    if (level == 2) return 'Fair';
    if (level == 3) return 'Good';
    return 'Strong';
  }

  // ── Registration ──────────────────────────────────────────────────────────
  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMsg = null;
      _successMsg = null;
    });
    HapticFeedback.lightImpact();

    try {
      final username = _usernameCtrl.text.trim();
      final password = _pwdCtrl.text.trim();

      // Check if username already taken
      final exists = await LocalUserStore.usernameExists(username);
      if (exists) {
        setState(() => _errorMsg = 'Username "$username" is already taken. Please choose another.');
        return;
      }

      // Save user
      await LocalUserStore.registerUser(username: username, password: password);
      HapticFeedback.heavyImpact();

      setState(() => _successMsg = 'Account created! You can now log in.');
      await Future.delayed(const Duration(milliseconds: 1400));

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const LoginScreen(),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 400),
        ),
      );
    } catch (e) {
      HapticFeedback.vibrate();
      setState(() => _errorMsg = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final pwd = _pwdCtrl.text;
    final strength = _strengthLevel(pwd);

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
                      // ── Logo ─────────────────────────────────────────────
                      Container(
                        width: 90,
                        height: 90,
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
                              size: 52,
                              color: Color(0xFF2C2B81)),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ── Heading ───────────────────────────────────────────
                      const Text(
                        'Avichi Scans',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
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
                          'Create Account',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5),
                        ),
                      ),
                      const SizedBox(height: 32),

                      // ── Registration Card ─────────────────────────────────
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
                              // Title
                              const Center(
                                child: Text(
                                  'Create Account',
                                  style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF2C2B81)),
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Center(
                                child: Text(
                                  'Choose your username and a secure password',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: Colors.grey, fontSize: 13),
                                ),
                              ),
                              const SizedBox(height: 24),

                              // ── Error banner ────────────────────────────
                              if (_errorMsg != null) ...[
                                _banner(
                                  icon: Icons.error_outline,
                                  text: _errorMsg!,
                                  bg: Colors.red.shade50,
                                  border: Colors.red.shade200,
                                  iconColor: Colors.red.shade600,
                                  textColor: Colors.red.shade700,
                                ),
                                const SizedBox(height: 16),
                              ],

                              // ── Success banner ──────────────────────────
                              if (_successMsg != null) ...[
                                _banner(
                                  icon: Icons.check_circle_outline,
                                  text: _successMsg!,
                                  bg: Colors.green.shade50,
                                  border: Colors.green.shade200,
                                  iconColor: Colors.green.shade600,
                                  textColor: Colors.green.shade700,
                                ),
                                const SizedBox(height: 16),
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
                                  hint: 'Choose a username',
                                  icon: Icons.person_outline,
                                ),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Please enter a username';
                                  }
                                  if (v.trim().length < 3) {
                                    return 'Username must be at least 3 characters';
                                  }
                                  if (!RegExp(r'^[a-zA-Z0-9_]+$')
                                      .hasMatch(v.trim())) {
                                    return 'Only letters, numbers and underscores allowed';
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
                                textInputAction: TextInputAction.next,
                                onChanged: (_) => setState(() {}),
                                decoration: _inputDeco(
                                  hint: 'Create a password',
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
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Please enter a password';
                                  }
                                  if (v.trim().length < 6) {
                                    return 'Password must be at least 6 characters';
                                  }
                                  return null;
                                },
                              ),

                              // ── Strength indicator ──────────────────────
                              if (pwd.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Row(children: [
                                  ...List.generate(5, (i) {
                                    return Expanded(
                                      child: Container(
                                        height: 4,
                                        margin: EdgeInsets.only(
                                            right: i < 4 ? 4 : 0),
                                        decoration: BoxDecoration(
                                          color: i < strength
                                              ? _strengthColor(strength)
                                              : Colors.grey.shade200,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                      ),
                                    );
                                  }),
                                  const SizedBox(width: 8),
                                  Text(
                                    _strengthLabel(strength),
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: _strengthColor(strength)),
                                  ),
                                ]),
                              ],
                              const SizedBox(height: 18),

                              // ── Confirm Password ────────────────────────
                              _label('Confirm Password'),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _confirmPwdCtrl,
                                obscureText: _obscureConfirm,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _register(),
                                decoration: _inputDeco(
                                  hint: 'Re-enter your password',
                                  icon: Icons.lock_outline,
                                  suffix: IconButton(
                                    icon: Icon(
                                        _obscureConfirm
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        size: 20,
                                        color: Colors.grey),
                                    onPressed: () => setState(() =>
                                        _obscureConfirm = !_obscureConfirm),
                                  ),
                                ),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Please confirm your password';
                                  }
                                  if (v.trim() != _pwdCtrl.text.trim()) {
                                    return 'Passwords do not match';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 28),

                              // ── Create Account button ───────────────────
                              SizedBox(
                                width: double.infinity,
                                height: 54,
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _register,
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
                                            Icon(Icons.person_add_outlined,
                                                size: 20),
                                            SizedBox(width: 10),
                                            Text('Create Account',
                                                style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight:
                                                        FontWeight.bold,
                                                    letterSpacing: 0.5)),
                                          ],
                                        ),
                                ),
                              ),
                              const SizedBox(height: 20),

                              // ── Back to Login ───────────────────────────
                              Center(
                                child: TextButton(
                                  onPressed: () => Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => const LoginScreen()),
                                  ),
                                  child: RichText(
                                    text: const TextSpan(
                                      text: 'Already have an account? ',
                                      style: TextStyle(
                                          color: Colors.grey, fontSize: 13),
                                      children: [
                                        TextSpan(
                                          text: 'Log In',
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

                      const SizedBox(height: 24),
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

  Widget _banner({
    required IconData icon,
    required String text,
    required Color bg,
    required Color border,
    required Color iconColor,
    required Color textColor,
  }) =>
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: border)),
        child: Row(children: [
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(width: 8),
          Expanded(
              child: Text(text,
                  style: TextStyle(color: textColor, fontSize: 12))),
        ]),
      );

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
