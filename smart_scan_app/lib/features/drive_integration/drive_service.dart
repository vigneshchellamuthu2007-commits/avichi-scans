import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:smart_scan_app/features/auth/auth_service.dart';

/// HTTP client that injects Google OAuth2 authorization headers.
class _GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _inner = http.Client();

  _GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _inner.send(request);
  }
}

/// Represents a Google Drive folder.
class DriveFolder {
  final String id;
  final String name;

  const DriveFolder({required this.id, required this.name});
}

/// Service for Google Drive upload with auto-sign-in.
///
/// Uses google_sign_in v6 API (classic, non-singleton).
/// Uploads scans to specified or default ("Avichi Scans") folder in user's Drive,
/// then makes the file public and returns a shareable web-view link.
class DriveService {
  static const String _defaultFolderName = 'Avichi Scans';

  // ── Ensure the user is signed in and has Drive token ─────────────────────

  Future<Map<String, String>?> _getAuthHeaders() async {
    try {
      // Try existing session first
      GoogleSignInAccount? account = GoogleAuthService.currentAccount;

      // Try silent sign-in if not signed in
      account ??= await GoogleAuthService.instance.signInSilently();

      // Fall back to interactive sign-in
      account ??= await GoogleAuthService.instance.signIn();

      if (account == null) return null;

      final auth = await account.authentication;
      final token = auth.accessToken;
      if (token == null) return null;

      return {'Authorization': 'Bearer $token'};
    } catch (e) {
      debugPrint('DriveService._getAuthHeaders error: $e');
      return null;
    }
  }

  /// Returns true if the user is currently signed in to Google.
  bool get isSignedIn => GoogleAuthService.isSignedIn;

  /// Interactive sign-in. Returns true on success.
  Future<bool> signIn() async {
    try {
      final user = await GoogleAuthService.signIn();
      return user != null;
    } catch (e) {
      debugPrint('DriveService.signIn error: $e');
      return false;
    }
  }

  /// Signs out from Google.
  Future<void> signOut() async {
    await GoogleAuthService.signOut();
  }

  // ── Folder Management ───────────────────────────────────────────────────

  /// Fetch list of existing folders from user's Google Drive.
  Future<List<DriveFolder>> fetchFolders() async {
    final headers = await _getAuthHeaders();
    if (headers == null) return [];

    try {
      final driveApi = drive.DriveApi(_GoogleAuthClient(headers));
      final q = "mimeType='application/vnd.google-apps.folder' and trashed=false";
      final list = await driveApi.files.list(
        q: q,
        spaces: 'drive',
        $fields: 'files(id,name)',
        pageSize: 50,
      );

      final folders = <DriveFolder>[];
      if (list.files != null) {
        for (final f in list.files!) {
          if (f.id != null && f.name != null) {
            folders.add(DriveFolder(id: f.id!, name: f.name!));
          }
        }
      }
      return folders;
    } catch (e) {
      debugPrint('DriveService.fetchFolders error: $e');
      return [];
    }
  }

  /// Create a new folder in Google Drive.
  Future<DriveFolder?> createFolder(String folderName, {String? parentId}) async {
    final headers = await _getAuthHeaders();
    if (headers == null) return null;

    try {
      final driveApi = drive.DriveApi(_GoogleAuthClient(headers));
      final folder = drive.File()
        ..name = folderName.trim()
        ..mimeType = 'application/vnd.google-apps.folder';

      if (parentId != null && parentId.isNotEmpty) {
        folder.parents = [parentId];
      }

      final created = await driveApi.files.create(folder);
      if (created.id != null && created.name != null) {
        return DriveFolder(id: created.id!, name: created.name!);
      }
      return null;
    } catch (e) {
      debugPrint('DriveService.createFolder error: $e');
      return null;
    }
  }

  // ── Core: upload file → make public → return shareable link ──────────────

  /// Uploads [file] to specified folder (or default "Avichi Scans") in Google Drive.
  ///
  /// Returns a publicly shareable web-view link on success, or null.
  Future<String?> uploadFileToDrive(
    File file, {
    String? folderId,
    String? folderName,
    void Function(double progress)? onProgress,
  }) async {
    // ── Step 0: Get auth headers ─────────────────────────────────────────
    final headers = await _getAuthHeaders();
    if (headers == null) {
      throw Exception('Google Sign-In required. Please sign in first.');
    }

    try {
      final driveApi = drive.DriveApi(_GoogleAuthClient(headers));

      // ── Step 1: Resolve target folder ID ─────────────────────────────
      onProgress?.call(0.1);
      String? targetFolderId = folderId;

      if (targetFolderId == null || targetFolderId.isEmpty) {
        final nameToUse = (folderName != null && folderName.trim().isNotEmpty)
            ? folderName.trim()
            : _defaultFolderName;
        targetFolderId = await _getOrCreateFolder(driveApi, nameToUse);
      }

      // ── Step 2: Upload the file ───────────────────────────────────────
      onProgress?.call(0.3);
      final fileName  = p.basename(file.path);
      final fileBytes = await file.readAsBytes();
      final mimeType  = _mimeType(fileName);

      final driveFile = drive.File()
        ..name     = fileName
        ..mimeType = mimeType;

      if (targetFolderId != null && targetFolderId.isNotEmpty) {
        driveFile.parents = [targetFolderId];
      }

      final media = drive.Media(
        Stream.fromIterable([fileBytes]),
        fileBytes.length,
        contentType: mimeType,
      );

      onProgress?.call(0.5);
      final uploaded = await driveApi.files.create(driveFile, uploadMedia: media);

      if (uploaded.id == null) {
        throw Exception('Upload completed but Drive returned null file ID.');
      }
      onProgress?.call(0.75);

      // ── Step 3: Make the file publicly readable ────────────────────────
      final permission = drive.Permission()
        ..type = 'anyone'
        ..role = 'reader';
      await driveApi.permissions.create(permission, uploaded.id!);

      // ── Step 4: Fetch shareable link ──────────────────────────────────
      onProgress?.call(0.9);
      final fileInfo = await driveApi.files.get(
        uploaded.id!,
        $fields: 'id,name,webViewLink,webContentLink',
      ) as drive.File;

      final link = fileInfo.webViewLink
          ?? 'https://drive.google.com/file/d/${uploaded.id}/view?usp=sharing';

      onProgress?.call(1.0);
      debugPrint('DriveService: uploaded "$fileName" → $link');
      return link;
    } catch (e) {
      debugPrint('DriveService.uploadFileToDrive error: $e');
      rethrow;
    }
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  Future<String?> _getOrCreateFolder(drive.DriveApi api, String folderName) async {
    try {
      final q = "mimeType='application/vnd.google-apps.folder' "
          "and name='$folderName' and trashed=false";
      final list = await api.files.list(
        q: q,
        spaces: 'drive',
        $fields: 'files(id,name)',
      );
      if (list.files != null && list.files!.isNotEmpty) {
        return list.files!.first.id;
      }
      // Create folder
      final folder = drive.File()
        ..name     = folderName
        ..mimeType = 'application/vnd.google-apps.folder';
      final created = await api.files.create(folder);
      return created.id;
    } catch (e) {
      debugPrint('DriveService._getOrCreateFolder error: $e');
      return null;
    }
  }

  String _mimeType(String fileName) {
    final ext = p.extension(fileName).toLowerCase();
    switch (ext) {
      case '.pdf':  return 'application/pdf';
      case '.jpg':
      case '.jpeg': return 'image/jpeg';
      case '.png':  return 'image/png';
      default:      return 'application/octet-stream';
    }
  }
}

