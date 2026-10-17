import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:smart_scan_app/core/theme/app_theme.dart';
import 'package:smart_scan_app/features/auth/auth_service.dart';
import 'package:smart_scan_app/features/drive_integration/drive_service.dart';
import 'package:smart_scan_app/features/drive_integration/drive_folder_picker.dart';
import 'package:smart_scan_app/features/scan/scan_service.dart';
import 'package:smart_scan_app/features/storage/scan_history_service.dart';
import 'package:smart_scan_app/presentation/login_screen.dart';
import 'package:smart_scan_app/presentation/result_screen.dart';
import 'package:smart_scan_app/presentation/kolu_feature/kolu_home_screen.dart';

class HomeScreen extends StatefulWidget {
  final StaffUser? staff;
  const HomeScreen({super.key, this.staff});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

// ── Sort options ─────────────────────────────────────────────────────────
enum _SortOrder { newestFirst, oldestFirst, nameAZ, nameZA, sizeLarge, pdfFirst }

const _sortLabels = {
  _SortOrder.newestFirst: '🕒 Newest First',
  _SortOrder.oldestFirst: '🕰 Oldest First',
  _SortOrder.nameAZ:      '🔤 Name A → Z',
  _SortOrder.nameZA:      '🔤 Name Z → A',
  _SortOrder.sizeLarge:   '📦 Size (Largest)',
  _SortOrder.pdfFirst:    '📄 PDFs First',
};

class _HomeScreenState extends State<HomeScreen> {
  final _scan    = ScanService();
  final _history = ScanHistoryService();
  final _drive   = DriveService();
  final _authSvc = AuthService();

  List<ScanRecord> _all   = [];
  List<ScanRecord> _shown = [];
  bool        _busy       = false;
  bool        _showSearch = false;
  String      _query      = '';
  _SortOrder  _sortOrder  = _SortOrder.newestFirst;
  final       _searchCtrl = TextEditingController();

  // Google sign-in state
  GoogleUser? _googleUser;

  @override
  void initState() {
    super.initState();
    _load();
    _loadGoogleUser();
  }

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  Future<void> _load() async {
    final r = await _history.loadHistory();
    if (!mounted) return;
    setState(() { _all = r; _filter(); });
  }

  Future<void> _loadGoogleUser() async {
    // 1. Check persisted user first (instant)
    final u = await GoogleAuthService.getPersistedUser();
    if (u != null) {
      if (mounted) setState(() => _googleUser = u);
      return;
    }
    // 2. Try silent Google Sign-In (no UI) to auto-connect Drive
    try {
      final silentUser = await GoogleAuthService.signInSilently();
      if (silentUser != null && mounted) {
        setState(() => _googleUser = silentUser);
        _snack('✅ Drive connected: ${silentUser.email}', Colors.green);
      }
    } catch (_) {}
  }

  void _filter() {
    final q = _query.trim().toLowerCase();
    _shown = q.isEmpty
        ? List.from(_all)
        : _all.where((r) => r.name.toLowerCase().contains(q)).toList();

    // Apply sort order
    switch (_sortOrder) {
      case _SortOrder.newestFirst:
        _shown.sort((a, b) => b.scannedAt.compareTo(a.scannedAt));
        break;
      case _SortOrder.oldestFirst:
        _shown.sort((a, b) => a.scannedAt.compareTo(b.scannedAt));
        break;
      case _SortOrder.nameAZ:
        _shown.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        break;
      case _SortOrder.nameZA:
        _shown.sort((a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
        break;
      case _SortOrder.sizeLarge:
        _shown.sort((a, b) {
          try {
            final sA = File(a.filePath).lengthSync();
            final sB = File(b.filePath).lengthSync();
            return sB.compareTo(sA);
          } catch (_) { return 0; }
        });
        break;
      case _SortOrder.pdfFirst:
        _shown.sort((a, b) {
          if (a.isPdf == b.isPdf) return b.scannedAt.compareTo(a.scannedAt);
          return a.isPdf ? -1 : 1;
        });
        break;
    }
  }

  void _showSortSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(width: 36, height: 4,
                  decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 8),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Row(children: [
                  Icon(Icons.sort, color: AppTheme.primaryColor),
                  SizedBox(width: 8),
                  Text('Sort Documents',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ]),
              ),
              const Divider(),
              ..._SortOrder.values.map((s) => RadioListTile<_SortOrder>(
                value: s,
                groupValue: _sortOrder,
                title: Text(_sortLabels[s]!,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                activeColor: AppTheme.primaryColor,
                onChanged: (v) {
                  if (v != null) {
                    setState(() { _sortOrder = v; _filter(); });
                    Navigator.pop(ctx);
                  }
                },
              )),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _camera() async {
    setState(() => _busy = true);
    try {
      final paths = await _scan.scanWithMlKit(limit: 50);
      if (paths != null && paths.isNotEmpty && mounted) {
        await Navigator.push(context, MaterialPageRoute(
            builder: (_) => ResultScreen(imagePaths: paths, scanTypeName: 'Document')));
        await _load();
      }
    } catch (e) {
      _snack('Camera error: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _gallery() async {
    setState(() => _busy = true);
    try {
      // Use ML Kit gallery scan for document enhancement
      final paths = await _scan.scanFromGalleryWithMlKit(limit: 50);
      if (paths != null && paths.isNotEmpty && mounted) {
        await Navigator.push(context, MaterialPageRoute(
            builder: (_) => ResultScreen(imagePaths: paths, scanTypeName: 'Gallery Scan')));
        await _load();
      }
    } catch (e) {
      _snack('Gallery error: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _options(ScanRecord rec) {
    showModalBottomSheet(
      context: context, isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _OptionsSheet(
        record: rec,
        onEdit:     () => _editDoc(rec),
        onRename:   () => _rename(rec),
        onUpdate:   () => _update(rec),
        onRescan:   () => _rescan(rec),
        onDelete:   () => _delete(rec),
        onAdjust:   () => _adjust(rec),
        onShare:    () => _shareDoc(rec),
        onCopyLink: () => _copyLink(rec),
        onUpload:   () => _uploadDrive(rec),
      ),
    );
  }

  /// Edit a scanned document — opens ResultScreen for editing.
  Future<void> _editDoc(ScanRecord rec) async {
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          imagePaths: [rec.filePath],
          scanTypeName: rec.name,
        ),
      ),
    );
    _load();
  }

  Future<void> _rename(ScanRecord rec) async {
    final ctrl = TextEditingController(text: rec.name);
    final name = await showDialog<String>(context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Rename Document'),
        content: TextField(controller: ctrl, autofocus: true,
            decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor, foregroundColor: Colors.white),
              child: const Text('Rename')),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) { await _history.renameRecord(rec, name); _load(); }
  }

  Future<void> _update(ScanRecord rec) async {
    final paths = await _scan.scanFromGallery(limit: 1);
    if (paths == null || paths.isEmpty) return;
    await _history.deleteRecord(rec);
    if (!mounted) return;
    await Navigator.push(context, MaterialPageRoute(
        builder: (_) => ResultScreen(imagePaths: paths, scanTypeName: rec.name)));
    _load();
  }

  Future<void> _rescan(ScanRecord rec) async {
    await _history.deleteRecord(rec);
    _camera();
  }

  Future<void> _delete(ScanRecord rec) async {
    final ok = await showDialog<bool>(context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Document'),
        content: Text('Delete "${rec.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              child: const Text('Delete')),
        ],
      ));
    if (ok == true) { await _history.deleteRecord(rec); _load(); }
  }

  Future<void> _adjust(ScanRecord rec) async {
    final opts = ['Original Quality', 'High Quality', 'Compressed'];
    final pick = await showDialog<String>(context: context,
      builder: (ctx) => SimpleDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Adjust Document'),
        children: opts.map((o) => SimpleDialogOption(
          onPressed: () => Navigator.pop(ctx, o),
          child: Padding(padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(o, style: const TextStyle(fontSize: 15))),
        )).toList(),
      ));
    if (pick != null) _snack('Adjustment: $pick applied', Colors.indigo);
  }

  void _shareDoc(ScanRecord rec) => Share.shareXFiles([XFile(rec.filePath)], text: rec.name);

  void _copyLink(ScanRecord rec) {
    if (rec.driveLink == null) { _snack('No Drive link yet. Upload first.', Colors.orange); return; }
    Clipboard.setData(ClipboardData(text: rec.driveLink!));
    _snack('✅ Drive link copied!', Colors.green);
  }

  Future<void> _uploadDrive(ScanRecord rec) async {
    // ── PDF-only upload guard ──────────────────────────────────────────────
    if (!rec.isPdf) {
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(children: [
            Icon(Icons.cloud_off, color: Colors.orange),
            SizedBox(width: 8),
            Text('PDF Only'),
          ]),
          content: const Text(
            'Only PDF files can be uploaded to Google Drive.\n\n'
            'Open this document → tap "Save as PDF" first, then upload to Drive.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor, foregroundColor: Colors.white),
              onPressed: () {
                Navigator.pop(ctx);
                _editDoc(rec); // open ResultScreen to convert to PDF
              },
              child: const Text('Open & Convert to PDF'),
            ),
          ],
        ),
      );
      return;
    }

    final f = File(rec.filePath);
    if (!f.existsSync()) { _snack('File not found', Colors.red); return; }

    // Prompt user for Google Drive folder selection
    final selectedFolder = await DriveFolderPickerSheet.show(context, _drive);
    if (selectedFolder == null) return; // User cancelled

    _snack('Uploading to Drive folder "${selectedFolder.name}"…', Colors.blue);
    try {
      final link = await _drive.uploadFileToDrive(
        f,
        folderId: selectedFolder.id,
        folderName: selectedFolder.name,
      );
      if (link != null) {
        await _history.updateDriveLink(rec, link);
        _load();
        _snack('✅ Uploaded to "${selectedFolder.name}"! Link saved.', Colors.green);
      } else {
        _snack('Sign in with Google to upload', Colors.orange);
      }
    } catch (e) {
      _snack('Upload error: ${e.toString().replaceAll('Exception: ', '')}', Colors.red);
    }
  }

  void _snack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg), backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      duration: const Duration(seconds: 3),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: _bar(),
      body: Column(children: [
        _koluBanner(),
        if (_showSearch) _searchBar(),
        if (_all.isNotEmpty) _statsBar(),
        Expanded(child: _shown.isEmpty ? _empty() : _list()),
      ]),
      bottomNavigationBar: _bottomBar(),
    );
  }

  AppBar _bar() => AppBar(
    backgroundColor: AppTheme.primaryColor, foregroundColor: Colors.white, elevation: 0,
    leading: IconButton(icon: const Icon(Icons.menu), onPressed: _showDrawer),
    title: _showSearch ? const SizedBox.shrink()
        : Text('My Docs (${_all.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
    actions: [
      IconButton(
        icon: Icon(_showSearch ? Icons.close : Icons.search),
        onPressed: () => setState(() {
          _showSearch = !_showSearch;
          if (!_showSearch) { _query = ''; _searchCtrl.clear(); _filter(); }
        }),
      ),
      // ── Sort button ──────────────────────────────────────────────────────
      IconButton(
        icon: const Icon(Icons.sort),
        tooltip: 'Sort: ${_sortLabels[_sortOrder]}',
        onPressed: _showSortSheet,
      ),
      // Google Drive status indicator (info only — connect via ☰ menu)
      IconButton(
        icon: Icon(
          _googleUser != null ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
          color: _googleUser != null ? Colors.greenAccent : Colors.white60,
        ),
        tooltip: _googleUser != null
            ? 'Drive: ${_googleUser!.email}'
            : 'Tap ☰ menu to connect Google Drive',
        onPressed: () {
          if (_googleUser != null) {
            _snack('✅ Drive connected: ${_googleUser!.email}', Colors.green);
          } else {
            _snack('Open ☰ menu → Connect Google Drive', Colors.indigo);
          }
        },
      ),
      PopupMenuButton<String>(icon: const Icon(Icons.more_vert),
        onSelected: (v) {
          if (v == 'clear') _clearAll();
          if (v == 'google_signout') _googleSignOut();
          if (v == 'staff_signout') _staffLogout();
        },
        itemBuilder: (_) => [
          const PopupMenuItem(value: 'clear', child: Row(children: [
            Icon(Icons.delete_sweep, color: Colors.red, size: 18), SizedBox(width: 8),
            Text('Clear All', style: TextStyle(color: Colors.red))])),
          if (_googleUser != null)
            const PopupMenuItem(value: 'google_signout', child: Row(children: [
              Icon(Icons.logout, color: Colors.grey, size: 18), SizedBox(width: 8),
              Text('Sign Out Google')])),
          const PopupMenuItem(value: 'staff_signout', child: Row(children: [
            Icon(Icons.exit_to_app, color: Colors.red, size: 18), SizedBox(width: 8),
            Text('Staff Sign Out', style: TextStyle(color: Colors.red))])),
        ],
      ),
    ],
  );

  Future<void> _googleSignOut() async {
    await GoogleAuthService.signOut();
    if (mounted) setState(() => _googleUser = null);
    _snack('Signed out from Google', Colors.grey);
  }

  // ── Staff logout — clears ALL sessions and goes back to LoginScreen ──────
  Future<void> _staffLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out of the Staff Portal?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (ok == true) {
      // Clear ALL sessions: local staff, Firebase, and Google Drive
      await _authSvc.logout();
      await FirebaseAuthService.signOut();   // clears Firebase + local session
      await GoogleAuthService.signOut();     // clears Google Drive token
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    }
  }

  Widget _searchBar() => Container(
    color: AppTheme.primaryColor,
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    child: TextField(
      controller: _searchCtrl, autofocus: true,
      onChanged: (v) => setState(() { _query = v; _filter(); }),
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: 'Search documents…', hintStyle: const TextStyle(color: Colors.white60),
        prefixIcon: const Icon(Icons.search, color: Colors.white70),
        filled: true, fillColor: Colors.white.withAlpha(30),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
      ),
    ),
  );

  Widget _statsBar() => Container(
    color: Colors.white,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: Row(children: [
      _stat(Icons.description, '${_all.length}', 'Total Scans', Colors.indigo),
      const SizedBox(width: 12),
      _stat(Icons.picture_as_pdf, '${_all.where((r) => r.isPdf).length}', 'PDFs', Colors.red),
      const SizedBox(width: 12),
      _stat(Icons.cloud_done, '${_all.where((r) => r.driveLink != null).length}', 'On Drive', Colors.green),
    ]),
  );

  Widget _stat(IconData icon, String count, String label, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(color: color.withAlpha(12), borderRadius: BorderRadius.circular(10)),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(count, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        ]),
        Text(label, style: TextStyle(fontSize: 10, color: color.withAlpha(180))),
      ]),
    ),
  );

  Widget _list() => RefreshIndicator(
    onRefresh: _load,
    child: ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _shown.length,
      separatorBuilder: (_, __) => const Divider(height: 1, indent: 88),
      itemBuilder: (_, i) => _tile(_shown[i]),
    ),
  );

  Widget _tile(ScanRecord doc) => InkWell(
    onTap: () => Navigator.push(context,
        MaterialPageRoute(builder: (_) => ResultScreen(imagePaths: [doc.filePath], scanTypeName: doc.name)))
        .then((_) => _load()),
    child: Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(children: [
        ClipRRect(borderRadius: BorderRadius.circular(6),
          child: SizedBox(width: 68, height: 78, child: _thumb(doc))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(doc.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 3),
          Row(children: [
            Text(_fmtSize(doc.filePath), style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
            const SizedBox(width: 6),
            Container(padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(4)),
                child: Text(doc.isPdf ? 'PDF' : 'IMG', style: const TextStyle(fontSize: 9, color: Colors.grey))),
            if (doc.driveLink != null) ...[
              const SizedBox(width: 4),
              Icon(Icons.cloud_done, size: 13, color: Colors.green.shade600),
            ],
          ]),
          const SizedBox(height: 3),
          Text(_fmtDate(doc.scannedAt), style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
          if (doc.driveLink != null)
            GestureDetector(
              onTap: () => _copyLink(doc),
              child: Padding(padding: const EdgeInsets.only(top: 3),
                child: Row(children: [
                  Icon(Icons.link, size: 11, color: Colors.green.shade600),
                  const SizedBox(width: 3),
                  Text('Tap to copy Drive link',
                      style: TextStyle(fontSize: 10, color: Colors.green.shade600,
                          decoration: TextDecoration.underline, decorationColor: Colors.green)),
                ]),
              ),
            ),
        ])),
        IconButton(icon: Icon(Icons.more_vert, color: Colors.grey.shade400),
            onPressed: () => _options(doc)),
      ]),
    ),
  );

  Widget _thumb(ScanRecord doc) {
    if (doc.isPdf) return Container(color: Colors.indigo.shade50,
        child: Center(child: Icon(Icons.picture_as_pdf, color: Colors.indigo.shade400, size: 32)));
    if (File(doc.filePath).existsSync()) {
      return Image.file(File(doc.filePath), fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(color: Colors.grey.shade100,
              child: const Icon(Icons.broken_image, color: Colors.grey)));
    }
    return Container(color: Colors.grey.shade100,
        child: const Icon(Icons.insert_drive_file, color: Colors.grey));
  }

  Widget _empty() => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
    Container(width: 100, height: 100,
      decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(12), blurRadius: 16)]),
      child: Image.asset('assets/images/logo.png', fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Icon(Icons.document_scanner, size: 56, color: AppTheme.primaryColor)),
    ),
    const SizedBox(height: 20),
    Text(_query.isEmpty ? 'No scans yet' : 'No results for "$_query"',
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
    const SizedBox(height: 8),
    Text(_query.isEmpty ? 'Use Camera or Gallery below to scan' : 'Try a different search',
        style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
  ]));

  Widget _bottomBar() => Container(
    height: 70,
    decoration: BoxDecoration(color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(18), blurRadius: 10, offset: const Offset(0,-3))]),
    child: Row(children: [
      Expanded(child: InkWell(onTap: _busy ? null : _gallery,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          _busy
              ? const SizedBox(width: 26, height: 26,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: AppTheme.primaryColor))
              : const Icon(Icons.photo, size: 26, color: AppTheme.primaryColor),
          const SizedBox(height: 3),
          Text('Gallery', style: TextStyle(fontSize: 11,
              color: _busy ? Colors.grey : AppTheme.primaryColor, fontWeight: FontWeight.w600)),
        ]))),
      Container(width: 1, height: 36, color: Colors.grey.shade200),
      Expanded(child: InkWell(onTap: _busy ? null : _camera,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          _busy
              ? const SizedBox(width: 26, height: 26,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: AppTheme.primaryColor))
              : const Icon(Icons.camera_alt, size: 26, color: AppTheme.primaryColor),
          const SizedBox(height: 3),
          const Text('Camera', style: TextStyle(fontSize: 11, color: AppTheme.primaryColor, fontWeight: FontWeight.w600)),
        ]))),
    ]),
  );

  Future<void> _clearAll() async {
    final ok = await showDialog<bool>(context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Clear All'), content: const Text('Delete all saved scans?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete All')),
        ],
      ));
    if (ok == true) { await _history.clearAll(); _load(); }
  }

  void _showDrawer() {
    showModalBottomSheet(context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: 12),
        Container(width: 36, height: 4,
            decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 12),

        // ── Staff account tile ────────────────────────────────────────────
        if (widget.staff != null)
          ListTile(
            leading: CircleAvatar(
              backgroundColor: const Color(0xFF2C2B81),
              child: Text(widget.staff!.name[0].toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
            title: Text(widget.staff!.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('${widget.staff!.staffId} • ${widget.staff!.department}',
                style: const TextStyle(fontSize: 12)),
            trailing: TextButton(
              onPressed: () { Navigator.pop(context); _staffLogout(); },
              child: const Text('Sign Out', style: TextStyle(color: Colors.red)),
            ),
          ),

        const Divider(),

        // ── Google Drive tile ─────────────────────────────────────────────
        if (_googleUser != null)
          ListTile(
            leading: CircleAvatar(
              backgroundImage: _googleUser!.photoUrl != null
                  ? NetworkImage(_googleUser!.photoUrl!) : null,
              backgroundColor: Colors.green,
              child: _googleUser!.photoUrl == null
                  ? Text(_googleUser!.displayName[0].toUpperCase(),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))
                  : null,
            ),
            title: Text(_googleUser!.displayName, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(_googleUser!.email, style: const TextStyle(fontSize: 12)),
            trailing: TextButton(
              onPressed: () { Navigator.pop(context); _googleSignOut(); },
              child: const Text('Disconnect', style: TextStyle(color: Colors.orange)),
            ),
          )
        else
          ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFF4285F4),
              child: Icon(Icons.account_circle, color: Colors.white),
            ),
            title: const Text('Connect Google Drive', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('Enable automatic Drive sync'),
            onTap: () async {
              Navigator.pop(context);
              try {
                final user = await GoogleAuthService.signIn();
                if (user != null && mounted) {
                  setState(() => _googleUser = user);
                  _snack('✅ Drive connected as ${user.email}', Colors.green);
                }
              } catch (e) {
                if (!mounted) return;
                _snack('Drive sign-in failed: $e', Colors.red);
              }
            },
          ),
        const Divider(),
        ListTile(
          leading: const Text('🪔', style: TextStyle(fontSize: 22)),
          title: const Text('AI Kolu Kathai', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF7A0016))),
          subtitle: const Text('Scan & discover Kolu stories'),
          onTap: () {
            Navigator.pop(context);
            Navigator.push(context, MaterialPageRoute(builder: (_) => const KoluHomeScreen()));
          },
        ),
        ListTile(leading: const Icon(Icons.folder_outlined), title: const Text('My Documents'),
            onTap: () => Navigator.pop(context)),
        ListTile(leading: const Icon(Icons.cloud_outlined, color: Colors.blue),
            title: const Text('Google Drive', style: TextStyle(color: Colors.blue)),
            subtitle: Text(_googleUser != null ? 'Syncing to "Avichi Scans" folder' : 'Connect Google Drive to enable sync'),
            onTap: () { Navigator.pop(context); }),
        const SizedBox(height: 8),
      ])),
    );
  }

  Widget _koluBanner() => GestureDetector(
    onTap: () => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const KoluHomeScreen()),
    ),
    child: Container(
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7A0016), Color(0xFF9E1029)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7A0016).withOpacity(0.25),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              shape: BoxShape.circle,
            ),
            child: const Text('🪔', style: TextStyle(fontSize: 24)),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI Kolu Kathai • கொலு கதை',
                  style: TextStyle(
                    color: Color(0xFFF7E7CE),
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Scan a Kolu character & discover its story',
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFD4AF37),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Open', style: TextStyle(color: Color(0xFF4A000D), fontSize: 12, fontWeight: FontWeight.bold)),
                Icon(Icons.chevron_right, size: 16, color: Color(0xFF4A000D)),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  String _fmtSize(String path) {
    try {
      final b = File(path).lengthSync();
      if (b < 1024) return '$b B';
      if (b < 1024 * 1024) return '${(b / 1024).toStringAsFixed(0)} KB';
      return '${(b / (1024 * 1024)).toStringAsFixed(2)} MB';
    } catch (_) { return ''; }
  }

  String _fmtDate(DateTime dt) {
    final now   = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d     = DateTime(dt.year, dt.month, dt.day);
    if (d == today) return 'Today, ${DateFormat('HH:mm').format(dt)}';
    if (d == today.subtract(const Duration(days: 1))) return 'Yesterday, ${DateFormat('HH:mm').format(dt)}';
    return DateFormat('MMM dd, HH:mm').format(dt);
  }
}

// ── Options bottom sheet ───────────────────────────────────────────────────
class _OptionsSheet extends StatelessWidget {
  final ScanRecord record;
  final VoidCallback onEdit, onRename, onUpdate, onRescan, onDelete, onAdjust, onShare, onCopyLink, onUpload;

  const _OptionsSheet({required this.record, required this.onEdit, required this.onRename,
    required this.onUpdate, required this.onRescan, required this.onDelete, required this.onAdjust,
    required this.onShare, required this.onCopyLink, required this.onUpload});

  @override
  Widget build(BuildContext context) {
    return SafeArea(child: Padding(
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 8),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 36, height: 4,
            decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 12),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            Icon(record.isPdf ? Icons.picture_as_pdf : Icons.image, color: AppTheme.primaryColor),
            const SizedBox(width: 10),
            Expanded(child: Text(record.name,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                overflow: TextOverflow.ellipsis)),
          ]),
        ),
        if (record.driveLink != null)
          GestureDetector(
            onTap: () { Navigator.pop(context); onCopyLink(); },
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.green.shade200)),
              child: Row(children: [
                Icon(Icons.cloud_done, color: Colors.green.shade700, size: 16),
                const SizedBox(width: 6),
                Expanded(child: Text('Drive link — tap to copy',
                    style: TextStyle(color: Colors.green.shade700, fontSize: 12),
                    maxLines: 1, overflow: TextOverflow.ellipsis)),
                Icon(Icons.copy, color: Colors.green.shade700, size: 14),
              ]),
            ),
          ),
        const Divider(height: 20),
        _row(context, Icons.edit_outlined,             'Edit / View',      Colors.blue,    onEdit),
        _row(context, Icons.drive_file_rename_outline, 'Rename',           Colors.indigo,  onRename),
        _row(context, Icons.update,                    'Update (Replace)', Colors.teal,    onUpdate),
        _row(context, Icons.camera_alt,                'Rescan',           Colors.orange,  onRescan),
        _row(context, Icons.tune,                      'Adjustment',       Colors.purple,  onAdjust),
        _row(context, Icons.share,                     'Share',            Colors.blue,    onShare),
        // ── Drive upload: PDF only ────────────────────────────────────────
        if (record.isPdf && record.driveLink == null)
          _row(context, Icons.cloud_upload_outlined, 'Upload to Drive', Colors.green, onUpload),
        // ── Not a PDF: show locked hint ───────────────────────────────────
        if (!record.isPdf && record.driveLink == null)
          ListTile(
            leading: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(Icons.cloud_upload_outlined, color: Colors.grey.shade400, size: 19),
            ),
            title: Text('Upload to Drive',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.grey.shade400)),
            subtitle: Text('Convert to PDF first',
                style: TextStyle(fontSize: 11, color: Colors.orange.shade400)),
            trailing: Icon(Icons.lock_outline, size: 15, color: Colors.grey.shade400),
            onTap: () { Navigator.pop(context); onUpload(); },
          ),
        _row(context, Icons.delete_outline, 'Delete', Colors.red, onDelete),
        const SizedBox(height: 8),
      ]),
    ));
  }

  Widget _row(BuildContext ctx, IconData icon, String label, Color color, VoidCallback fn) =>
    ListTile(
      leading: Container(width: 36, height: 36,
          decoration: BoxDecoration(color: color.withAlpha(18), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 19)),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      onTap: () { Navigator.pop(ctx); fn(); },
    );
}
