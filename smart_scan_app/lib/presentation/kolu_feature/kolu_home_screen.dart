import 'package:flutter/material.dart';
import 'package:smart_scan_app/core/theme/kolu_theme.dart';
import 'package:smart_scan_app/features/kolu/services/kolu_config.dart';
import 'package:smart_scan_app/presentation/kolu_feature/kolu_chat_screen.dart';
import 'package:smart_scan_app/presentation/kolu_feature/kolu_explore_screen.dart';
import 'package:smart_scan_app/presentation/kolu_feature/kolu_scanner_screen.dart';
import 'package:smart_scan_app/presentation/kolu_feature/widgets/language_toggle_button.dart';

class KoluHomeScreen extends StatefulWidget {
  const KoluHomeScreen({super.key});

  @override
  State<KoluHomeScreen> createState() => _KoluHomeScreenState();
}

class _KoluHomeScreenState extends State<KoluHomeScreen> {
  String _currentLang = KoluConfig.defaultLanguage;

  @override
  Widget build(BuildContext context) {
    final isTamil = _currentLang == 'ta';

    return Scaffold(
      backgroundColor: KoluTheme.creamBg,
      appBar: AppBar(
        backgroundColor: KoluTheme.maroonPrimary,
        elevation: 2,
        title: Row(
          children: [
            const Text('🪔 ', style: TextStyle(fontSize: 20)),
            Text(
              isTamil ? 'AI கொலு கதை' : 'AI Kolu Kathai',
              style: KoluTheme.titleStyle(fontSize: 20, color: Colors.white),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: LanguageToggleButton(
              currentLang: _currentLang,
              onLanguageChanged: (lang) {
                setState(() => _currentLang = lang);
              },
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // ── HERO BANNER ────────────────────────────────────────────────
            _buildHeroBanner(isTamil),

            const SizedBox(height: 20),

            // ── ACTION BUTTON CARDS ─────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  _buildMainCard(
                    context,
                    title: isTamil ? '📷 கொலு ஸ்கேன் செய்' : '📷 Scan Kolu',
                    subtitle: isTamil
                        ? 'கேமரா மூலம் பொம்மையை ஸ்கேன் செய்து கதையைக் கண்டறியவும்'
                        : 'Scan a Kolu doll with camera and uncover its story',
                    gradient: KoluTheme.maroonGoldGradient,
                    textColor: Colors.white,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => KoluScannerScreen(currentLang: _currentLang),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 16),

                  _buildMainCard(
                    context,
                    title: isTamil ? '📚 பொம்மைகளை ஆராய்க' : '📚 Explore Characters',
                    subtitle: isTamil
                        ? 'அனைத்து கொலு பொம்மைகளின் கதைகளையும் நேரடியாகப் படிக்கவும்'
                        : 'Discover profiles and stories of all Kolu characters',
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFFDF8), Color(0xFFF7E7CE)],
                    ),
                    textColor: KoluTheme.maroonPrimary,
                    borderColor: KoluTheme.goldAccent,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => KoluExploreScreen(currentLang: _currentLang),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 16),

                  _buildMainCard(
                    context,
                    title: isTamil ? '💬 கொலு AI-யிடம் கேளுங்கள்' : '💬 Ask Kolu AI',
                    subtitle: isTamil
                        ? 'பண்பாடு மற்றும் கதைகள் குறித்து கேள்விகள் கேட்கவும்'
                        : 'Ask cultural and character questions in Tamil or English',
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1B1B3A), Color(0xFF2C2B81)],
                    ),
                    textColor: Colors.white,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => KoluChatScreen(currentLang: _currentLang),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // ── COLLEGE EVENT PRESENTATION ABOUT SECTION ────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: KoluTheme.koluCardDecoration(
                  color: Colors.white,
                  borderColor: KoluTheme.goldAccent.withOpacity(0.5),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.school, color: KoluTheme.maroonPrimary, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          isTamil ? 'கல்லூரி கொலு சிறப்பம்சம்' : 'College Kolu Celebration',
                          style: KoluTheme.titleStyle(fontSize: 16, color: KoluTheme.maroonPrimary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '“AI Kolu Kathai combines traditional Kolu culture with modern Artificial Intelligence to make cultural stories interactive and accessible to students and visitors.”',
                      textAlign: TextAlign.center,
                      style: KoluTheme.englishTextStyle(
                        fontSize: 13,
                        color: KoluTheme.textMuted,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: KoluTheme.goldLight.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.verified, size: 14, color: KoluTheme.maroonPrimary),
                          const SizedBox(width: 6),
                          Text(
                            isTamil ? 'அவிச்சி கல்லூரி கொலு திருவிழா' : 'Avichi College Cultural Event',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: KoluTheme.maroonPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroBanner(bool isTamil) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      decoration: const BoxDecoration(
        gradient: KoluTheme.maroonGoldGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: const Text('🪔', style: TextStyle(fontSize: 48)),
          ),
          const SizedBox(height: 12),
          Text(
            isTamil ? 'AI கொலு கதை' : 'AI Kolu Kathai',
            style: KoluTheme.titleStyle(fontSize: 28, color: KoluTheme.goldLight),
          ),
          const SizedBox(height: 6),
          Text(
            isTamil
                ? 'கொலு பொம்மையை ஸ்கேன் செய்து அதன் கதையைக் கண்டறியவும்'
                : 'Scan a Kolu character and discover its story',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xE6FFFFFF),
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainCard(
    BuildContext context, {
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
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: borderColor ?? Colors.transparent,
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: KoluTheme.maroonPrimary.withOpacity(0.12),
              blurRadius: 12,
              offset: const Offset(0, 4),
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
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: textColor.withOpacity(0.85),
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: textColor.withOpacity(0.8),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
