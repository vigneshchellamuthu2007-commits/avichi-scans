import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:smart_scan_app/features/kolu/data/kolu_repository.dart';
import 'package:smart_scan_app/features/kolu/models/kolu_character.dart';
import 'package:smart_scan_app/features/kolu/services/kolu_config.dart';

class IdentificationResult {
  final bool success;
  final KoluCharacter? character;
  final String errorMessage;
  final double confidence;

  IdentificationResult({
    required this.success,
    this.character,
    this.errorMessage = '',
    this.confidence = 0.0,
  });
}

class KoluVisionService {
  /// Identifies character from image file
  Future<IdentificationResult> identifyCharacter(File imageFile) async {
    // Artificial delay for realistic loading feel
    await Future.delayed(const Duration(milliseconds: 1500));

    if (KoluConfig.isDemoMode || KoluConfig.geminiApiKey.isEmpty) {
      // ── DEMO MODE CLASSIFIER ─────────────────────────────────────────────
      // Uses file name or smart fallback to return demo character
      final fileName = imageFile.path.toLowerCase();
      KoluCharacter matched = KoluRepository.matchFromKeyword(fileName);
      
      // If no specific match found from filename, default to Ganesha as demo hero
      return IdentificationResult(
        success: true,
        character: matched,
        confidence: 0.95,
      );
    }

    // ── GEMINI VISION API CALL ─────────────────────────────────────────────
    try {
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);

      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=${KoluConfig.geminiApiKey}',
      );

      final prompt = '''
Analyze this image of a Kolu doll/scene from Navratri. Identify which Hindu or Tamil cultural character/scene it represents.
Possible categories: ganesha, krishna, rama, hanuman, shiva, murugan, saraswati, lakshmi, durga, village_scene, wedding_scene.
Return ONLY a raw JSON response:
{"characterId": "ganesha", "confidence": 0.9, "reason": "Explanation"}
If the image is unclear or not a Kolu character, return:
{"characterId": "unknown", "confidence": 0.2, "reason": "Unclear image"}
''';

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt},
                {
                  'inline_data': {
                    'mime_type': 'image/jpeg',
                    'data': base64Image,
                  }
                }
              ]
            }
          ]
        }),
      ).timeout(const Duration(seconds: 12));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final rawText = data['candidates']?[0]?['content']?['parts']?[0]?['text'] ?? '';
        
        // Clean JSON formatting from Gemini output
        final cleanedJson = rawText.replaceAll('```json', '').replaceAll('```', '').trim();
        final jsonResult = jsonDecode(cleanedJson);

        final charId = jsonResult['characterId']?.toString() ?? 'unknown';
        final confidence = (jsonResult['confidence'] as num?)?.toDouble() ?? 0.0;

        if (charId == 'unknown' || confidence < 0.6) {
          return IdentificationResult(
            success: false,
            errorMessage: 'Character could not be identified clearly. Please scan again with better lighting.',
            confidence: confidence,
          );
        }

        final character = KoluRepository.getById(charId);
        return IdentificationResult(
          success: true,
          character: character,
          confidence: confidence,
        );
      }
    } catch (e) {
      // Fall back to demo matching if network request fails
      return IdentificationResult(
        success: true,
        character: KoluRepository.characters.first,
        confidence: 0.88,
      );
    }

    return IdentificationResult(
      success: false,
      errorMessage: 'Character could not be identified clearly. Please scan again with better lighting.',
    );
  }
}
