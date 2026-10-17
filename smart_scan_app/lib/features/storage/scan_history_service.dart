import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

class ScanHistoryService {
  static const String _key = 'scan_history_v2';

  Future<List<ScanRecord>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    final records = <ScanRecord>[];
    for (final item in raw) {
      try {
        final r = ScanRecord.fromJson(jsonDecode(item));
        if (File(r.filePath).existsSync()) records.add(r);
      } catch (_) {}
    }
    return records;
  }

  Future<void> addRecord(ScanRecord record) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    raw.insert(0, jsonEncode(record.toJson()));
    await prefs.setStringList(_key, raw.take(100).toList());
  }

  Future<void> updateDriveLink(ScanRecord record, String link) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    final updated = raw.map((item) {
      try {
        final r = ScanRecord.fromJson(jsonDecode(item));
        if (r.filePath == record.filePath) {
          return jsonEncode(r.copyWith(driveLink: link).toJson());
        }
        return item;
      } catch (_) { return item; }
    }).toList();
    await prefs.setStringList(_key, updated);
  }

  Future<void> renameRecord(ScanRecord record, String newName) async {
    // ── Step 1: Rename the actual file on disk ──────────────────────────────
    String newFilePath = record.filePath;
    try {
      final oldFile = File(record.filePath);
      if (oldFile.existsSync()) {
        final dir      = oldFile.parent.path;
        final ext      = record.filePath.split('.').last;   // pdf or jpg etc.
        final safeName = newName.replaceAll(RegExp(r'[/\\:*?"<>|]'), '_');
        newFilePath    = '$dir/$safeName.$ext';
        if (newFilePath != record.filePath) {
          await oldFile.rename(newFilePath);
        }
      }
    } catch (e) {
      // If rename fails, keep old path but still update display name
      newFilePath = record.filePath;
    }

    // ── Step 2: Update SharedPreferences with new name AND new filePath ────
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    final updated = raw.map((item) {
      try {
        final r = ScanRecord.fromJson(jsonDecode(item));
        if (r.filePath == record.filePath) {
          return jsonEncode(r.copyWith(name: newName, filePath: newFilePath).toJson());
        }
        return item;
      } catch (_) { return item; }
    }).toList();
    await prefs.setStringList(_key, updated);
  }

  Future<void> deleteRecord(ScanRecord record) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    raw.removeWhere((item) {
      try { return ScanRecord.fromJson(jsonDecode(item)).filePath == record.filePath; }
      catch (_) { return false; }
    });
    await prefs.setStringList(_key, raw);
    try { final f = File(record.filePath); if (f.existsSync()) await f.delete(); } catch (_) {}
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}

class ScanRecord {
  final String   filePath;
  final DateTime scannedAt;
  final String   name;
  final bool     isPdf;
  final String?  driveLink;      // ← NEW: stores Drive shareable link

  const ScanRecord({
    required this.filePath,
    required this.scannedAt,
    required this.name,
    required this.isPdf,
    this.driveLink,
  });

  ScanRecord copyWith({String? name, String? filePath, String? driveLink}) => ScanRecord(
    filePath:  filePath  ?? this.filePath,
    scannedAt: scannedAt,
    name:      name      ?? this.name,
    isPdf:     isPdf,
    driveLink: driveLink ?? this.driveLink,
  );

  factory ScanRecord.fromJson(Map<String, dynamic> j) => ScanRecord(
    filePath:  j['filePath']  as String,
    scannedAt: DateTime.parse(j['scannedAt'] as String),
    name:      j['name']      as String? ?? 'Scan',
    isPdf:     j['isPdf']     as bool?   ?? false,
    driveLink: j['driveLink'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'filePath':  filePath,
    'scannedAt': scannedAt.toIso8601String(),
    'name':      name,
    'isPdf':     isPdf,
    if (driveLink != null) 'driveLink': driveLink,
  };
}
