import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:smart_scan_app/features/kolu/data/kolu_repository.dart';
import 'package:smart_scan_app/features/kolu/models/kolu_character.dart';
import 'package:smart_scan_app/features/kolu/services/kolu_config.dart';

class KoluChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  KoluChatMessage({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

class KoluChatService {
  Future<String> askKoluAi({
    required String question,
    required String lang,
    KoluCharacter? currentCharacter,
  }) async {
    // Artificial delay for realistic typing feedback
    await Future.delayed(const Duration(milliseconds: 1000));

    // ── DEMO MODE OR NO API KEY FALLBACK ────────────────────────────────────
    if (KoluConfig.isDemoMode || KoluConfig.geminiApiKey.isEmpty) {
      return _generateOfflineSmartResponse(question, lang, currentCharacter);
    }

    // ── GEMINI CHAT API CALL ─────────────────────────────────────────────
    try {
      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=${KoluConfig.geminiApiKey}',
      );

      final systemPrompt = '''
You are "Kolu AI", an educational cultural guide at a College Kolu Celebration.
Answer brief, respectful, and educational cultural questions about Kolu, Hindu deities, and Tamil heritage.
Always answer in ${lang == 'ta' ? 'natural, polite Tamil (தமிழ்)' : 'simple, inspiring English'}.
Keep answers concise (2 to 4 sentences).
${currentCharacter != null ? 'Context Character: ${currentCharacter.nameEnglish} / ${currentCharacter.nameTamil}' : ''}
''';

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': '$systemPrompt\n\nVisitor Question: $question'}
              ]
            }
          ]
        }),
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final answer = data['candidates']?[0]?['content']?['parts']?[0]?['text'];
        if (answer != null && answer.toString().trim().isNotEmpty) {
          return answer.toString().trim();
        }
      }
    } catch (_) {}

    return _generateOfflineSmartResponse(question, lang, currentCharacter);
  }

  String _generateOfflineSmartResponse(
    String question,
    String lang,
    KoluCharacter? char,
  ) {
    final q = question.toLowerCase();

    if (char != null) {
      if (q.contains('யார்') || q.contains('who')) {
        return lang == 'ta'
            ? '${char.nameTamil}: ${char.whoIsTamil}'
            : '${char.nameEnglish}: ${char.whoIsEnglish}';
      }
      if (q.contains('முக்கியத்துவம்') || q.contains('importance') || q.contains('meaning')) {
        return lang == 'ta'
            ? '${char.nameTamil} முக்கியத்துவம்: ${char.importanceTamil}'
            : '${char.nameEnglish} Importance: ${char.importanceEnglish}';
      }
      if (q.contains('ஏன்') || q.contains('why') || q.contains('kolu')) {
        return lang == 'ta'
            ? 'கொலுவில் காரணம்: ${char.whyInKoluTamil}'
            : 'Why in Kolu: ${char.whyInKoluEnglish}';
      }
      if (q.contains('கதை') || q.contains('story')) {
        return lang == 'ta'
            ? 'பிரபலமான கதை: ${char.storyTamil}'
            : 'Famous Story: ${char.storyEnglish}';
      }
    }

    // General questions matching
    if (q.contains('kolu') || q.contains('கொலு')) {
      return lang == 'ta'
          ? 'கொலு என்பது நவராத்திரி திருவிழாவின் போது பொம்மைகளை படிகளில் வைத்து தெய்வங்கள் மற்றும் கலைகளைக் கொண்டாடும் தமிழ் பாரம்பரிய விழா.'
          : 'Kolu is a traditional south Indian doll display during Navratri, celebrating deities, nature, and cultural art forms.';
    }

    if (lang == 'ta') {
      return 'நவராத்திரி கொலுவில் ஒவ்வொரு பொம்மையும் அறநெறியையும் பண்பாட்டையும் உணர்த்துகிறது. மேலும் ஏதேனும் விவரம் அறிய விரும்புகிறீர்களா?';
    } else {
      return 'In Navratri Kolu, each character conveys timeless wisdom and moral strength. Feel free to ask more about any character!';
    }
  }
}
