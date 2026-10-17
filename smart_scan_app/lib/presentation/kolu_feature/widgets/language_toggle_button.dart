import 'package:flutter/material.dart';
import 'package:smart_scan_app/core/theme/kolu_theme.dart';

class LanguageToggleButton extends StatelessWidget {
  final String currentLang;
  final ValueChanged<String> onLanguageChanged;

  const LanguageToggleButton({
    super.key,
    required this.currentLang,
    required this.onLanguageChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isTamil = currentLang == 'ta';

    return Container(
      height: 36,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: KoluTheme.maroonDark.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: KoluTheme.goldAccent.withOpacity(0.5), width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildChip('தமிழ்', isTamil, () => onLanguageChanged('ta')),
          const SizedBox(width: 4),
          _buildChip('English', !isTamil, () => onLanguageChanged('en')),
        ],
      ),
    );
  }

  Widget _buildChip(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: active ? KoluTheme.maroonPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: KoluTheme.maroonPrimary.withOpacity(0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : KoluTheme.textDark,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
