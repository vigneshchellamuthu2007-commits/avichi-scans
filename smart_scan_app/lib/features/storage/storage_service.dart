import 'dart:io';
import 'dart:typed_data';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:smart_scan_app/core/utils/date_formatter.dart';

class StorageService {
  /// Converts a list of image files to a PDF and saves locally.
  /// Uses raw bytes directly — no re-encoding, no image library needed.
  Future<File?> createAndSavePDF(List<String> imagePaths, {String? customName}) async {
    try {
      final pdf = pw.Document();
      int validPageCount = 0;

      for (final imagePath in imagePaths) {
        final file = File(imagePath);
        if (!await file.exists()) {
          print('StorageService: skipping missing file $imagePath');
          continue;
        }

        // Read raw bytes — image_picker / ML Kit always produces valid JPEG
        final Uint8List bytes = await file.readAsBytes();
        if (bytes.isEmpty) {
          print('StorageService: skipping empty file $imagePath');
          continue;
        }

        print('StorageService: adding page from $imagePath (${bytes.length} bytes)');
        pdf.addPage(
          pw.Page(
            margin: const pw.EdgeInsets.all(0),
            build: (_) => pw.Image(
              pw.MemoryImage(bytes),
              fit: pw.BoxFit.contain,
            ),
          ),
        );
        validPageCount++;
      }

      if (validPageCount == 0) {
        print('StorageService: No valid images found — PDF creation aborted.');
        return null;
      }

      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateFormatter.getFormattedDateTime();
      final base      = (customName != null && customName.isNotEmpty) ? customName : 'Scan';
      final file      = File('${directory.path}/${base}_$timestamp.pdf');

      final pdfBytes = await pdf.save();
      await file.writeAsBytes(pdfBytes);
      print('StorageService: PDF saved ($validPageCount pages, ${pdfBytes.length} bytes) → ${file.path}');
      return file;
    } catch (e) {
      print('StorageService.createAndSavePDF error: $e');
      return null;
    }
  }

  /// Copies an image to the app documents directory.
  Future<File?> saveImageLocally(String imagePath, {String? customName}) async {
    try {
      final src = File(imagePath);
      if (!await src.exists()) return null;

      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateFormatter.getFormattedDateTime();
      final base      = (customName != null && customName.isNotEmpty) ? customName : 'Scan';
      final dest      = File('${directory.path}/${base}_$timestamp.jpg');

      await src.copy(dest.path);
      return dest;
    } catch (e) {
      print('StorageService.saveImageLocally error: $e');
      return null;
    }
  }
}
