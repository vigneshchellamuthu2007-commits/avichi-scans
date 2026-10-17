import 'package:flutter/material.dart';
import 'package:smart_scan_app/core/theme/app_theme.dart';
import 'package:smart_scan_app/features/drive_integration/drive_service.dart';

/// Selection result from the folder picker.
class SelectedDriveFolder {
  final String? id;      // null if using root or folderName
  final String name;     // Display name / folder name

  const SelectedDriveFolder({this.id, required this.name});
}

/// Bottom Sheet modal to pick or create a Google Drive folder.
class DriveFolderPickerSheet extends StatefulWidget {
  final DriveService driveService;

  const DriveFolderPickerSheet({super.key, required this.driveService});

  static Future<SelectedDriveFolder?> show(BuildContext context, DriveService driveService) {
    return showModalBottomSheet<SelectedDriveFolder>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DriveFolderPickerSheet(driveService: driveService),
    );
  }

  @override
  State<DriveFolderPickerSheet> createState() => _DriveFolderPickerSheetState();
}

class _DriveFolderPickerSheetState extends State<DriveFolderPickerSheet> {
  bool _loading = true;
  List<DriveFolder> _folders = [];
  SelectedDriveFolder _selected = const SelectedDriveFolder(name: 'Avichi Scans');

  @override
  void initState() {
    super.initState();
    _loadFolders();
  }

  Future<void> _loadFolders() async {
    setState(() => _loading = true);
    final fetched = await widget.driveService.fetchFolders();
    if (!mounted) return;
    setState(() {
      _folders = fetched;
      _loading = false;
    });
  }

  Future<void> _createNewFolderDialog() async {
    final ctrl = TextEditingController();
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.create_new_folder, color: AppTheme.primaryColor),
          SizedBox(width: 8),
          Text('Create Drive Folder'),
        ]),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Folder Name (e.g. Exam Papers)',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final text = ctrl.text.trim();
              if (text.isNotEmpty) Navigator.pop(ctx, text);
            },
            child: const Text('Create & Select'),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Creating folder "$newName"…')),
      );
      final created = await widget.driveService.createFolder(newName);
      if (created != null) {
        setState(() {
          _folders.insert(0, created);
          _selected = SelectedDriveFolder(id: created.id, name: created.name);
        });
      } else {
        setState(() {
          _selected = SelectedDriveFolder(name: newName);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      padding: EdgeInsets.fromLTRB(
        16, 12, 16, 16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF4285F4).withAlpha(20),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.folder_special, color: Color(0xFF4285F4), size: 22),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Choose Google Drive Folder ☁',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    Text(
                      'Select where to save your PDF',
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.create_new_folder_outlined, color: AppTheme.primaryColor),
                tooltip: 'Create New Folder',
                onPressed: _createNewFolderDialog,
              ),
            ],
          ),
          const Divider(height: 20),

          // Default options
          _tile(
            icon: Icons.folder,
            title: 'Avichi Scans (Default App Folder)',
            subtitle: 'Recommended app folder',
            selected: _selected.name == 'Avichi Scans',
            onTap: () => setState(() {
              _selected = const SelectedDriveFolder(name: 'Avichi Scans');
            }),
          ),
          _tile(
            icon: Icons.cloud_outlined,
            title: 'My Drive (Root)',
            subtitle: 'Main Drive folder',
            selected: _selected.name == 'My Drive (Root)',
            onTap: () => setState(() {
              _selected = const SelectedDriveFolder(name: 'My Drive (Root)');
            }),
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Text(
              'Your Google Drive Folders',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
            ),
          ),

          // Dynamic list of user folders
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _folders.isEmpty
                    ? Center(
                        child: Text(
                          'No custom folders found. Create one with + icon above.',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _folders.length,
                        itemBuilder: (ctx, i) {
                          final f = _folders[i];
                          if (f.name == 'Avichi Scans') return const SizedBox.shrink();
                          return _tile(
                            icon: Icons.folder_open,
                            title: f.name,
                            subtitle: 'Folder ID: ${f.id.substring(0, 8)}…',
                            selected: _selected.id == f.id || _selected.name == f.name,
                            onTap: () => setState(() {
                              _selected = SelectedDriveFolder(id: f.id, name: f.name);
                            }),
                          );
                        },
                      ),
          ),

          const SizedBox(height: 12),

          // Confirm button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.cloud_upload),
              label: Text(
                'Upload to "${_selected.name}"',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4285F4),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(context, _selected),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: selected ? Colors.blue.shade50 : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? const Color(0xFF4285F4) : Colors.grey.shade300,
          width: selected ? 1.8 : 1.0,
        ),
      ),
      child: ListTile(
        dense: true,
        leading: Icon(icon, color: selected ? const Color(0xFF4285F4) : Colors.grey.shade700),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: selected ? FontWeight.bold : FontWeight.w600,
            color: selected ? const Color(0xFF4285F4) : Colors.black87,
          ),
        ),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11)),
        trailing: selected
            ? const Icon(Icons.check_circle, color: Color(0xFF4285F4), size: 20)
            : null,
        onTap: onTap,
      ),
    );
  }
}
