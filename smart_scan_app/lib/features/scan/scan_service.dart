import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

class ScanService {
  final ImagePicker _picker = ImagePicker();

  // ── Public API ────────────────────────────────────────────────────────────

  /// Scan using device camera (single image).
  Future<List<String>?> scanFromCamera() async {
    final file = await _pickSingleImage();
    if (file == null) return null;
    final path = await _persistImage(file.path);
    return path != null ? [path] : null;
  }

  /// Pick multiple images from gallery.
  Future<List<String>?> scanFromGallery({int limit = 1000}) async {
    final files = await _pickMultipleImages(limit);
    if (files.isEmpty) return null;
    final results = <String>[];
    for (final f in files) {
      final p = await _persistImage(f.path);
      if (p != null) results.add(p);
    }
    return results.isEmpty ? null : results;
  }

  /// Scan using ML Kit document scanner.
  Future<List<String>?> scanWithMlKit({int limit = 1000}) async {
    final paths = await _scanUsingMlKit(limit);
    if (paths == null || paths.isEmpty) return null;
    final results = <String>[];
    for (final p in paths) {
      final saved = await _persistImage(p);
      if (saved != null) results.add(saved);
    }
    return results.isEmpty ? null : results;
  }

  /// Alias for scanWithMlKit — used by PreviewScreen's "Add Pages" feature.
  Future<List<String>?> scanDocument({int limit = 1000}) async {
    return scanWithMlKit(limit: limit);
  }

  /// Scan by picking from Gallery using ML Kit Document Scanner
  /// (isGalleryImport: true) — applies document enhancement on gallery images.
  Future<List<String>?> scanFromGalleryWithMlKit({int limit = 1000}) async {
    try {
      final scanner = DocumentScanner(
        options: DocumentScannerOptions(
          documentFormats: {DocumentFormat.jpeg},
          mode: ScannerMode.full,
          pageLimit: limit,
          isGalleryImport: true,   // ← opens gallery picker with ML Kit
        ),
      );
      final result = await scanner.scanDocument();
      scanner.close();
      final images = result.images ?? [];
      debugPrint('ScanService Gallery ML Kit: ${images.length} image(s) returned');
      for (final p in images) debugPrint('  → $p');
      if (images.isEmpty) return null;

      final results = <String>[];
      for (final p in images) {
        final saved = await _persistImage(p);
        if (saved != null) results.add(saved);
      }
      return results.isEmpty ? null : results;
    } catch (e) {
      debugPrint('ScanService scanFromGalleryWithMlKit error: $e');
      // Fallback: use plain image_picker gallery pick
      return scanFromGallery(limit: limit);
    }
  }

  // ── Image Pickers ─────────────────────────────────────────────────────────

  Future<XFile?> _pickSingleImage() async {
    try {
      return await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
        preferredCameraDevice: CameraDevice.rear,
      );
    } catch (e) {
      debugPrint('Pick single image error: $e');
      return null;
    }
  }

  Future<List<XFile>> _pickMultipleImages(int limit) async {
    // pickMultiImage requires limit >= 2 on some plugin versions.
    final safeLimit = limit < 2 ? 2 : limit;
    try {
      return await _picker.pickMultiImage(imageQuality: 90, limit: safeLimit);
    } catch (e) {
      debugPrint('Pick multiple images error: $e — falling back to single pick');
      try {
        final single = await _picker.pickImage(
          source: ImageSource.gallery, imageQuality: 90);
        return single != null ? [single] : [];
      } catch (e2) {
        debugPrint('Single image fallback error: $e2');
        return [];
      }
    }
  }

  // ── ML Kit Scan ────────────────────────────────────────────────────────────

  Future<List<String>?> _scanUsingMlKit(int limit) async {
    try {
      final scanner = DocumentScanner(
        options: DocumentScannerOptions(
          documentFormats: {DocumentFormat.jpeg},
          mode: ScannerMode.full,
          pageLimit: limit,
          isGalleryImport: false,
        ),
      );
      final result = await scanner.scanDocument();
      scanner.close();
      final images = result.images ?? [];
      debugPrint('ScanService ML Kit: ${images.length} image(s) returned');
      for (final p in images) debugPrint('  → $p');
      return images.isEmpty ? null : images;
    } catch (e) {
      debugPrint('ML Kit scan error: $e');
      return null;
    }
  }

  // ── Persist image to app documents directory ──────────────────────────────
  //
  // KEY FIX: We do NOT re-encode the image through the `image` package.
  // ML Kit already outputs valid JPEG. We just COPY the file to a permanent
  // location so Android can't garbage-collect it from /tmp.

  Future<String?> _persistImage(String sourcePath) async {
    try {
      final docDir = await getApplicationDocumentsDirectory();
      final scansDir = Directory('${docDir.path}/scans');
      if (!scansDir.existsSync()) scansDir.createSync(recursive: true);

      final ts  = DateTime.now().millisecondsSinceEpoch;
      final dest = File('${scansDir.path}/scan_$ts.jpg');

      // Strategy 1: direct file copy (fastest — preserves original bytes)
      final src = File(sourcePath);
      if (src.existsSync()) {
        final bytes = await src.readAsBytes();
        if (bytes.isNotEmpty) {
          await dest.writeAsBytes(bytes);
          debugPrint('ScanService: copied ${bytes.length} B → ${dest.path}');
          return dest.path;
        }
      }

      // Strategy 2: XFile fallback for content:// URIs from ML Kit
      debugPrint('ScanService: file not found at $sourcePath, trying XFile');
      final xbytes = await XFile(sourcePath).readAsBytes();
      if (xbytes.isNotEmpty) {
        await dest.writeAsBytes(xbytes);
        debugPrint('ScanService: XFile saved ${xbytes.length} B → ${dest.path}');
        return dest.path;
      }

      debugPrint('ScanService: could not read any bytes from $sourcePath');
      return null;
    } catch (e) {
      debugPrint('ScanService _persistImage error: $e');
      return null;
    }
  }
}