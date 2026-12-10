import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color bg = Color(0xFFF7F8FA);
  static const Color card = Colors.white;
  static const Color card2 = Color(0xFFF1ECF7);
  static const Color line = Color(0xFFE8E2F0);
  static const Color gold = Color(0xFFD9A514);
  static const Color gold2 = Color(0xFFE8B923);
  static const Color darkGold = Color(0xFF9A7408);
  static const Color champagne = Color(0xFFF7E7CE);
  static const Color text = Color(0xFF1A1A1A);
  static const Color muted = Color(0xFF8A8A93);
  static const Color ok = Color(0xFF22A06B);
  static const Color green = Color(0xFF22A06B);
  static const Color err = Color(0xFFD42B2B);
  static const Color red = Color(0xFFD42B2B);
  static const Color darkText = Color(0xFF1A1405);
  static const Color orange = Color(0xFFFF8A3D);
  static const Color pink = Color(0xFFE84393);
  static const Color purple = Color(0xFF7B5CFF);
  static const Color navy = Color(0xFF1B2340);
  static const Color linkBlue = Color(0xFF2E7CF6);
  static const Color headerBg = Color(0xFFEAF3FF);
  static const Color festiveRed = Color(0xFFD92323);
  static const Color deepRed = Color(0xFF7A0E18);
  static const Color mint = Color(0xFF20D8A5);
  static const Color mintPale = Color(0xFFE6FFF5);
  static const LinearGradient festiveGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFC46B), Color(0xFFFF7A2F), Color(0xFFE51B23)],
  );
  static const LinearGradient festiveNavGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFFFB03A), Color(0xFFFF5A1F), Color(0xFFD92323)],
  );
  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE8B923), Color(0xFFD9A514)],
  );
  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFB347), Color(0xFFFF7A2F), Color(0xFFFF5E3A)],
  );
  static const LinearGradient bannerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF7A5A12), Color(0xFFB8860B), Color(0xFFE8B923)],
  );
  static const LinearGradient balanceGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1B2340), Color(0xFF2E3A66)],
  );
  static const LinearGradient svipGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFD42B2B), Color(0xFF8E1B1B)],
  );
  static const List<List<Color>> roomGradients = [
    [Color(0xFFFF9A8B), Color(0xFFFF6A88)],
    [Color(0xFF7B5CFF), Color(0xFF4A90E2)],
    [Color(0xFF2EC4B6), Color(0xFF22A06B)],
    [Color(0xFFF5B942), Color(0xFFFF8A3D)],
    [Color(0xFFE84393), Color(0xFF9B5CFF)],
    [Color(0xFF4A90E2), Color(0xFF50C9C3)],
  ];
  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: const Color(0xFF6B5B95).withValues(alpha: 0.08),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];
  static ThemeData get theme {
    final base = ThemeData.light();
    return base.copyWith(
      scaffoldBackgroundColor: bg,
      colorScheme: base.colorScheme.copyWith(
        primary: gold,
        secondary: gold2,
        error: err,
      ),
      textTheme: GoogleFonts.nunitoTextTheme(
        base.textTheme,
      ).apply(bodyColor: text, displayColor: text),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: text,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.baloo2(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: text,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: gold),
        ),
        hintStyle: const TextStyle(color: muted),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: card,
        labelStyle: const TextStyle(color: muted),
      ),
    );
  }

  static TextStyle display(double size, {FontWeight weight = FontWeight.w800}) {
    return GoogleFonts.baloo2(fontSize: size, fontWeight: weight, color: text);
  }

  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = text,
  }) {
    return GoogleFonts.nunito(fontSize: size, fontWeight: weight, color: color);
  }
}
