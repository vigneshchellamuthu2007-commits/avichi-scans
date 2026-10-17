import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores and retrieves locally registered user accounts using SharedPreferences.
///
/// Accounts are saved as a JSON list under the key [_keyUsers].
/// Each entry looks like: {"username": "alice", "password": "secret123"}
///
/// NOTE: Passwords are stored in plain text here for a simple local demo.
/// In a production app, use a one-way hash (e.g., bcrypt / SHA-256 + salt).
class LocalUserStore {
  static const _keyUsers = 'local_registered_users';

  // ── Read all saved users ─────────────────────────────────────────────────
  static Future<List<Map<String, String>>> _allUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyUsers);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => Map<String, String>.from(e as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ── Save updated list ────────────────────────────────────────────────────
  static Future<void> _saveUsers(List<Map<String, String>> users) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUsers, jsonEncode(users));
  }

  // ── Public API ───────────────────────────────────────────────────────────

  /// Returns true if a user with [username] already exists (case-insensitive).
  static Future<bool> usernameExists(String username) async {
    final users = await _allUsers();
    final uLower = username.trim().toLowerCase();
    return users.any((u) => u['username']?.toLowerCase() == uLower);
  }

  /// Register a new user. Throws if username is taken.
  static Future<void> registerUser({
    required String username,
    required String password,
  }) async {
    final users = await _allUsers();
    final uLower = username.trim().toLowerCase();
    if (users.any((u) => u['username']?.toLowerCase() == uLower)) {
      throw Exception('Username already taken.');
    }
    users.add({'username': username.trim(), 'password': password.trim()});
    await _saveUsers(users);
  }

  /// Authenticate against stored users.
  /// Returns the user's display username on success, or null on failure.
  /// Matches username case-insensitively, password case-sensitively.
  static Future<String?> authenticate({
    required String username,
    required String password,
  }) async {
    final users = await _allUsers();
    final uLower = username.trim().toLowerCase();
    for (final u in users) {
      if (u['username']?.toLowerCase() == uLower &&
          u['password'] == password.trim()) {
        return u['username']; // return original casing
      }
    }
    return null;
  }

  /// Delete a registered user (for account management / admin use).
  static Future<void> deleteUser(String username) async {
    final users = await _allUsers();
    users.removeWhere(
        (u) => u['username']?.toLowerCase() == username.toLowerCase());
    await _saveUsers(users);
  }

  /// Clear all registered users (use with caution).
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUsers);
  }
}
