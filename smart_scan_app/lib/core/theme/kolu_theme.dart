import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class KoluTheme {
  // ── Kolu Color Palette ──────────────────────────────────────────────────
  static const Color creamBg        = Color(0xFFFAF7F2); // Warm cream background
  static const Color maroonPrimary  = Color(0xFF7A0016); // Deep maroon / crimson accent
  static const Color maroonDark     = Color(0xFF4A000D);
  static const Color goldAccent     = Color(0xFFD4AF37); // Traditional royal gold
  static const Color goldLight      = Color(0xFFF7E7CE);
  static const Color terracotta     = Color(0xFFC85A32);
  static const Color indigoDeep     = Color(0xFF1B1B3A); // Dark contrast navy/indigo
  static const Color cardBg         = Colors.white;
  static const Color textDark       = Color(0xFF2C1810);
  static const Color textMuted      = Color(0xFF6B5B55);

  // ── Gradients ────────────────────────────────────────────────────────────
  static const LinearGradient maroonGoldGradient = LinearGradient(
    colors: [maroonPrimary, Color(0xFF9E1029)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFE5C158), goldAccent, Color(0xFFB88E28)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardHeaderGradient = LinearGradient(
    colors: [Color(0xFF7A0016), Color(0xFF4A000D)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // ── Text Styles ──────────────────────────────────────────────────────────
  static TextStyle titleStyle({double fontSize = 24, Color color = maroonPrimary}) {
    return GoogleFonts.cinzel(
      fontSize: fontSize,
      fontWeight: FontWeight.bold,
      color: color,
      letterSpacing: 0.8,
    );
  }

  static TextStyle subtitleStyle({double fontSize = 14, Color color = textMuted}) {
    return GoogleFonts.poppins(
      fontSize: fontSize,
      fontWeight: FontWeight.w500,
      color: color,
    );
  }

  static TextStyle tamilTextStyle({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.normal,
    Color color = textDark,
    double height = 1.4,
  }) {
    return TextStyle(
      fontFamily: 'Roboto', // Default fallbacks render Tamil seamlessly in Flutter
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  static TextStyle englishTextStyle({
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.normal,
    Color color = textDark,
    double height = 1.4,
  }) {
    return GoogleFonts.inter(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  // ── Card Decoration ──────────────────────────────────────────────────────
  static BoxDecoration koluCardDecoration({
    Color color = cardBg,
    Color borderColor = goldLight,
    double borderRadius = 20.0,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: borderColor, width: 1.2),
      boxShadow: [
        BoxShadow(
          color: maroonPrimary.withOpacity(0.08),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  // ── Button Style ─────────────────────────────────────────────────────────
  static ButtonStyle primaryButtonStyle = ElevatedButton.styleFrom(
    backgroundColor: maroonPrimary,
    foregroundColor: Colors.white,
    elevation: 4,
    shadowColor: maroonPrimary.withOpacity(0.4),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
    textStyle: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600),
  );
}
