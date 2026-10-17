import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─── Staff credential model (for local staff portal login) ────────────────────
class StaffUser {
  final String staffId;
  final String name;
  final String department;
  const StaffUser({required this.staffId, required this.name, required this.department});
}

// ─── Google user model ────────────────────────────────────────────────────────
class GoogleUser {
  final String email;
  final String displayName;
  final String? photoUrl;
  final String? accessToken;
  const GoogleUser({required this.email, required this.displayName, this.photoUrl, this.accessToken});
}

/// Simple local auth (staff portal) using SharedPreferences.
class AuthService {
  static const _keyLoggedIn  = 'auth_logged_in';
  static const _keyStaffId   = 'auth_staff_id';
  static const _keyStaffName = 'auth_staff_name';
  static const _keyDept      = 'auth_dept';

  static const _staffList = <Map<String, String>>[
    {'id': 'AVICHI001', 'password': 'staff@123',  'name': 'Admin Staff',     'dept': 'Administration'},
    {'id': 'AVICHI002', 'password': 'avichi@456', 'name': 'Lab Incharge',    'dept': 'Computer Lab'},
    {'id': 'AVICHI003', 'password': 'dept@789',   'name': 'Dept Coordinator','dept': 'Academics'},
    {'id': 'admin',     'password': 'admin123',   'name': 'Super Admin',     'dept': 'Management'},
  ];

  Future<StaffUser?> login(String staffId, String password) async {
    final id  = staffId.trim().toUpperCase();
    final pwd = password.trim();
    final match = _staffList.where((s) =>
        (s['id']!.toUpperCase() == id || s['id'] == staffId.trim()) && s['password'] == pwd,
    ).firstOrNull;
    if (match == null) return null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLoggedIn, true);
    await prefs.setString(_keyStaffId,   match['id']!);
    await prefs.setString(_keyStaffName, match['name']!);
    await prefs.setString(_keyDept,      match['dept']!);
    return StaffUser(staffId: match['id']!, name: match['name']!, department: match['dept']!);
  }

  Future<StaffUser?> getActiveSession() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_keyLoggedIn) != true) return null;
    return StaffUser(
      staffId:    prefs.getString(_keyStaffId)   ?? '',
      name:       prefs.getString(_keyStaffName) ?? '',
      department: prefs.getString(_keyDept)      ?? '',
    );
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyLoggedIn);
    await prefs.remove(_keyStaffId);
    await prefs.remove(_keyStaffName);
    await prefs.remove(_keyDept);
  }
}

/// Google Sign-In service — uses google_sign_in v6 with explicit serverClientId.
class GoogleAuthService {
  static const _keyGoogleEmail    = 'google_email';
  static const _keyGoogleName     = 'google_name';
  static const _keyGooglePhoto    = 'google_photo';
  static const _keyGoogleSignedIn = 'google_signed_in';

  // ── serverClientId = the Web OAuth client from google-services.json ──
  // This is REQUIRED for Google Sign-In to work on Android without SHA-1 mismatch.
  static const _webClientId =
      '336128771623-eap4u5mh49u784o9cip5lq2i6293mtnv.apps.googleusercontent.com';

  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId: _webClientId,
    scopes: [
      'email',
      'profile',
      'https://www.googleapis.com/auth/drive.file',
    ],
  );

  /// Returns the current GoogleSignIn instance for googleapis auth client use.
  static GoogleSignIn get instance => _googleSignIn;

  /// Returns current signed-in account or null.
  static GoogleSignInAccount? get currentAccount => _googleSignIn.currentUser;

  /// Returns true if a Google account is currently signed in.
  static bool get isSignedIn => _googleSignIn.currentUser != null;

  /// Attempts silent sign-in; falls back to interactive if needed.
  static Future<GoogleUser?> signInSilently() async {
    try {
      final account = await _googleSignIn.signInSilently();
      if (account == null) return null;
      await _persistUser(account);
      return _toGoogleUser(account);
    } catch (e) {
      return null;
    }
  }

  /// Interactive Google Sign-In.
  static Future<GoogleUser?> signIn() async {
    try {
      final account = await _googleSignIn.signIn();
      if (account == null) return null; // user cancelled
      await _persistUser(account);
      return _toGoogleUser(account);
    } catch (e) {
      throw Exception('Google Sign-In failed: ${e.toString()}');
    }
  }

  /// Signs out from Google and clears persisted data.
  static Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyGoogleEmail);
      await prefs.remove(_keyGoogleName);
      await prefs.remove(_keyGooglePhoto);
      await prefs.remove(_keyGoogleSignedIn);
    } catch (_) {}
  }

  /// Get persisted Google user from SharedPreferences.
  static Future<GoogleUser?> getPersistedUser() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_keyGoogleSignedIn) != true) return null;
    final email = prefs.getString(_keyGoogleEmail);
    final name  = prefs.getString(_keyGoogleName);
    if (email == null || name == null) return null;
    return GoogleUser(
      email: email,
      displayName: name,
      photoUrl: prefs.getString(_keyGooglePhoto),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  static Future<void> _persistUser(GoogleSignInAccount account) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyGoogleSignedIn, true);
    await prefs.setString(_keyGoogleEmail, account.email);
    await prefs.setString(_keyGoogleName, account.displayName ?? '');
    if (account.photoUrl != null) {
      await prefs.setString(_keyGooglePhoto, account.photoUrl!);
    }
  }

  static Future<GoogleUser> _toGoogleUser(GoogleSignInAccount account) async {
    String? token;
    try {
      final auth = await account.authentication;
      token = auth.accessToken;
    } catch (_) {}
    return GoogleUser(
      email:       account.email,
      displayName: account.displayName ?? account.email,
      photoUrl:    account.photoUrl,
      accessToken: token,
    );
  }
}

// ─── Firebase Email + Password Auth ──────────────────────────────────────────
/// Handles Gmail+Password login using Firebase Authentication.
/// Each user signs in with their own Gmail address and password.
// ─── Local staff credentials (used as fallback when Firebase is not yet ──────
// ─── configured, or as primary auth if Firebase Email/Password is disabled) ──
class _LocalAuth {
  static const _users = <Map<String, String>>[
    // ── Only one staff account ─────────────────────────────────────────────
    {'email': 'Avichi college', 'password': 'Avichi2017', 'name': 'Avichi college'},
    // ────────────────────────────────────────────────────────────────────────
  ];

  /// Returns display name if credentials match, null otherwise.
  static String? check(String email, String password) {
    final e = email.trim();
    final p = password.trim();
    for (final u in _users) {
      if (u['email'] == e && u['password'] == p) {
        return u['name'];
      }
    }
    return null;
  }
}

class FirebaseAuthService {
  static FirebaseAuth get _auth => FirebaseAuth.instance;
  static bool get isFirebaseSupported => Firebase.apps.isNotEmpty;

  // Track local-auth session (when Firebase is not configured)
  static bool _localSessionActive = false;
  static String? _localSessionEmail;

  /// Current signed-in Firebase user — or a fake sentinel when using local auth.
  /// Returns a non-null value if ANY auth method succeeded.
  static User? get currentUser {
    if (!isFirebaseSupported) return null;
    try {
      // If Firebase has a real user, return it
      if (_auth.currentUser != null) return _auth.currentUser;
    } catch (_) {}
    return null; // local session handled separately via SharedPreferences
  }

  /// Stream of auth state changes.
  static Stream<User?> get authStateChanges {
    if (!isFirebaseSupported) return const Stream.empty();
    return _auth.authStateChanges();
  }

  /// Sign in with Gmail address / username + password.
  ///
  /// Strategy:
  ///  1. Try local hardcoded credentials list first.
  ///  2. If not matched, try Firebase Email/Password login.
  ///  3. Throw a readable error if both fail.
  static Future<User?> signIn(String email, String password) async {
    // ── 1. Try local credentials first for testing/fallback bypass ────────
    final localName = _LocalAuth.check(email, password);
    if (localName != null) {
      debugPrint('[Auth] Local login success for $email');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('local_session_active', true);
      await prefs.setString('local_session_email', email.trim());
      await prefs.setString('local_session_name', localName);
      _localSessionActive = true;
      _localSessionEmail  = email.trim();
      return null; // special: null means "use local path"
    }

    // ── 2. Try Firebase ───────────────────────────────────────────────────
    if (!isFirebaseSupported) {
      throw Exception('Incorrect username or password. Please try again.');
    }
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      debugPrint('[Auth] Firebase login success: ${credential.user?.email}');
      return credential.user;
    } on FirebaseAuthException catch (e) {
      debugPrint('[FirebaseAuth] error — code: ${e.code}, msg: ${e.message}');
      throw Exception(_mapError(e));
    }
  }

  /// Check if a local (non-Firebase) session is active.
  static Future<bool> hasLocalSession() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('local_session_active') ?? false;
  }

  /// Retrieve the local session details.
  static Future<StaffUser?> getLocalSession() async {
    final prefs = await SharedPreferences.getInstance();
    final isActive = prefs.getBool('local_session_active') ?? false;
    if (!isActive) return null;
    final email = prefs.getString('local_session_email') ?? 'local';
    final name = prefs.getString('local_session_name') ?? 'Staff';
    return StaffUser(
      staffId: email,
      name: name,
      department: 'Staff Portal',
    );
  }

  /// Clear local session on logout.
  static Future<void> clearLocalSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('local_session_active');
    await prefs.remove('local_session_email');
    await prefs.remove('local_session_name');
    _localSessionActive = false;
    _localSessionEmail  = null;
  }

  static Future<void> signOut() async {
    if (isFirebaseSupported) {
      try {
        await _auth.signOut();
      } catch (_) {}
    }
    await clearLocalSession();
  }

  /// Create a new account with Gmail address + password.
  static Future<User?> signUp(String email, String password) async {
    if (!isFirebaseSupported) throw Exception('Firebase is not configured.');
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      return credential.user;
    } on FirebaseAuthException catch (e) {
      throw _mapError(e);
    }
  }

  /// Send a password reset email.
  static Future<void> forgotPassword(String email) async {
    if (!isFirebaseSupported) throw Exception('Firebase is not configured.');
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapError(e));
    }
  }



  /// Map Firebase error codes to friendly messages.
  /// Firebase Auth v5+ merges user-not-found + wrong-password → 'invalid-credential'.
  static String _mapError(FirebaseAuthException e) {
    switch (e.code) {
      // ── New unified code (Firebase Auth v5+) ──────────────────────────────
      case 'invalid-credential':
        return 'Incorrect Gmail or password. Please check and try again.';
      // ── Legacy codes (still fired in some SDK versions) ───────────────────
      case 'user-not-found':
        return 'No account found for this Gmail address.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      // ── Other codes ───────────────────────────────────────────────────────
      case 'invalid-email':
        return 'Please enter a valid Gmail address.';
      case 'user-disabled':
        return 'This account has been disabled. Contact admin.';
      case 'email-already-in-use':
        return 'An account already exists with this Gmail.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'too-many-requests':
        return 'Too many login attempts. Please try again later.';
      case 'network-request-failed':
        return 'No internet connection. Please check your network.';
      case 'operation-not-allowed':
        return 'Email/password login is not enabled. Contact admin.';
      default:
        // Show the raw code in the message so it\'s visible without logcat
        return 'Login error (${e.code}). Please try again.';
    }
  }
}
