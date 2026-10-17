import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:smart_scan_app/core/theme/app_theme.dart';
import 'package:smart_scan_app/features/drive_integration/drive_service.dart';
import 'package:smart_scan_app/features/scan/scan_service.dart';
import 'package:smart_scan_app/features/storage/image_processing_service.dart';
import 'package:smart_scan_app/features/storage/scan_history_service.dart';
import 'package:smart_scan_app/features/storage/storage_service.dart';
import 'package:smart_scan_app/presentation/widgets/custom_button.dart';

class PreviewScreen extends StatefulWidget {
  final List<String> imagePaths;

  const PreviewScreen({Key? key, required this.imagePaths}) : super(key: key);

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  final StorageService _storageService = StorageService();
  final DriveService _driveService = DriveService();
  final ScanService _scanService = ScanService();
  final ScanHistoryService _historyService = ScanHistoryService();
  final ImageProcessingService _imgProcessor = ImageProcessingService();

  late List<String> _allImagePaths;       // Raw captured paths
  late List<String> _displayImagePaths;   // Processed paths for display
  bool _isProcessing = false;
  bool _isApplyingFilter = false;
  File? _savedFile;
  bool _isPdf = true;
  String? _driveLink;
  String _fileName = 'Scan';
  ScanFilter _selectedFilter = ScanFilter.blackWhite; // Default: B&W

  @override
  void initState() {
    super.initState();
    _allImagePaths = List.from(widget.imagePaths);
    _displayImagePaths = List.from(widget.imagePaths);
    // Auto-apply B&W on open — use _forceApplyFilter to bypass same-filter guard
    Future.microtask(() => _forceApplyFilter(ScanFilter.blackWhite));
  }

  /// Applies the selected filter (skip if already selected).
  Future<void> _applyFilter(ScanFilter filter) async {
    if (filter == _selectedFilter) return;
    await _forceApplyFilter(filter);
  }

  /// Applies filter regardless of current selection (used for init).
  Future<void> _forceApplyFilter(ScanFilter filter) async {
    setState(() {
      _selectedFilter = filter;
      _isApplyingFilter = true;
      _savedFile = null;
    });
    try {
      final processed = await _imgProcessor.processImages(_allImagePaths, filter);
      if (mounted) setState(() => _displayImagePaths = processed);
    } finally {
      if (mounted) setState(() => _isApplyingFilter = false);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade600 : Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ──────────────────────── RENAME ────────────────────────
  Future<void> _renameFile() async {
    final controller = TextEditingController(text: _fileName);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Rename Document'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Enter file name',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            prefixIcon: const Icon(Icons.edit),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (newName != null && newName.isNotEmpty) {
      setState(() {
        _fileName = newName;
        _savedFile = null; // Reset so it re-generates with the new name
      });
      _showSnackBar('Renamed to "$_fileName"');
    }
  }

  // ──────────────────── CONTINUE SCANNING ─────────────────
  Future<void> _continueScan() async {
    final newPages = await _scanService.scanDocument();
    if (newPages != null && newPages.isNotEmpty) {
      final processed = await _imgProcessor.processImages(newPages, _selectedFilter);
      setState(() {
        _allImagePaths.addAll(newPages);
        _displayImagePaths.addAll(processed);
        _savedFile = null;
      });
      _showSnackBar('Added ${newPages.length} page(s). Total: ${_allImagePaths.length}');
    }
  }

  // ──────────────────── TEXT MARKUP ────────────────────────
  void _openTextMarkup(int index) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _TextMarkupScreen(
          imagePath: _displayImagePaths[index],
          onSaved: (newPath) {
            setState(() {
              _displayImagePaths[index] = newPath;
              _savedFile = null;
            });
          },
        ),
      ),
    );
  }

  // ──────────────────── SAVE ──────────────────────────────
  Future<void> _processAndSave() async {
    if (_savedFile != null) return;

    setState(() => _isProcessing = true);
    try {
      // Diagnose before saving: log each image path + existence
      debugPrint('PreviewScreen: saving ${_displayImagePaths.length} image(s)...');
      for (int i = 0; i < _displayImagePaths.length; i++) {
        final p = _displayImagePaths[i];
        final exists = File(p).existsSync();
        debugPrint('  [$i] $p  →  exists=$exists');
      }

      // Save the PROCESSED (filtered) images, not the raw captures
      if (_isPdf) {
        _savedFile = await _storageService.createAndSavePDF(
          _displayImagePaths,
          customName: _fileName,
        );
      } else {
        _savedFile = await _storageService.saveImageLocally(
          _displayImagePaths.first,
          customName: _fileName,
        );
      }
      if (_savedFile != null) {
        // ── Auto-record in history ──
        await _historyService.addRecord(ScanRecord(
          filePath: _savedFile!.path,
          scannedAt: DateTime.now(),
          name: _fileName,
          isPdf: _isPdf,
        ));
        _showSnackBar('Saved! Auto-uploading to Google Drive...');
        // ── Auto-upload to Google Drive ──
        _autoUploadToDrive();
      } else {
        _showSnackBar(
          _displayImagePaths.isEmpty
              ? 'No images to save'
              : 'PDF save failed – scanned images could not be read',
          isError: true,
        );
      }
    } catch (e) {
      debugPrint('PreviewScreen._processAndSave exception: $e');
      _showSnackBar('Save error: $e', isError: true);
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  // ──────────────────── AUTO DRIVE UPLOAD ────────────────
  Future<void> _autoUploadToDrive() async {
    if (_savedFile == null) return;
    setState(() => _isProcessing = true);
    // Retry up to 3 times
    for (int attempt = 1; attempt <= 3; attempt++) {
      try {
        final link = await _driveService.uploadFileToDrive(_savedFile!);
        if (mounted) {
          setState(() => _driveLink = link);
          if (link != null) _showSnackBar('✅ Uploaded to Google Drive!');
          else _showSnackBar('Drive upload skipped (sign-in needed)');
        }
        break; // success
      } catch (e) {
        if (attempt == 3) {
          if (mounted) _showSnackBar('Drive upload failed after 3 attempts', isError: true);
        } else {
          await Future.delayed(const Duration(seconds: 2));
        }
      }
    }
    if (mounted) setState(() => _isProcessing = false);
  }

  // ──────────────────── SHARE ─────────────────────────────────
  Future<void> _shareFile() async {
    await _processAndSave();
    if (_savedFile == null) return;
    try {
      await Share.shareXFiles([XFile(_savedFile!.path)], text: 'Scanned Document');
    } catch (e) {
      _showSnackBar('Failed to share', isError: true);
    }
  }

  // ──────────────────── DRIVE UPLOAD ──────────────────────
  Future<void> _uploadToDrive() async {
    await _processAndSave();
    if (_savedFile == null) return;

    setState(() => _isProcessing = true);
    try {
      final link = await _driveService.uploadFileToDrive(_savedFile!);
      if (link != null) {
        setState(() => _driveLink = link);
        _showSnackBar('Uploaded to Google Drive!');
      } else {
        _showSnackBar('Upload failed or cancelled', isError: true);
      }
    } catch (e) {
      _showSnackBar('No internet or Drive error', isError: true);
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  // ──────────────────── DELETE PAGE ───────────────────────
  void _deletePage(int index) {
    if (_allImagePaths.length <= 1) {
      _showSnackBar('Cannot delete the last page', isError: true);
      return;
    }
    setState(() {
      _allImagePaths.removeAt(index);
      _displayImagePaths.removeAt(index);
      _savedFile = null;
    });
    _showSnackBar('Page removed. ${_allImagePaths.length} page(s) left.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_fileName),
        actions: [
          // Rename button
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Rename',
            onPressed: _renameFile,
          ),
          // Toggle PDF/Image
          IconButton(
            icon: Icon(_isPdf ? Icons.picture_as_pdf : Icons.image),
            tooltip: _isPdf ? 'Save as PDF' : 'Save as Image',
            onPressed: () {
              setState(() {
                _isPdf = !_isPdf;
                _savedFile = null;
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Page counter + Add Pages ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: AppTheme.primaryColor.withAlpha(25),
            child: Row(
              children: [
                Icon(Icons.pages, size: 18, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                Text(
                  '${_allImagePaths.length} page(s)',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: _continueScan,
                  icon: const Icon(Icons.add_a_photo, size: 18),
                  label: const Text('Add Pages'),
                ),
              ],
            ),
          ),

          // ── Filter selector bar ──
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 8, bottom: 6),
                  child: Text('Scan Filter',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondaryColor,
                          letterSpacing: 0.5)),
                ),
                Row(
                  children: [
                    _FilterChip(
                      label: 'Original',
                      icon: Icons.image_outlined,
                      color: Colors.grey.shade700,
                      isSelected: _selectedFilter == ScanFilter.original,
                      isLoading: false,
                      onTap: () => _applyFilter(ScanFilter.original),
                    ),
                    _FilterChip(
                      label: 'Grayscale',
                      icon: Icons.filter_b_and_w,
                      color: Colors.blueGrey.shade600,
                      isSelected: _selectedFilter == ScanFilter.grayscale,
                      isLoading: _isApplyingFilter && _selectedFilter == ScanFilter.grayscale,
                      onTap: () => _applyFilter(ScanFilter.grayscale),
                    ),
                    _FilterChip(
                      label: 'B&W',
                      icon: Icons.contrast,
                      color: Colors.black87,
                      isSelected: _selectedFilter == ScanFilter.blackWhite,
                      isLoading: _isApplyingFilter && _selectedFilter == ScanFilter.blackWhite,
                      onTap: () => _applyFilter(ScanFilter.blackWhite),
                    ),
                    _FilterChip(
                      label: 'Enhanced',
                      icon: Icons.auto_fix_high,
                      color: Colors.deepPurple,
                      isSelected: _selectedFilter == ScanFilter.enhanced,
                      isLoading: _isApplyingFilter && _selectedFilter == ScanFilter.enhanced,
                      onTap: () => _applyFilter(ScanFilter.enhanced),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ── Image list ──
          Expanded(
            child: _isApplyingFilter
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text('Applying filter...',
                            style: TextStyle(color: AppTheme.textSecondaryColor))
                      ],
                    ),
                  )
                : _displayImagePaths.isEmpty
                    ? const Center(child: Text('No images scanned'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _displayImagePaths.length,
                        itemBuilder: (context, index) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(20),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(
                                File(_displayImagePaths[index]),
                                fit: BoxFit.contain,
                                width: double.infinity,
                              ),
                            ),
                            // Page number badge
                            Positioned(
                              top: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryColor,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'Page ${index + 1}',
                                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                            // Action buttons on each page
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Row(
                                children: [
                                  // Text markup button
                                  _pageActionButton(
                                    icon: Icons.text_fields,
                                    color: Colors.orange.shade600,
                                    tooltip: 'Add Text',
                                    onTap: () => _openTextMarkup(index),
                                  ),
                                  const SizedBox(width: 6),
                                  // Delete page button
                                  _pageActionButton(
                                    icon: Icons.delete_outline,
                                    color: Colors.red.shade600,
                                    tooltip: 'Remove Page',
                                    onTap: () => _deletePage(index),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),

          // ── Drive link display ──
          if (_driveLink != null)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.green.shade700, Colors.green.shade500],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.withAlpha(80),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.cloud_done, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'Uploaded to Google Drive',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const Spacer(),
                      // Copy link button
                      GestureDetector(
                        onTap: () async {
                          if (_driveLink != null) {
                            await Clipboard.setData(ClipboardData(text: _driveLink!));
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: const Text('✅ Link copied to clipboard!'),
                                  backgroundColor: Colors.green.shade800,
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  duration: const Duration(seconds: 1),
                                ),
                              );
                            }
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(50),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.copy, color: Colors.white, size: 14),
                              SizedBox(width: 4),
                              Text('Copy', style: TextStyle(color: Colors.white, fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(30),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.link, color: Colors.white70, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _driveLink ?? '',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              decoration: TextDecoration.underline,
                              decorationColor: Colors.white70,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // ── Bottom action bar ──
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.cardColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(13),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                )
              ],
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: CustomButton(
                        text: 'Save',
                        icon: Icons.save,
                        color: Colors.grey.shade700,
                        isLoading: _isProcessing && _savedFile == null,
                        onPressed: _processAndSave,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CustomButton(
                        text: 'Share',
                        icon: Icons.share,
                        onPressed: _isProcessing ? () {} : _shareFile,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                CustomButton(
                  text: 'Upload to Google Drive',
                  icon: Icons.cloud_upload,
                  color: Colors.green.shade600,
                  isLoading: _isProcessing && _savedFile != null && _driveLink == null,
                  onPressed: _uploadToDrive,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pageActionButton({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white.withAlpha(220),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Tooltip(
          message: tooltip,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(icon, size: 20, color: color),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// FILTER CHIP WIDGET
// ═══════════════════════════════════════════════════════════
class _FilterChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final bool isLoading;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: isLoading ? null : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? color : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? color : Colors.grey.shade300,
            ),
            boxShadow: isSelected
                ? [BoxShadow(color: color.withAlpha(60), blurRadius: 6, offset: const Offset(0, 2))]
                : [],
          ),
          child: isLoading
              ? const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)))
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 18, color: isSelected ? Colors.white : color),
                    const SizedBox(height: 3),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white : color,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// TEXT MARKUP SCREEN — Add text annotations on scanned pages
// ═══════════════════════════════════════════════════════════
class _TextMarkupScreen extends StatefulWidget {
  final String imagePath;
  final ValueChanged<String> onSaved;

  const _TextMarkupScreen({required this.imagePath, required this.onSaved});

  @override
  State<_TextMarkupScreen> createState() => _TextMarkupScreenState();
}

class _TextAnnotation {
  Offset position;
  String text;
  double fontSize;
  Color color;

  _TextAnnotation({
    required this.position,
    required this.text,
    this.fontSize = 20,
    this.color = Colors.red,
  });
}

class _TextMarkupScreenState extends State<_TextMarkupScreen> {
  final List<_TextAnnotation> _annotations = [];
  bool _isSaving = false;

  final List<Color> _colorOptions = [
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.black,
    Colors.white,
    Colors.orange,
  ];
  Color _selectedColor = Colors.red;
  double _selectedFontSize = 20;

  void _addTextAtPosition(TapDownDetails details) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Add Text'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Enter text...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            // Font size slider
            Row(
              children: [
                const Text('Size: '),
                Expanded(
                  child: StatefulBuilder(
                    builder: (context, setSliderState) {
                      return Slider(
                        value: _selectedFontSize,
                        min: 12,
                        max: 60,
                        onChanged: (v) {
                          setSliderState(() => _selectedFontSize = v);
                        },
                      );
                    },
                  ),
                ),
                Text('${_selectedFontSize.toInt()}'),
              ],
            ),
            // Color picker
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: _colorOptions.map((c) {
                return GestureDetector(
                  onTap: () => setState(() => _selectedColor = c),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _selectedColor == c ? AppTheme.primaryColor : Colors.grey.shade300,
                        width: _selectedColor == c ? 3 : 1,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      setState(() {
        _annotations.add(_TextAnnotation(
          position: details.localPosition,
          text: result,
          fontSize: _selectedFontSize,
          color: _selectedColor,
        ));
      });
    }
  }

  Future<void> _saveAnnotatedImage() async {
    setState(() => _isSaving = true);

    try {
      // Load the original image
      final originalFile = File(widget.imagePath);
      final bytes = await originalFile.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final image = frame.image;

      // Create a picture recorder to draw text on the image
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      // Draw the original image
      canvas.drawImage(image, Offset.zero, Paint());

      // Draw all text annotations
      for (final annotation in _annotations) {
        final textPainter = TextPainter(
          text: TextSpan(
            text: annotation.text,
            style: TextStyle(
              color: annotation.color,
              fontSize: annotation.fontSize * (image.width / 400), // Scale to image size
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: TextDirection.ltr,
        );
        textPainter.layout();

        // Scale position from preview size to actual image size
        final scaleX = image.width / 400; // approximate preview width
        final scaleY = image.height / 600; // approximate preview height
        final scaledOffset = Offset(
          annotation.position.dx * scaleX,
          annotation.position.dy * scaleY,
        );

        textPainter.paint(canvas, scaledOffset);
      }

      // Convert to image
      final picture = recorder.endRecording();
      final annotatedImage = await picture.toImage(image.width, image.height);
      final byteData = await annotatedImage.toByteData(format: ui.ImageByteFormat.png);

      if (byteData != null) {
        // Overwrite the original scanned image with the annotated version
        final newFile = await originalFile.writeAsBytes(byteData.buffer.asUint8List());
        widget.onSaved(newFile.path);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Text markup saved!'),
              backgroundColor: Colors.green.shade600,
              behavior: SnackBarBehavior.floating,
            ),
          );
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving markup: $e'),
            backgroundColor: Colors.red.shade600,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Text Markup'),
        actions: [
          if (_annotations.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.undo),
              tooltip: 'Undo last',
              onPressed: () => setState(() => _annotations.removeLast()),
            ),
          IconButton(
            icon: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Icon(Icons.check),
            tooltip: 'Save markup',
            onPressed: _annotations.isEmpty || _isSaving ? null : _saveAnnotatedImage,
          ),
        ],
      ),
      body: Column(
        children: [
          // Instructions
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.orange.withAlpha(30),
            child: Row(
              children: [
                Icon(Icons.touch_app, color: Colors.orange.shade700, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Tap anywhere on the image to add text',
                  style: TextStyle(color: Colors.orange.shade700, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          // Image with annotations
          Expanded(
            child: GestureDetector(
              onTapDown: _addTextAtPosition,
              child: Stack(
                children: [
                  Center(
                    child: Image.file(
                      File(widget.imagePath),
                      fit: BoxFit.contain,
                    ),
                  ),
                  // Render annotations as overlays
                  ..._annotations.map((a) {
                    return Positioned(
                      left: a.position.dx - 10,
                      top: a.position.dy - 10,
                      child: GestureDetector(
                        onPanUpdate: (d) {
                          setState(() {
                            a.position += d.delta;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(180),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: a.color.withAlpha(100)),
                          ),
                          child: Text(
                            a.text,
                            style: TextStyle(
                              color: a.color,
                              fontSize: a.fontSize,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          // Annotation count
          if (_annotations.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                '${_annotations.length} annotation(s) — Drag to reposition',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }
}
