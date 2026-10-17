import 'package:flutter/material.dart';
import 'package:smart_scan_app/core/theme/kolu_theme.dart';
import 'package:smart_scan_app/features/kolu/models/kolu_character.dart';

class KoluStoryScreen extends StatefulWidget {
  final KoluCharacter character;
  final String currentLang;

  const KoluStoryScreen({
    super.key,
    required this.character,
    this.currentLang = 'ta',
  });

  @override
  State<KoluStoryScreen> createState() => _KoluStoryScreenState();
}

class _KoluStoryScreenState extends State<KoluStoryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.currentLang == 'ta' ? 0 : 1,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.character;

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
          '${c.emoji} ${c.nameEnglish} Story',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: KoluTheme.goldAccent,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          tabs: const [
            Tab(text: 'தமிழ்'),
            Tab(text: 'English'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // TAMIL TAB
          _buildStoryContent(
            whoIsTitle: '1. யார் இந்த கதாபாத்திரம்?',
            whoIsText: c.whoIsTamil,
            storyTitle: '2. பிரபலமான கதை',
            storyText: c.storyTamil,
            importanceTitle: '3. கலாச்சார முக்கியத்துவம்',
            importanceText: c.importanceTamil,
            whyInKoluTitle: '4. கொலுவில் இதன் பங்கு',
            whyInKoluText: c.whyInKoluTamil,
            moralTitle: '5. நீதி / பாடம்',
            moralText: c.moralTamil,
            isTamil: true,
          ),

          // ENGLISH TAB
          _buildStoryContent(
            whoIsTitle: '1. Who is this Character?',
            whoIsText: c.whoIsEnglish,
            storyTitle: '2. Famous Story',
            storyText: c.storyEnglish,
            importanceTitle: '3. Cultural Importance',
            importanceText: c.importanceEnglish,
            whyInKoluTitle: '4. Why Included in Kolu?',
            whyInKoluText: c.whyInKoluEnglish,
            moralTitle: '5. Moral / Learning',
            moralText: c.moralEnglish,
            isTamil: false,
          ),
        ],
      ),
    );
  }

  Widget _buildStoryContent({
    required String whoIsTitle,
    required String whoIsText,
    required String storyTitle,
    required String storyText,
    required String importanceTitle,
    required String importanceText,
    required String whyInKoluTitle,
    required String whyInKoluText,
    required String moralTitle,
    required String moralText,
    required bool isTamil,
  }) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // RESPECTFUL TRADITION DISCLAIMER BANNER
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: KoluTheme.goldLight.withOpacity(0.5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: KoluTheme.goldAccent.withOpacity(0.6)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, size: 18, color: KoluTheme.maroonPrimary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isTamil
                        ? 'பாரம்பரிய கதைகளின்படி மற்றும் கொலு வழக்கப்படி தொகுக்கப்பட்டது.'
                        : 'According to traditional stories and Kolu customs.',
                    style: const TextStyle(fontSize: 12, color: KoluTheme.maroonPrimary, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 1. WHO IS THIS CHARACTER
          _buildSectionCard(
            icon: Icons.person_outline,
            title: whoIsTitle,
            content: whoIsText,
            isTamil: isTamil,
          ),

          const SizedBox(height: 16),

          // 2. FAMOUS STORY
          _buildSectionCard(
            icon: Icons.auto_stories,
            title: storyTitle,
            content: storyText,
            isTamil: isTamil,
            headerColor: KoluTheme.maroonPrimary,
          ),

          const SizedBox(height: 16),

          // 3. CULTURAL IMPORTANCE
          _buildSectionCard(
            icon: Icons.account_balance,
            title: importanceTitle,
            content: importanceText,
            isTamil: isTamil,
          ),

          const SizedBox(height: 16),

          // 4. WHY INCLUDED IN KOLU
          _buildSectionCard(
            icon: Icons.grid_view,
            title: whyInKoluTitle,
            content: whyInKoluText,
            isTamil: isTamil,
          ),

          const SizedBox(height: 16),

          // 5. MORAL / LEARNING
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: KoluTheme.maroonGoldGradient,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: KoluTheme.maroonPrimary.withOpacity(0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.lightbulb, color: KoluTheme.goldLight, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      moralTitle,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: KoluTheme.goldLight,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  moralText,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.white,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required IconData icon,
    required String title,
    required String content,
    required bool isTamil,
    Color headerColor = KoluTheme.maroonPrimary,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: KoluTheme.koluCardDecoration(color: Colors.white),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: headerColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: headerColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            content,
            style: TextStyle(
              fontSize: 14,
              color: KoluTheme.textDark,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
