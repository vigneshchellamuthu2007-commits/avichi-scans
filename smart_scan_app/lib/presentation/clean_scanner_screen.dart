import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:smart_scan_app/features/drive_integration/drive_service.dart';
import 'package:smart_scan_app/features/storage/scan_history_service.dart';

/// Clean, simple document scanner.
/// Camera → Preview → Save as PDF with auto Drive upload.
class CleanScannerScreen extends StatefulWidget {
  const CleanScannerScreen({Key? key}) : super(key: key);
  @override
  State<CleanScannerScreen> createState() => _CleanScannerScreenState();
}

enum _State { idle, previewing, generatingPdf, done, error }

class _CleanScannerScreenState extends State<CleanScannerScreen> {
  final _picker  = ImagePicker();
  final _drive   = DriveService();
  final _history = ScanHistoryService();

  File?    _imageFile;
  File?    _pdfFile;
  String?  _driveLink;
  _State   _uiState = _State.idle;
  String   _statusMsg = '';

  // ─────────────────────────────────── camera ───────────────────────────
  Future<void> _pickFromCamera() async {
    final XFile? x = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 92,
      preferredCameraDevice: CameraDevice.rear,
    );
    if (x == null) return;
    _setImage(File(x.path));
  }

  // ─────────────────────────────────── gallery ──────────────────────────
  Future<void> _pickFromGallery() async {
    final XFile? x = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 92);
    if (x == null) return;
    _setImage(File(x.path));
  }

  void _setImage(File f) => setState(() {
    _imageFile = f;
    _pdfFile   = null;
    _uiState   = _State.previewing;
    _statusMsg = 'Image ready. Tap "Save as PDF" to convert.';
  });

  // ─────────────────────────────────── PDF ──────────────────────────────
  Future<void> _saveAsPdf() async {
    if (_imageFile == null) return;
    setState(() { _uiState = _State.generatingPdf; _statusMsg = 'Generating PDF…'; });

    try {
      // Read raw bytes from the gallery image
      final Uint8List rawBytes = await _imageFile!.readAsBytes();

      // ── Decode + re-encode as JPEG so pw.MemoryImage always works ──
      // Gallery images may be HEIC, WebP, or other formats the pdf package
      // cannot identify. The `image` package handles all of them.
      final decoded = img.decodeImage(rawBytes);
      if (decoded == null) throw Exception('Cannot decode image file.');
      final Uint8List jpegBytes = Uint8List.fromList(img.encodeJpg(decoded, quality: 90));

      final pdf = pw.Document();
      pdf.addPage(pw.Page(
        margin: const pw.EdgeInsets.all(0),
        build: (_) => pw.Image(pw.MemoryImage(jpegBytes), fit: pw.BoxFit.contain),
      ));

      final dir = await getApplicationDocumentsDirectory();
      final ts  = DateTime.now();
      final name = 'Avichi_Scan_${ts.year}-${ts.month.toString().padLeft(2,'0')}-${ts.day.toString().padLeft(2,'0')}'
                   '_${ts.hour.toString().padLeft(2,'0')}-${ts.minute.toString().padLeft(2,'0')}.pdf';
      final dest = File('${dir.path}/$name');
      await dest.writeAsBytes(await pdf.save());
      _pdfFile = dest;

      // Save to history
      final record = ScanRecord(
        filePath: dest.path, scannedAt: ts,
        name: name.replaceAll('.pdf', ''), isPdf: true);
      await _history.addRecord(record);

      if (mounted) {
        setState(() { _uiState = _State.done; _statusMsg = '✅ PDF saved: $name'; });
      }
      // Auto-upload to Drive in background
      _autoUploadToDrive(record);
    } catch (e) {
      if (mounted) setState(() { _uiState = _State.error; _statusMsg = 'PDF failed: $e'; });
    }
  }

  Future<void> _autoUploadToDrive(ScanRecord record) async {
    if (_pdfFile == null) return;
    try {
      final link = await _drive.uploadFileToDrive(_pdfFile!);
      if (link != null) {
        await _history.updateDriveLink(record, link);
        if (mounted) {
          setState(() => _driveLink = link);
          _showSnack('✅ Saved to Google Drive!', Colors.green);
        }
      }
    } catch (e) {
      debugPrint('CleanScanner drive upload error: $e');
    }
  }

  void _reset() => setState(() {
    _imageFile = _pdfFile = null;
    _driveLink = null;
    _uiState   = _State.idle;
    _statusMsg = '';
  });

  Future<void> _share() async {
    if (_pdfFile == null) return;
    await Share.shareXFiles([XFile(_pdfFile!.path)], text: 'Scanned Document');
  }

  Future<void> _saveImageToGallery() async {
    if (_imageFile == null) return;
    try {
      if (!await Gal.hasAccess(toAlbum: true)) await Gal.requestAccess(toAlbum: true);
      await Gal.putImage(_imageFile!.path, album: 'Avichi Scans');
      _showSnack('✅ Image saved to Gallery!', Colors.green);
    } catch (e) {
      _showSnack('Gallery save failed: $e', Colors.red);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  // ─────────────────────────────────── UI ───────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      appBar: AppBar(
        title: const Text('Avichi Scans'),
        backgroundColor: const Color(0xFF2C2B81),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_imageFile != null)
            IconButton(icon: const Icon(Icons.refresh), tooltip: 'New scan', onPressed: _reset),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ── Image preview / placeholder ──
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: _imageFile != null ? _preview() : _placeholder(),
                ),
              ),
            ),

            // ── Status banner ──
            if (_statusMsg.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: _statusColor().withAlpha(20),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _statusColor().withAlpha(80)),
                ),
                child: Row(children: [
                  Icon(_statusIcon(), color: _statusColor(), size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_statusMsg,
                      style: TextStyle(color: _statusColor(), fontSize: 13, fontWeight: FontWeight.w500))),
                ]),
              ),

            const SizedBox(height: 12),

            // ── Action buttons ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: _buildButtons(),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Image preview ─────────────────────────────────────────────────────
  Widget _preview() {
    return Container(
      key: const ValueKey('img'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(25), blurRadius: 14, offset: const Offset(0, 5))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.file(
          _imageFile!,
          fit: BoxFit.contain,
          width: double.infinity,
          // frame builder prevents black flash
          frameBuilder: (_, child, frame, __) =>
              frame == null ? const Center(child: CircularProgressIndicator()) : child,
          errorBuilder: (_, err, __) => Center(
            child: Text('Cannot load image\n$err', textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red, fontSize: 12)),
          ),
        ),
      ),
    );
  }

  // ─── Placeholder ────────────────────────────────────────────────────────
  Widget _placeholder() {
    return Container(
      key: const ValueKey('ph'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF2C2B81).withAlpha(50), width: 2),
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          width: 100, height: 100,
          decoration: BoxDecoration(color: const Color(0xFF2C2B81).withAlpha(15), shape: BoxShape.circle),
          child: const Icon(Icons.document_scanner, size: 56, color: Color(0xFF2C2B81)),
        ),
        const SizedBox(height: 20),
        const Text('No document selected', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Color(0xFF2C2B81))),
        const SizedBox(height: 8),
        Text('Use Camera or Gallery below', style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
      ]),
    );
  }

  // ─── Buttons ────────────────────────────────────────────────────────────
  Widget _buildButtons() {
    if (_uiState == _State.idle || _uiState == _State.error) {
      // Camera + Gallery
      return Row(children: [
        Expanded(child: _Btn(label: 'Camera',  icon: Icons.camera_alt,     color: const Color(0xFF2C2B81), onTap: _pickFromCamera)),
        const SizedBox(width: 12),
        Expanded(child: _Btn(label: 'Gallery', icon: Icons.photo_library,  color: const Color(0xFF059669), onTap: _pickFromGallery)),
      ]);
    }

    if (_uiState == _State.previewing) {
      return Column(children: [
        Row(children: [
          Expanded(child: _Btn(label: 'Camera',  icon: Icons.camera_alt,    color: const Color(0xFF2C2B81), onTap: _pickFromCamera)),
          const SizedBox(width: 8),
          Expanded(child: _Btn(label: 'Gallery', icon: Icons.photo_library, color: const Color(0xFF059669), onTap: _pickFromGallery)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: _Btn(label: 'Save Image', icon: Icons.photo_library_outlined, color: Colors.teal, onTap: _saveImageToGallery)),
          const SizedBox(width: 8),
          Expanded(flex: 2, child: _Btn(label: 'Save as PDF', icon: Icons.picture_as_pdf, color: const Color(0xFFD12420), onTap: _saveAsPdf)),
        ]),
      ]);
    }

    if (_uiState == _State.generatingPdf) {
      return _Btn(label: 'Generating PDF…', icon: Icons.hourglass_top, color: Colors.grey, onTap: null, loading: true);
    }

    if (_uiState == _State.done) {
      return Column(children: [
        if (_driveLink != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(children: [
                Icon(Icons.cloud_done, color: Colors.green.shade700, size: 16),
                const SizedBox(width: 6),
                Expanded(child: Text('Saved to Drive',
                    style: TextStyle(color: Colors.green.shade700, fontSize: 12, fontWeight: FontWeight.w600))),
              ]),
            ),
          ),
        _Btn(label: 'Share PDF', icon: Icons.share, color: const Color(0xFF2C2B81), onTap: _share),
        const SizedBox(height: 10),
        _Btn(label: 'Scan Another', icon: Icons.camera_alt, color: const Color(0xFF059669), onTap: _reset),
      ]);
    }

    return const SizedBox.shrink();
  }

  Color _statusColor() {
    switch (_uiState) {
      case _State.previewing:     return const Color(0xFF2C2B81);
      case _State.generatingPdf: return Colors.orange;
      case _State.done:           return const Color(0xFF059669);
      case _State.error:          return Colors.red;
      default:                    return Colors.grey;
    }
  }

  IconData _statusIcon() {
    switch (_uiState) {
      case _State.previewing:     return Icons.check_circle_outline;
      case _State.generatingPdf: return Icons.hourglass_top;
      case _State.done:           return Icons.check_circle;
      case _State.error:          return Icons.error_outline;
      default:                    return Icons.info_outline;
    }
  }
}

// ── Reusable button ─────────────────────────────────────────────────────────
class _Btn extends StatelessWidget {
  final String   label;
  final IconData icon;
  final Color    color;
  final VoidCallback? onTap;
  final bool     loading;
  const _Btn({required this.label, required this.icon, required this.color, required this.onTap, this.loading = false});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 52,
    child: ElevatedButton.icon(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: onTap != null ? color : Colors.grey.shade400,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: onTap != null ? 3 : 0,
      ),
      icon: loading
          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
          : Icon(icon, size: 20),
      label: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
    ),
  );
}
