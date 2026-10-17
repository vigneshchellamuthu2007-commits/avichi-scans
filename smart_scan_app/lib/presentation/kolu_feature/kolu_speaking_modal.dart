import 'package:flutter/material.dart';
import 'package:smart_scan_app/core/theme/kolu_theme.dart';
import 'package:smart_scan_app/features/kolu/models/kolu_character.dart';
import 'package:smart_scan_app/features/kolu/services/kolu_tts_service.dart';

class KoluSpeakingModal extends StatefulWidget {
  final KoluCharacter character;
  final String currentLang;

  const KoluSpeakingModal({
    super.key,
    required this.character,
    this.currentLang = 'ta',
  });

  @override
  State<KoluSpeakingModal> createState() => _KoluSpeakingModalState();
}

class _KoluSpeakingModalState extends State<KoluSpeakingModal> {
  final KoluTtsService _ttsService = KoluTtsService();
  late String _activeLang;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _activeLang = widget.currentLang;
    // Auto-start dialogue voice when modal pops up
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _playDialogue(_activeLang);
    });
  }

  @override
  void dispose() {
    _ttsService.stop();
    super.dispose();
  }

  Future<void> _playDialogue(String lang) async {
    setState(() {
      _activeLang = lang;
      _isPlaying = true;
    });

    final c = widget.character;
    final text = lang == 'ta'
        ? '${c.dialogueTamil} ${c.storyTamil}'
        : '${c.dialogueEnglish} ${c.storyEnglish}';

    await _ttsService.speak(text: text, langCode: lang);

    if (mounted) {
      setState(() => _isPlaying = false);
    }
  }

  Future<void> _stopAudio() async {
    await _ttsService.stop();
    if (mounted) setState(() => _isPlaying = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.character;
    final isTamil = _activeLang == 'ta';
    final dialogue = isTamil ? c.dialogueTamil : c.dialogueEnglish;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: KoluTheme.creamBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle indicator
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade400,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          const SizedBox(height: 16),

          // SPEAKING AVATAR ANIMATION / EMOJI
          AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: KoluTheme.maroonGoldGradient,
              boxShadow: [
                BoxShadow(
                  color: KoluTheme.maroonPrimary.withOpacity(_isPlaying ? 0.4 : 0.15),
                  blurRadius: _isPlaying ? 20 : 10,
                  spreadRadius: _isPlaying ? 4 : 1,
                ),
              ],
            ),
            child: Text(
              c.emoji,
              style: const TextStyle(fontSize: 60),
            ),
          ),

          const SizedBox(height: 16),

          Text(
            isTamil ? c.nameTamil : c.nameEnglish,
            style: KoluTheme.titleStyle(fontSize: 22, color: KoluTheme.maroonPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            isTamil ? 'உங்களுடன் பேசுகிறார்...' : 'Speaking to you...',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: _isPlaying ? KoluTheme.terracotta : KoluTheme.textMuted,
            ),
          ),

          const SizedBox(height: 20),

          // DIALOGUE BUBBLE
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: KoluTheme.koluCardDecoration(
              color: Colors.white,
              borderColor: KoluTheme.goldAccent,
            ),
            child: Text(
              '“$dialogue”',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: KoluTheme.textDark,
                height: 1.4,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),

          const SizedBox(height: 24),

          // LISTEN BUTTONS: TAMIL & ENGLISH
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _activeLang == 'ta' ? KoluTheme.maroonPrimary : Colors.grey.shade200,
                    foregroundColor: _activeLang == 'ta' ? Colors.white : KoluTheme.textDark,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  icon: const Icon(Icons.volume_up),
                  label: const Text('🔊 Listen in Tamil', style: TextStyle(fontSize: 13)),
                  onPressed: () => _playDialogue('ta'),
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _activeLang == 'en' ? KoluTheme.maroonPrimary : Colors.grey.shade200,
                    foregroundColor: _activeLang == 'en' ? Colors.white : KoluTheme.textDark,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  icon: const Icon(Icons.volume_up),
                  label: const Text('🔊 Listen in English', style: TextStyle(fontSize: 13)),
                  onPressed: () => _playDialogue('en'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // STOP AUDIO BUTTON
          if (_isPlaying)
            TextButton.icon(
              icon: const Icon(Icons.stop_circle, color: Colors.red),
              label: Text(
                isTamil ? 'ஒலியை நிறுத்து' : 'Stop Audio',
                style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
              ),
              onPressed: _stopAudio,
            ),

          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
