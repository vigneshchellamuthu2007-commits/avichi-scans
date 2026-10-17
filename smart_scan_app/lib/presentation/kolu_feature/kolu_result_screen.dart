import 'dart:io';
import 'package:flutter/material.dart';
import 'package:smart_scan_app/core/theme/kolu_theme.dart';
import 'package:smart_scan_app/features/kolu/models/kolu_character.dart';
import 'package:smart_scan_app/presentation/kolu_feature/kolu_animated_video_screen.dart';
import 'package:smart_scan_app/presentation/kolu_feature/kolu_chat_screen.dart';
import 'package:smart_scan_app/presentation/kolu_feature/kolu_scanner_screen.dart';
import 'package:smart_scan_app/presentation/kolu_feature/kolu_speaking_modal.dart';
import 'package:smart_scan_app/presentation/kolu_feature/kolu_story_screen.dart';
import 'package:smart_scan_app/presentation/kolu_feature/widgets/language_toggle_button.dart';

class KoluResultScreen extends StatefulWidget {
  final KoluCharacter character;
  final File? capturedImageFile;
  final String currentLang;

  const KoluResultScreen({
    super.key,
    required this.character,
    this.capturedImageFile,
    this.currentLang = 'ta',
  });

  @override
  State<KoluResultScreen> createState() => _KoluResultScreenState();
}

class _KoluResultScreenState extends State<KoluResultScreen> {
  late String _lang;

  @override
  void initState() {
    super.initState();
    _lang = widget.currentLang;
  }

  @override
  Widget build(BuildContext context) {
    final isTamil = _lang == 'ta';
    final c = widget.character;

    final name = isTamil ? c.nameTamil : c.nameEnglish;
    final title = isTamil ? c.titleTamil : c.titleEnglish;
    final intro = isTamil ? c.introTamil : c.introEnglish;
    final importance = isTamil ? c.importanceTamil : c.importanceEnglish;

    return Scaffold(
      backgroundColor: KoluTheme.creamBg,
      appBar: AppBar(
        backgroundColor: KoluTheme.maroonPrimary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isTamil ? 'கதாபாத்திர விவரம்' : 'Character Profile',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: LanguageToggleButton(
              currentLang: _lang,
              onLanguageChanged: (l) => setState(() => _lang = l),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // ── CHARACTER PROFILE HEADER CARD ──────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: KoluTheme.koluCardDecoration(
                color: Colors.white,
                borderColor: KoluTheme.goldAccent,
              ),
              child: Column(
                children: [
                  // CHARACTER IMAGE / CAPTURED IMAGE / EMOJI PORTRAIT
                  Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: KoluTheme.goldAccent, width: 3),
                      gradient: KoluTheme.goldGradient,
                      boxShadow: [
                        BoxShadow(
                          color: KoluTheme.maroonPrimary.withOpacity(0.15),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: widget.capturedImageFile != null
                          ? Image.file(widget.capturedImageFile!, fit: BoxFit.cover)
                          : Center(
                              child: Text(
                                c.emoji,
                                style: const TextStyle(fontSize: 70),
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // NAME & TITLE
                  Text(
                    '${c.emoji} $name',
                    style: KoluTheme.titleStyle(fontSize: 24, color: KoluTheme.maroonPrimary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: KoluTheme.terracotta,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const Divider(height: 24),

                  // SHORT INTRO
                  Text(
                    intro,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: KoluTheme.textDark,
                      height: 1.4,
                    ),
                  ),

                  const SizedBox(height: 14),

                  // CULTURAL SIGNIFICANCE CHIP
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: KoluTheme.goldLight.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: KoluTheme.goldAccent.withOpacity(0.5)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.auto_awesome, size: 16, color: KoluTheme.maroonPrimary),
                            const SizedBox(width: 6),
                            Text(
                              isTamil ? 'கலாச்சார முக்கியத்துவம்' : 'Cultural Significance',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: KoluTheme.maroonPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          importance,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12, color: KoluTheme.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── ACTION BUTTONS ─────────────────────────────────────────────
            _buildActionButton(
              icon: Icons.mic_external_on,
              title: isTamil ? '🎙️ கதையைக் கேளுங்கள் (Speaking Mode)' : '🎙️ Hear Story (Speaking Mode)',
              subtitle: isTamil ? 'கதாபாத்திரம் தன் குரலில் பேசும்' : 'Character introduces itself via voice',
              gradient: KoluTheme.maroonGoldGradient,
              textColor: Colors.white,
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => KoluSpeakingModal(
                    character: c,
                    currentLang: _lang,
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            _buildActionButton(
              icon: Icons.menu_book,
              title: isTamil ? '📖 கதை படிக்கவும்' : '📖 Read Story',
              subtitle: isTamil ? 'முழு கதை மற்றும் பாடம்' : 'Full story, importance, and moral',
              gradient: const LinearGradient(colors: [Color(0xFFFFFDF8), Color(0xFFF7E7CE)]),
              textColor: KoluTheme.maroonPrimary,
              borderColor: KoluTheme.goldAccent,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => KoluStoryScreen(
                      character: c,
                      currentLang: _lang,
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            _buildActionButton(
              icon: Icons.movie_creation_outlined,
              title: isTamil ? '🎬 AI வீடியோ கதையைக் காண்க' : '🎬 Watch AI Story',
              subtitle: isTamil ? 'அனிமேஷன் கதை மற்றும் குரல்' : 'Animated story with voice narration',
              gradient: const LinearGradient(colors: [Color(0xFF1B1B3A), Color(0xFF2C2B81)]),
              textColor: Colors.white,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => KoluAnimatedVideoScreen(
                      character: c,
                      currentLang: _lang,
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            _buildActionButton(
              icon: Icons.chat_bubble_outline,
              title: isTamil ? '💬 AI-யிடம் கேள்வி கேட்க' : '💬 Ask AI',
              subtitle: isTamil ? 'இந்த பொம்மை குறித்து கேள்வி கேளுங்கள்' : 'Ask any question about this character',
              gradient: const LinearGradient(colors: [Color(0xFF8B263E), Color(0xFF5A1827)]),
              textColor: Colors.white,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => KoluChatScreen(
                      initialCharacter: c,
                      currentLang: _lang,
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 16),

            // SCAN ANOTHER BUTTON
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: KoluTheme.maroonPrimary,
                side: const BorderSide(color: KoluTheme.maroonPrimary, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              icon: const Icon(Icons.camera_alt),
              label: Text(isTamil ? '📷 மற்றொரு பொம்மையை ஸ்கேன் செய்' : '📷 Scan Another'),
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => KoluScannerScreen(currentLang: _lang),
                  ),
                );
              },
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String title,
    required String subtitle,
    required Gradient gradient,
    required Color textColor,
    Color? borderColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor ?? Colors.transparent, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: KoluTheme.maroonPrimary.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: textColor.withOpacity(0.85),
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: textColor.withOpacity(0.7), size: 16),
          ],
        ),
      ),
    );
  }
}
