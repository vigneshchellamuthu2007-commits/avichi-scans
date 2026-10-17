import 'package:flutter/material.dart';
import 'package:smart_scan_app/core/theme/kolu_theme.dart';
import 'package:smart_scan_app/features/kolu/data/kolu_repository.dart';
import 'package:smart_scan_app/features/kolu/models/kolu_character.dart';
import 'package:smart_scan_app/presentation/kolu_feature/kolu_result_screen.dart';
import 'package:smart_scan_app/presentation/kolu_feature/widgets/language_toggle_button.dart';

class KoluExploreScreen extends StatefulWidget {
  final String currentLang;

  const KoluExploreScreen({
    super.key,
    this.currentLang = 'ta',
  });

  @override
  State<KoluExploreScreen> createState() => _KoluExploreScreenState();
}

class _KoluExploreScreenState extends State<KoluExploreScreen> {
  late String _lang;

  @override
  void initState() {
    super.initState();
    _lang = widget.currentLang;
  }

  @override
  Widget build(BuildContext context) {
    final isTamil = _lang == 'ta';
    final characters = KoluRepository.characters;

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
          isTamil ? 'பொம்மைகளை ஆராய்க' : 'Explore Characters',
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
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isTamil ? 'கொலு பொம்மைகள் & கலாச்சாரக் காட்சிகள்' : 'Kolu Characters & Cultural Scenes',
                  style: KoluTheme.titleStyle(fontSize: 18, color: KoluTheme.maroonPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  isTamil
                      ? 'கதாபாத்திரத்தைத் தேர்ந்தெடுத்து கதையைக் கேட்கவும்'
                      : 'Tap any character card to discover its story and voice',
                  style: const TextStyle(fontSize: 12, color: KoluTheme.textMuted),
                ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.85,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
              ),
              itemCount: characters.length,
              itemBuilder: (ctx, i) {
                return _buildCharacterGridCard(context, characters[i], isTamil);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCharacterGridCard(BuildContext context, KoluCharacter c, bool isTamil) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => KoluResultScreen(
              character: c,
              currentLang: _lang,
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: KoluTheme.koluCardDecoration(
          color: Colors.white,
          borderColor: KoluTheme.goldAccent.withOpacity(0.6),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: KoluTheme.goldGradient,
                boxShadow: [
                  BoxShadow(
                    color: KoluTheme.maroonPrimary.withOpacity(0.1),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  c.emoji,
                  style: const TextStyle(fontSize: 38),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              isTamil ? c.nameTamil : c.nameEnglish,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: KoluTheme.maroonPrimary,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              isTamil ? c.titleTamil : c.titleEnglish,
              style: const TextStyle(
                fontSize: 10,
                color: KoluTheme.textMuted,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
