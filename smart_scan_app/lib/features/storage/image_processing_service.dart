import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart'; // compute()
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

enum ScanFilter {
  original,
  grayscale,
  blackWhite,
  enhanced,
}

/// Payload for compute() — all primitives, no Flutter objects.
class _ProcessPayload {
  final String inputPath;
  final String outputDir;
  final String filterName;
  _ProcessPayload(this.inputPath, this.outputDir, this.filterName);
}

/// Top-level function required by compute() — runs in a separate isolate.
Future<String?> _processImage(_ProcessPayload payload) async {
  try {
    final srcFile = File(payload.inputPath);
    if (!srcFile.existsSync()) {
      debugPrint('_processImage: source file missing → ${payload.inputPath}');
      return payload.inputPath; // fallback to original path
    }
    final rawBytes = srcFile.readAsBytesSync();
    if (rawBytes.isEmpty) {
      debugPrint('_processImage: source file is empty → ${payload.inputPath}');
      return payload.inputPath;
    }
    img.Image? image = img.decodeImage(rawBytes);
    if (image == null) {
      debugPrint('_processImage: cannot decode → ${payload.inputPath}');
      return payload.inputPath; // fallback to original
    }

    img.Image result;
    switch (payload.filterName) {
      case 'grayscale':
        result = img.grayscale(image);
        break;
      case 'blackWhite':
        final gray = img.grayscale(image);
        final contrasted = img.adjustColor(gray, contrast: 2.0, brightness: 0.05);
        result = _threshold(contrasted, 128);
        break;
      case 'enhanced':
        final gray = img.grayscale(image);
        final sharp = img.convolution(gray, filter: [0, -1, 0, -1, 5, -1, 0, -1, 0], div: 1, offset: 0);
        result = img.adjustColor(sharp, contrast: 1.6, brightness: 0.08, gamma: 0.85);
        break;
      default:
        return payload.inputPath; // original — no processing
    }

    // Resize if too large (max 2000px wide)
    if (result.width > 2000) {
      result = img.copyResize(result, width: 2000);
    }

    // Save to persistent app documents dir (NOT temp — avoids GC wipe)
    final outDir = Directory('${payload.outputDir}/processed');
    if (!outDir.existsSync()) outDir.createSync(recursive: true);
    final outPath = '${outDir.path}/proc_${payload.filterName}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final outBytes = Uint8List.fromList(img.encodeJpg(result, quality: 90));
    File(outPath).writeAsBytesSync(outBytes);
    debugPrint('_processImage: wrote ${outBytes.length} B → $outPath');
    return outPath;
  } catch (e) {
    debugPrint('_processImage error: $e');
    return null; // null = use original
  }
}

img.Image _threshold(img.Image src, int thresh) {
  final dst = img.Image(width: src.width, height: src.height);
  for (int y = 0; y < src.height; y++) {
    for (int x = 0; x < src.width; x++) {
      final lum = img.getLuminance(src.getPixel(x, y)).toInt();
      final v = lum < thresh ? 0 : 255;
      dst.setPixelRgba(x, y, v, v, v, 255);
    }
  }
  return dst;
}

/// Public service — call from UI layer.
class ImageProcessingService {
  /// Process a single image with the given filter.
  /// Returns the processed file path, or the original path on failure.
  Future<String> processImage(String inputPath, ScanFilter filter) async {
    if (filter == ScanFilter.original) return inputPath;
    // Validate source before spawning isolate
    final src = File(inputPath);
    if (!src.existsSync() || src.lengthSync() == 0) {
      debugPrint('ImageProcessingService: source missing/empty, skipping filter → $inputPath');
      return inputPath;
    }
    try {
      // Use persistent documents directory so processed files survive until PDF save
      final dir = await getApplicationDocumentsDirectory();
      final result = await compute(
        _processImage,
        _ProcessPayload(inputPath, dir.path, filter.name),
      );
      return result ?? inputPath; // fallback to original if processing failed
    } catch (e) {
      debugPrint('ImageProcessingService.processImage error: $e');
      return inputPath; // always return something valid
    }
  }

  /// Process multiple images. Always returns a list of valid paths.
  Future<List<String>> processImages(List<String> inputPaths, ScanFilter filter) async {
    if (filter == ScanFilter.original) return inputPaths;
    final results = <String>[];
    for (final path in inputPaths) {
      results.add(await processImage(path, filter));
    }
    return results;
  }
}
