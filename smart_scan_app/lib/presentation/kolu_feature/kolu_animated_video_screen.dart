import 'dart:async';
import 'package:flutter/material.dart';
import 'package:smart_scan_app/core/theme/kolu_theme.dart';
import 'package:smart_scan_app/features/kolu/models/kolu_character.dart';
import 'package:smart_scan_app/features/kolu/services/kolu_tts_service.dart';
import 'package:smart_scan_app/presentation/kolu_feature/widgets/language_toggle_button.dart';

class KoluAnimatedVideoScreen extends StatefulWidget {
  final KoluCharacter character;
  final String currentLang;

  const KoluAnimatedVideoScreen({
    super.key,
    required this.character,
    this.currentLang = 'ta',
  });

  @override
  State<KoluAnimatedVideoScreen> createState() => _KoluAnimatedVideoScreenState();
}

class _KoluAnimatedVideoScreenState extends State<KoluAnimatedVideoScreen>
    with SingleTickerProviderStateMixin {
  late String _lang;
  final KoluTtsService _ttsService = KoluTtsService();
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  int _currentSlideIndex = 0;
  Timer? _slideTimer;
  bool _isPlaying = true;

  @override
  void initState() {
    super.initState();
    _lang = widget.currentLang;

    // Continuous pulse/motion animation for animated character effect
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );

    _startStoryPresentation();
  }

  @override
  void dispose() {
    _slideTimer?.cancel();
    _animController.dispose();
    _ttsService.stop();
    super.dispose();
  }

  List<Map<String, String>> _getSlides() {
    final c = widget.character;
    final isTa = _lang == 'ta';

    return [
      {
        'title': isTa ? 'வணக்கம்!' : 'Greetings!',
        'subtitle': isTa ? c.dialogueTamil : c.dialogueEnglish,
      },
      {
        'title': isTa ? '1. அறிமுகம்' : '1. Who am I?',
        'subtitle': isTa ? c.whoIsTamil : c.whoIsEnglish,
      },
      {
        'title': isTa ? '2. புகழ்பெற்ற கதை' : '2. Famous Story',
        'subtitle': isTa ? c.storyTamil : c.storyEnglish,
      },
      {
        'title': isTa ? '3. கொலுவில் என் பங்கு' : '3. Role in Kolu',
        'subtitle': isTa ? c.whyInKoluTamil : c.whyInKoluEnglish,
      },
      {
        'title': isTa ? '4. வாழ்க்கைப் பாடம்' : '4. Moral Lesson',
        'subtitle': isTa ? c.moralTamil : c.moralEnglish,
      },
    ];
  }

  void _startStoryPresentation() {
    _slideTimer?.cancel();
    _currentSlideIndex = 0;
    _isPlaying = true;

    final slides = _getSlides();
    _speakSlide(slides[_currentSlideIndex]['subtitle']!);

    _slideTimer = Timer.periodic(const Duration(seconds: 9), (timer) {
      if (_currentSlideIndex < slides.length - 1) {
        if (mounted) {
          setState(() {
            _currentSlideIndex++;
          });
          _speakSlide(slides[_currentSlideIndex]['subtitle']!);
        }
      } else {
        timer.cancel();
        if (mounted) setState(() => _isPlaying = false);
      }
    });
  }

  Future<void> _speakSlide(String text) async {
    await _ttsService.speak(text: text, langCode: _lang);
  }

  void _togglePlayPause() {
    setState(() {
      _isPlaying = !_isPlaying;
      if (_isPlaying) {
        _animController.repeat(reverse: true);
        _startStoryPresentation();
      } else {
        _animController.stop();
        _slideTimer?.cancel();
        _ttsService.stop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.character;
    final slides = _getSlides();
    final currentSlide = slides[_currentSlideIndex];
    final isTa = _lang == 'ta';

    return Scaffold(
      backgroundColor: KoluTheme.indigoDeep,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isTa ? '🎬 AI கதை காட்சி' : '🎬 AI Animated Story',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: LanguageToggleButton(
              currentLang: _lang,
              onLanguageChanged: (l) {
                setState(() => _lang = l);
                _startStoryPresentation();
              },
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ── ANIMATED CHARACTER DISPLAY ────────────────────────────────
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ScaleTransition(
                      scale: _scaleAnimation,
                      child: Container(
                        width: 180,
                        height: 180,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: KoluTheme.goldGradient,
                          boxShadow: [
                            BoxShadow(
                              color: KoluTheme.goldAccent.withOpacity(_isPlaying ? 0.6 : 0.2),
                              blurRadius: 30,
                              spreadRadius: 6,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            c.emoji,
                            style: const TextStyle(fontSize: 90),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isTa ? c.nameTamil : c.nameEnglish,
                      style: KoluTheme.titleStyle(fontSize: 26, color: KoluTheme.goldLight),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isTa ? c.titleTamil : c.titleEnglish,
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),

            // ── LIVE SUBTITLE & STORY CARD ────────────────────────────────
            Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: KoluTheme.goldAccent.withOpacity(0.6)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: KoluTheme.maroonPrimary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          currentSlide['title']!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${_currentSlideIndex + 1} / ${slides.length}',
                        style: const TextStyle(color: KoluTheme.goldAccent, fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    child: Text(
                      '“${currentSlide['subtitle']}”',
                      key: ValueKey<int>(_currentSlideIndex),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── PLAYBACK CONTROL & PROGRESS ──────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    iconSize: 42,
                    icon: Icon(
                      _isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
                      color: KoluTheme.goldAccent,
                    ),
                    onPressed: _togglePlayPause,
                  ),
                  const SizedBox(width: 16),
                  IconButton(
                    iconSize: 32,
                    icon: const Icon(Icons.replay, color: Colors.white70),
                    onPressed: _startStoryPresentation,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
