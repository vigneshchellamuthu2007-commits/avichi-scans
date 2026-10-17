import 'dart:io';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:smart_scan_app/core/theme/app_theme.dart';
import 'package:smart_scan_app/features/auth/auth_service.dart';
import 'package:smart_scan_app/features/drive_integration/drive_service.dart';
import 'package:smart_scan_app/features/drive_integration/drive_folder_picker.dart';
import 'package:smart_scan_app/features/storage/scan_history_service.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:image/image.dart' as img;

// ── Top-level isolate helpers (must be top-level for compute()) ──────────────
Uint8List _decodeAndEncodeJpg(Uint8List rawBytes) {
  final decoded = img.decodeImage(rawBytes);
  if (decoded == null) return Uint8List(0);
  return Uint8List.fromList(img.encodeJpg(decoded, quality: 90));
}

Uint8List _rotateJpg(List<dynamic> args) {
  final Uint8List rawBytes = args[0] as Uint8List;
  final int angle         = args[1] as int;
  final decoded = img.decodeImage(rawBytes);
  if (decoded == null) return Uint8List(0);
  final rotated = img.copyRotate(decoded, angle: angle);
  return Uint8List.fromList(img.encodeJpg(rotated, quality: 92));
}

Uint8List _adjustJpg(List<dynamic> args) {
  final Uint8List rawBytes = args[0] as Uint8List;
  final double brightness  = args[1] as double;
  final double contrast    = args[2] as double;
  var decoded = img.decodeImage(rawBytes);
  if (decoded == null) return Uint8List(0);
  if (brightness != 0) decoded = img.adjustColor(decoded, brightness: 1.0 + (brightness / 100.0));
  if (contrast   != 0) decoded = img.adjustColor(decoded, contrast:   1.0 + (contrast   / 100.0));
  return Uint8List.fromList(img.encodeJpg(decoded, quality: 92));
}

class ResultScreen extends StatefulWidget {
  final List<String> imagePaths;
  final String       scanTypeName;
  const ResultScreen({Key? key, required this.imagePaths, this.scanTypeName = 'Document'}) : super(key: key);
  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

// Drive upload states
enum _DriveState { idle, uploading, done, failed }

class _ResultScreenState extends State<ResultScreen> {
  final _drive   = DriveService();
  final _history = ScanHistoryService();

  bool        _pdfBuilding  = true;    // true while building PDF
  int         _page         = 0;
  File?       _pdf;
  String?     _link;
  String      _name         = '';
  ScanRecord? _record;
  String?     _pdfError;

  // Drive upload state
  _DriveState _driveState        = _DriveState.idle;
  double      _uploadProgress    = 0;
  int         _retryCount        = 0;
  String?     _targetFolderName;
  static const _maxRetries       = 3;

  // ── Edit state ────────────────────────────────────────────────────────────
  late List<String> _editedPaths;   // mutable working copy
  bool   _hasEdits   = false;
  bool   _isUpdating = false;
  bool   _showEdit   = false;       // toggle edit panel
  double _brightness = 0.0;         // -100 to 100
  double _contrast   = 0.0;         // -100 to 100

  @override
  void initState() {
    super.initState();
    _editedPaths = List.from(widget.imagePaths);
    _run();
  }

  /// Returns true if the path looks like an already-saved PDF (from history).
  bool _isExistingPdf(String path) =>
      path.toLowerCase().endsWith('.pdf') && File(path).existsSync();

  bool get _isPdfSource =>
      _editedPaths.length == 1 && _isExistingPdf(_editedPaths.first);

  Future<void> _run() async {
    // ─── CASE A: Single existing PDF path (opened from history) ──────────
    if (widget.imagePaths.length == 1 && _isExistingPdf(widget.imagePaths.first)) {
      final existingFile = File(widget.imagePaths.first);
      _name = existingFile.path.split('/').last.replaceAll('.pdf', '');
      _pdf  = existingFile;
      debugPrint('ResultScreen: existing PDF detected → ${existingFile.path}');

      if (!mounted) return;
      final records = await _history.loadHistory();
      final match = records.where((r) => r.filePath == existingFile.path).toList();
      if (match.isNotEmpty) {
        _record = match.first;
        _link   = _record!.driveLink;
        // If already uploaded, show done state
        if (_link != null) {
          setState(() { _driveState = _DriveState.done; _pdfBuilding = false; });
        } else {
          setState(() => _pdfBuilding = false);
        }
      } else {
        setState(() => _pdfBuilding = false);
      }
      return;
    }

    // ─── CASE B: Fresh scan — list of raw image paths → build PDF ────────
    final ts = DateTime.now();
    _name = 'Avichi_Scan'
        '_${ts.year}-${ts.month.toString().padLeft(2,'0')}-${ts.day.toString().padLeft(2,'0')}'
        '_${ts.hour.toString().padLeft(2,'0')}-${ts.minute.toString().padLeft(2,'0')}-${ts.second.toString().padLeft(2,'0')}';

    String? pdfError;
    try {
      final doc = pw.Document();
      int addedPages = 0;

      for (final imgPath in _editedPaths) {
        debugPrint('ResultScreen: processing image → $imgPath');

        Uint8List? rawBytes;

        final f = File(imgPath);
        if (f.existsSync()) {
          final b = await f.readAsBytes();
          if (b.isNotEmpty) rawBytes = b;
        }

        if (rawBytes == null || rawBytes.isEmpty) {
          try {
            final b = await XFile(imgPath).readAsBytes();
            if (b.isNotEmpty) rawBytes = b;
          } catch (e) {
            debugPrint('ResultScreen: XFile failed: $e');
          }
        }

        if (rawBytes == null || rawBytes.isEmpty) continue;

        // ── Run heavy decode/encode in background isolate (faster!) ─────────
        Uint8List jpegBytes;
        try {
          jpegBytes = await compute(_decodeAndEncodeJpg, rawBytes);
          if (jpegBytes.isEmpty) continue;
        } catch (e) {
          debugPrint('ResultScreen: image decode/encode failed: $e — SKIPPING');
          continue;
        }

        doc.addPage(pw.Page(
          margin: const pw.EdgeInsets.all(0),
          build: (_) => pw.Image(pw.MemoryImage(jpegBytes), fit: pw.BoxFit.contain),
        ));
        addedPages++;
      }

      if (addedPages == 0) {
        throw Exception('No valid images found. Scanned images could not be read.');
      }

      final dir = await getApplicationDocumentsDirectory();
      _pdf = File('${dir.path}/$_name.pdf');
      final pdfBytes = await doc.save();
      await _pdf!.writeAsBytes(pdfBytes);

      _record = ScanRecord(filePath: _pdf!.path, scannedAt: ts, name: _name, isPdf: true);
      await _history.addRecord(_record!);
    } catch (e) {
      debugPrint('ResultScreen PDF build error: $e');
      pdfError = e.toString().replaceAll('Exception: ', '');
      _pdf = null;
    }

    if (!mounted) return;
    // PDF is ready — show result immediately. Drive upload is explicit (user taps button).
    setState(() {
      _pdfBuilding = false;
      if (pdfError != null) _pdfError = pdfError;
    });
  }

  /// Called when user explicitly taps "Save to Drive" button.
  Future<void> _saveToDrive() async {
    if (_pdf == null) return;

    // Ensure signed in first
    if (!_drive.isSignedIn) {
      try {
        final user = await GoogleAuthService.signIn();
        if (user == null) {
          _snack('Sign in with Google to upload to Drive', Colors.orange);
          return;
        }
      } catch (e) {
        _snack('Google Sign-in failed: $e', Colors.red);
        return;
      }
    }

    // ── Prompt user to choose Drive folder location ──────────────────
    final selectedFolder = await DriveFolderPickerSheet.show(context, _drive);
    if (selectedFolder == null) return; // User cancelled

    setState(() {
      _driveState = _DriveState.uploading;
      _uploadProgress = 0;
      _targetFolderName = selectedFolder.name;
    });

    for (int attempt = 1; attempt <= _maxRetries; attempt++) {
      try {
        if (mounted) setState(() => _retryCount = attempt - 1);
        _link = await _drive.uploadFileToDrive(
          _pdf!,
          folderId: selectedFolder.id,
          folderName: selectedFolder.name,
          onProgress: (p) {
            if (mounted) setState(() => _uploadProgress = p);
          },
        );
        if (_link != null && _record != null) {
          await _history.updateDriveLink(_record!, _link!);
        }
        if (mounted) setState(() => _driveState = _DriveState.done);
        return;
      } catch (e) {
        debugPrint('Drive upload attempt $attempt failed: $e');
        if (attempt == _maxRetries) {
          if (mounted) setState(() => _driveState = _DriveState.failed);
          _snack('Upload failed: ${e.toString().replaceAll('Exception: ', '')}', Colors.red);
        } else {
          await Future.delayed(const Duration(seconds: 2));
        }
      }
    }
  }

  // ── Edit actions ──────────────────────────────────────────────────────────

  /// Rotate current page by [angle] degrees (90 or -90).
  Future<void> _rotatePage(int angle) async {
    if (_isPdfSource) return;
    final path = _editedPaths[_page];
    try {
      final bytes = await File(path).readAsBytes();
      // Background isolate — non-blocking on UI
      final rotated = await compute(_rotateJpg, [bytes, angle]);
      if (rotated.isEmpty) return;
      final dir = await getTemporaryDirectory();
      final out = File('${dir.path}/rot_${_page}_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await out.writeAsBytes(rotated);
      setState(() {
        _editedPaths[_page] = out.path;
        _hasEdits = true;
      });
    } catch (e) {
      debugPrint('Rotate failed: $e');
      _snack('Rotation failed: $e', Colors.red);
    }
  }

  /// Apply brightness/contrast to current page.
  Future<void> _applyAdjustments() async {
    if (_isPdfSource) return;
    final path = _editedPaths[_page];
    try {
      final bytes = await File(path).readAsBytes();
      // Background isolate — non-blocking on UI
      final adjusted = await compute(_adjustJpg, [bytes, _brightness, _contrast]);
      if (adjusted.isEmpty) return;
      final dir = await getTemporaryDirectory();
      final out = File('${dir.path}/adj_${_page}_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await out.writeAsBytes(adjusted);
      setState(() {
        _editedPaths[_page] = out.path;
        _hasEdits = true;
        _brightness = 0;
        _contrast   = 0;
      });
      _snack('Adjustments applied ✅', Colors.green.shade700);
    } catch (e) {
      debugPrint('Adjust failed: $e');
      _snack('Adjustment failed: $e', Colors.red);
    }
  }

  /// Delete current page from the list.
  void _deletePage() {
    if (_editedPaths.length <= 1) {
      _snack('Cannot delete the only page', Colors.orange.shade700);
      return;
    }
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Page?'),
        content: Text('Remove page ${_page + 1} from this document?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _editedPaths.removeAt(_page);
                if (_page >= _editedPaths.length) _page = _editedPaths.length - 1;
                _hasEdits = true;
              });
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  /// Pick extra images from gallery and append.
  Future<void> _addPageFromGallery() async {
    final picker = ImagePicker();
    List<XFile> files = [];
    try {
      // pickMultiImage requires limit >= 2 on some versions; catch and fallback
      files = await picker.pickMultiImage(imageQuality: 90, limit: 20);
    } catch (_) {
      try {
        final single = await picker.pickImage(source: ImageSource.gallery, imageQuality: 90);
        if (single != null) files = [single];
      } catch (e) {
        debugPrint('Gallery pick error: $e');
      }
    }
    if (files.isEmpty) return;
    setState(() {
      _editedPaths.addAll(files.map((f) => f.path));
      _page = _editedPaths.length - files.length;
      _hasEdits = true;
    });
    _snack('${files.length} page(s) added ✅', Colors.green.shade700);
  }

  /// Rebuild the PDF from the current edited paths.
  Future<void> _updatePdf() async {
    if (_pdf == null) return;
    setState(() => _isUpdating = true);
    try {
      final doc = pw.Document();
      int count = 0;
      for (final imgPath in _editedPaths) {
        Uint8List? raw;
        final f = File(imgPath);
        if (f.existsSync()) raw = await f.readAsBytes();
        raw ??= await XFile(imgPath).readAsBytes();
        if (raw.isEmpty) continue;
        // Background isolate for each page (faster!)
        final jpeg = await compute(_decodeAndEncodeJpg, raw);
        if (jpeg.isEmpty) continue;
        doc.addPage(pw.Page(
          margin: const pw.EdgeInsets.all(0),
          build: (_) => pw.Image(pw.MemoryImage(jpeg), fit: pw.BoxFit.contain),
        ));
        count++;
      }
      if (count == 0) throw Exception('No valid pages to save.');
      await _pdf!.writeAsBytes(await doc.save());
      setState(() { _hasEdits = false; _isUpdating = false; });
      _snack('PDF updated — $count page(s) ✅', Colors.green.shade700);
    } catch (e) {
      setState(() => _isUpdating = false);
      _snack('Update failed: $e', Colors.red);
    }
  }

  // ── Rename PDF ────────────────────────────────────────────────────────────
  Future<void> _renameDialog() async {
    if (_pdf == null) return;
    final ctrl = TextEditingController(text: _name);
    final newName = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.drive_file_rename_outline, color: AppTheme.primaryColor),
          SizedBox(width: 8),
          Text('Rename PDF'),
        ]),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'File name',
            hintText: 'Enter new name',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            prefixIcon: const Icon(Icons.description_outlined),
          ),
          textInputAction: TextInputAction.done,
          onSubmitted: (v) => Navigator.pop(context, v.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor, foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            child: const Text('Rename'),
          ),
        ],
      ),
    );
    if (newName == null || newName.isEmpty || newName == _name) return;

    // Rename the actual file on disk
    try {
      final safeName = newName.replaceAll(RegExp(r'[/\\:*?"<>|]'), '_');
      final dir = _pdf!.parent.path;
      final newPath = '$dir/$safeName.pdf';
      if (newPath != _pdf!.path) {
        final renamed = await _pdf!.rename(newPath);
        _pdf = renamed;
      }
      // Update history record
      if (_record != null) {
        await _history.renameRecord(_record!, newName);
        _record = _record!.copyWith(name: newName, filePath: _pdf!.path);
      }
      setState(() => _name = newName);
      _snack('Renamed to "$newName" ✅', Colors.green.shade700);
    } catch (e) {
      _snack('Rename failed: $e', Colors.red);
    }
  }

  /// Open a full-screen image viewer.
  void _openFullScreen() {
    if (_isPdfSource || _editedPaths.isEmpty) return;
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => _FullScreenViewer(
        paths: _editedPaths,
        initialPage: _page,
      ),
    ));
  }

  void _snack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      duration: const Duration(seconds: 2),
    ));
  }

  void _copyLink() {
    if (_link == null) return;
    Clipboard.setData(ClipboardData(text: _link!));
    _snack('✅ Drive link copied!', Colors.green.shade700);
  }

  void _showShareLinkModal() {
    if (_link == null) return;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => SafeArea(child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 36, height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          const Row(children: [
            Icon(Icons.cloud_done, color: Colors.green),
            SizedBox(width: 8),
            Text('Shareable Drive Link', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ]),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200)),
            child: Text(_link!, style: const TextStyle(fontSize: 12, color: Colors.blue),
                maxLines: 3, overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _linkBtn(Icons.copy, 'Copy Link', Colors.indigo, () {
              Navigator.pop(context); _copyLink();
            })),
            const SizedBox(width: 8),
            Expanded(child: _linkBtn(Icons.share, 'Share', Colors.blue, () {
              Navigator.pop(context);
              Share.share(_link!, subject: _name);
            })),
            const SizedBox(width: 8),
            Expanded(child: _linkBtn(Icons.open_in_browser, 'Open', Colors.teal, () {
              Navigator.pop(context);
              launchUrl(Uri.parse(_link!), mode: LaunchMode.externalApplication);
            })),
          ]),
        ]),
      )),
    );
  }

  Widget _linkBtn(IconData icon, String label, Color color, VoidCallback onTap) => ElevatedButton(
    onPressed: onTap,
    style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(vertical: 10)),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 18), const SizedBox(height: 4),
      Text(label, style: const TextStyle(fontSize: 11)),
    ]),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: GestureDetector(
          onTap: _pdfBuilding ? null : _renameDialog,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  _pdfBuilding ? 'Processing…' : _name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              if (!_pdfBuilding && _pdf != null) ...[
                const SizedBox(width: 4),
                const Icon(Icons.edit, size: 14, color: Colors.white70),
              ],
            ],
          ),
        ),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          if (!_pdfBuilding && _pdf != null)
            IconButton(
              icon: const Icon(Icons.drive_file_rename_outline),
              tooltip: 'Rename PDF',
              onPressed: _renameDialog,
            ),
          if (!_pdfBuilding && !_isPdfSource)
            IconButton(
              icon: Icon(_showEdit ? Icons.edit_off : Icons.tune,
                  color: _hasEdits ? Colors.amber : Colors.white),
              tooltip: _showEdit ? 'Hide Editor' : 'Edit / Adjust',
              onPressed: () => setState(() => _showEdit = !_showEdit),
            ),
          if (!_pdfBuilding && _pdf != null)
            IconButton(icon: const Icon(Icons.share), onPressed: _share),
          if (!_pdfBuilding && _link != null)
            IconButton(icon: const Icon(Icons.link), onPressed: _showShareLinkModal),
        ],
      ),
      body: _pdfBuilding ? _progressBuildingPdf() : _result(),
    );
  }

  /// Shown while PDF is being built from images.
  Widget _progressBuildingPdf() {
    return Center(child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(width: 86, height: 86,
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withAlpha(18),
            shape: BoxShape.circle),
          child: const Icon(Icons.picture_as_pdf, size: 44, color: AppTheme.primaryColor),
        ),
        const SizedBox(height: 24),
        const CircularProgressIndicator(),
        const SizedBox(height: 16),
        const Text('Saving PDF…', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Text('Please wait a moment', style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
      ]),
    ));
  }

  Widget _result() {
    return SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(children: [
      if (_editedPaths.isNotEmpty) _imgCard(),
      const SizedBox(height: 12),

      // ── Edit/Adjust Panel ──────────────────────────────────────────────────
      if (_showEdit && !_isPdfSource) _editPanel(),

      // ── Update PDF banner ─────────────────────────────────────────────────
      if (_hasEdits && _pdf != null) ...[
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.amber.shade300),
          ),
          child: Row(children: [
            Icon(Icons.warning_amber_rounded, color: Colors.amber.shade700, size: 20),
            const SizedBox(width: 8),
            const Expanded(child: Text('You have unsaved edits',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
            ElevatedButton.icon(
              icon: _isUpdating
                  ? const SizedBox(width: 14, height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.save, size: 16),
              label: Text(_isUpdating ? 'Saving…' : 'Update PDF'),
              onPressed: _isUpdating ? null : _updatePdf,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber.shade700,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
          ]),
        ),
      ],

      const SizedBox(height: 10),

      // ── PDF status card ──────────────────────────────────────────────────
      if (_pdf != null)
        _savedChip()
      else
        Container(
          width: double.infinity, padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.red.shade50, borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.red.shade200),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.error, color: Colors.red, size: 22),
              SizedBox(width: 8),
              Text('PDF Save Failed ❌', style: TextStyle(
                  fontWeight: FontWeight.bold, color: Colors.red, fontSize: 13)),
            ]),
            const SizedBox(height: 6),
            Text(
              _pdfError ?? 'Could not save the PDF. The scanned image may have been deleted from cache.',
              style: TextStyle(color: Colors.red.shade700, fontSize: 11),
            ),
            const SizedBox(height: 10),
            const Text(
              '💡 Fix: Use the Camera button below to scan again.',
              style: TextStyle(fontSize: 11, color: Colors.black54, fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Go Back & Retry'),
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade700, foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ]),
        ),
      const SizedBox(height: 10),

      if (_pdf != null) _driveSection(),
      const SizedBox(height: 14),

      if (_pdf != null)
        SizedBox(width: double.infinity, height: 52,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.share),
            label: const Text('Share PDF', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            onPressed: _share,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor, foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          )),
      const SizedBox(height: 24),
    ]));
  }

  // ── Edit / Adjust Panel ───────────────────────────────────────────────────
  Widget _editPanel() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(15), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withAlpha(20),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(children: [
              Icon(Icons.tune, size: 18, color: AppTheme.primaryColor),
              const SizedBox(width: 8),
              Text('Edit Page ${_page + 1} of ${_editedPaths.length}',
                  style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor, fontSize: 13)),
            ]),
          ),

          // ── Quick actions row ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: Row(children: [
              _editBtn(Icons.rotate_left,  'Rotate L',  Colors.indigo,  () => _rotatePage(-90)),
              const SizedBox(width: 8),
              _editBtn(Icons.rotate_right, 'Rotate R',  Colors.indigo,  () => _rotatePage(90)),
              const SizedBox(width: 8),
              _editBtn(Icons.delete_outline, 'Delete',  Colors.red,     _deletePage),
              const SizedBox(width: 8),
              _editBtn(Icons.add_photo_alternate, 'Add Page', Colors.teal, _addPageFromGallery),
            ]),
          ),

          const Divider(height: 20, indent: 12, endIndent: 12),

          // ── Brightness slider ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              const Icon(Icons.brightness_6, size: 18, color: Colors.orange),
              const SizedBox(width: 8),
              const Text('Brightness', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const Spacer(),
              Text(_brightness.toStringAsFixed(0),
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
            ]),
          ),
          Slider(
            value: _brightness,
            min: -100, max: 100,
            activeColor: Colors.orange,
            onChanged: (v) => setState(() => _brightness = v),
          ),

          // ── Contrast slider ──────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              const Icon(Icons.contrast, size: 18, color: Colors.purple),
              const SizedBox(width: 8),
              const Text('Contrast', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              const Spacer(),
              Text(_contrast.toStringAsFixed(0),
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
            ]),
          ),
          Slider(
            value: _contrast,
            min: -100, max: 100,
            activeColor: Colors.purple,
            onChanged: (v) => setState(() => _contrast = v),
          ),

          // ── Apply adjustments button ─────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.check, size: 18),
                label: const Text('Apply Adjustments'),
                onPressed: (_brightness == 0 && _contrast == 0) ? null : _applyAdjustments,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purple,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade200,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _editBtn(IconData icon, String label, Color color, VoidCallback onTap) =>
      Expanded(child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: color.withAlpha(18),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withAlpha(60)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600)),
          ]),
        ),
      ));

  Widget _imgCard() {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(18), blurRadius: 12, offset: const Offset(0,4))]),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: _isPdfSource
            // ── PDF from history: show icon banner ──
            ? Container(
                height: 180,
                color: Colors.indigo.shade50,
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.picture_as_pdf, size: 64, color: Colors.indigo.shade400),
                  const SizedBox(height: 12),
                  Text(
                    _editedPaths.first.split('/').last,
                    style: TextStyle(fontSize: 12, color: Colors.indigo.shade600,
                        fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ]),
              )
            // ── Fresh scan: pageable image preview ──
            : Column(children: [
                if (_editedPaths.length > 1)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: const BoxDecoration(color: AppTheme.primaryColor,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      IconButton(icon: const Icon(Icons.chevron_left, color: Colors.white),
                          padding: EdgeInsets.zero,
                          onPressed: _page > 0 ? () => setState(() => _page--) : null),
                      Text('Page ${_page+1} / ${_editedPaths.length}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      IconButton(icon: const Icon(Icons.chevron_right, color: Colors.white),
                          padding: EdgeInsets.zero,
                          onPressed: _page < _editedPaths.length-1
                              ? () => setState(() => _page++) : null),
                    ]),
                  ),
                // Tappable image → full-screen viewer
                GestureDetector(
                  onTap: _openFullScreen,
                  child: Stack(children: [
                    Image.file(
                      File(_editedPaths[_page]),
                      fit: BoxFit.contain, width: double.infinity, gaplessPlayback: true,
                      frameBuilder: (_, child, frame, __) =>
                          frame == null
                              ? const Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator())
                              : child,
                      errorBuilder: (_, __, ___) => Container(height: 180, color: Colors.grey.shade100,
                        child: const Center(child: Icon(Icons.image_not_supported, size: 44, color: Colors.grey))),
                    ),
                    // Tap hint overlay
                    Positioned(
                      bottom: 8, right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.fullscreen, color: Colors.white, size: 14),
                          SizedBox(width: 4),
                          Text('Tap to view', style: TextStyle(color: Colors.white, fontSize: 10)),
                        ]),
                      ),
                    ),
                  ]),
                ),
              ]),
      ),
    );
  }

  // ── Drive Section: idle / uploading / done / failed ─────────────────────
  Widget _driveSection() {
    switch (_driveState) {

      // ── IDLE: show "Save to Drive" button ──────────────────────────────
      case _DriveState.idle:
        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF4285F4).withAlpha(80)),
            boxShadow: [BoxShadow(color: Colors.blue.withAlpha(18), blurRadius: 10, offset: const Offset(0,4))],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4285F4).withAlpha(20),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.cloud_upload_outlined, color: Color(0xFF4285F4), size: 22),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Save to Google Drive', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    Text('Backup your PDF to Drive', style: TextStyle(fontSize: 11, color: Colors.grey)),
                  ]),
                ),
              ]),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity, height: 48,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.cloud_upload, size: 20),
                  label: const Text('Save to Drive ☁', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  onPressed: _saveToDrive,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4285F4),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 2,
                  ),
                ),
              ),
            ]),
          ),
        );

      // ── UPLOADING: show progress ────────────────────────────────────────
      case _DriveState.uploading:
        return Container(
          width: double.infinity, padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.blue.shade200),
          ),
          child: Column(children: [
            Row(children: [
              const SizedBox(width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF4285F4))),
              const SizedBox(width: 12),
              const Expanded(
                child: Text('Uploading to Google Drive…',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF4285F4))),
              ),
              Text('${(_uploadProgress * 100).toInt()}%',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF4285F4))),
            ]),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: _uploadProgress > 0 ? _uploadProgress : null,
                backgroundColor: Colors.blue.shade100,
                color: const Color(0xFF4285F4),
                minHeight: 8,
              ),
            ),
            if (_retryCount > 0)
              Padding(padding: const EdgeInsets.only(top: 8),
                child: Text('Retry attempt $_retryCount / $_maxRetries',
                    style: TextStyle(fontSize: 11, color: Colors.orange.shade700))),
          ]),
        );

      // ── DONE: show green success card with link ─────────────────────────
      case _DriveState.done:
        return GestureDetector(
          onTap: _link != null ? _showShareLinkModal : null,
          child: Container(
            width: double.infinity, padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Colors.green.shade800, Colors.green.shade500]),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.green.withAlpha(60), blurRadius: 12, offset: const Offset(0,4))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.cloud_done, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Saved to Drive in "${_targetFolderName ?? "Avichi Scans"}" ✅',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ]),
              if (_link != null) ...[
                const SizedBox(height: 10),
                Container(padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.white.withAlpha(35), borderRadius: BorderRadius.circular(10)),
                  child: Row(children: [
                    const Icon(Icons.link, color: Colors.white, size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_link!, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 12,
                            decoration: TextDecoration.underline, decorationColor: Colors.white70))),
                  ]),
                ),
                const SizedBox(height: 10),
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  _miniBtn(Icons.copy, 'Copy', () => _copyLink()),
                  const SizedBox(width: 8),
                  _miniBtn(Icons.share, 'Share', () => Share.share(_link!, subject: _name)),
                  const SizedBox(width: 8),
                  _miniBtn(Icons.open_in_browser, 'Open', () =>
                      launchUrl(Uri.parse(_link!), mode: LaunchMode.externalApplication)),
                ]),
              ],
            ]),
          ),
        );

      // ── FAILED: show retry card ─────────────────────────────────────────
      case _DriveState.failed:
        return Container(
          width: double.infinity, padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.orange.shade200)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.cloud_off, color: Colors.orange.shade700),
              const SizedBox(width: 8),
              Text('Drive Upload Failed', style: TextStyle(fontWeight: FontWeight.bold,
                  color: Colors.orange.shade800, fontSize: 14)),
            ]),
            const SizedBox(height: 6),
            Text('Tap below to sign in with Google and retry.',
                style: TextStyle(color: Colors.orange.shade700, fontSize: 12)),
            const SizedBox(height: 10),
            SizedBox(width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Sign in & Retry'),
                onPressed: () {
                  setState(() { _driveState = _DriveState.idle; });
                  _saveToDrive();
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4285F4), foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              )),
          ]),
        );
    }
  }

  Widget _miniBtn(IconData icon, String label, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: Colors.green.shade800),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(color: Colors.green.shade800, fontWeight: FontWeight.bold, fontSize: 11)),
      ]),
    ),
  );

  /// PDF saved chip with Rename button
  Widget _savedChip() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12)),
    child: Row(children: [
      const Icon(Icons.check_circle, color: Colors.green, size: 26),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('PDF Saved ✅',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 13)),
        const SizedBox(height: 2),
        Text(_pdf!.path.split('/').last,
            style: TextStyle(color: Colors.grey.shade700, fontSize: 11),
            maxLines: 2, overflow: TextOverflow.ellipsis),
      ])),
      // ── Rename button ─────────────────────────────────────────────────
      GestureDetector(
        onTap: _renameDialog,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withAlpha(20),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.primaryColor.withAlpha(80)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.drive_file_rename_outline, size: 15, color: AppTheme.primaryColor),
            const SizedBox(width: 4),
            Text('Rename', style: TextStyle(
                fontSize: 11, color: AppTheme.primaryColor, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    ]),
  );

  Widget _chip({required IconData icon, required Color color, required String title,
      required String sub, required Color bg}) =>
    Container(width: double.infinity, padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        Icon(icon, color: color, size: 26),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 13)),
          const SizedBox(height: 2),
          Text(sub, style: TextStyle(color: Colors.grey.shade700, fontSize: 11),
              maxLines: 2, overflow: TextOverflow.ellipsis),
        ])),
      ]),
    );

  void _share() { if (_pdf != null) Share.shareXFiles([XFile(_pdf!.path)], text: 'Scanned by Avichi Scans'); }
}

// ── Full-screen image viewer ──────────────────────────────────────────────────
class _FullScreenViewer extends StatefulWidget {
  final List<String> paths;
  final int initialPage;
  const _FullScreenViewer({required this.paths, required this.initialPage});
  @override
  State<_FullScreenViewer> createState() => _FullScreenViewerState();
}

class _FullScreenViewerState extends State<_FullScreenViewer> {
  late int _current;
  late final PageController _ctrl;

  @override
  void initState() {
    super.initState();
    _current = widget.initialPage;
    _ctrl = PageController(initialPage: widget.initialPage);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('Page ${_current + 1} / ${widget.paths.length}',
            style: const TextStyle(fontSize: 14)),
      ),
      body: PageView.builder(
        controller: _ctrl,
        itemCount: widget.paths.length,
        onPageChanged: (i) => setState(() => _current = i),
        itemBuilder: (_, i) => InteractiveViewer(
          minScale: 0.5, maxScale: 5.0,
          child: Center(
            child: Image.file(
              File(widget.paths[i]),
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported,
                  size: 64, color: Colors.white54),
            ),
          ),
        ),
      ),
    );
  }
}
