import 'package:flutter/material.dart';

class AppTheme {
  static const String displayFont = 'Baloo2';
  static const String bodyFont = 'Nunito';
  static const Color bg = Color(0xFFF6F3FB);
  static const double radiusLg = 20;
  static const double radiusMd = 16;
  static const double pagePadding = 16;
  static const Color card = Colors.white;
  static const Color card2 = Color(0xFFF1ECF7);
  static const Color line = Color(0xFFE8E2F0);
  static const Color gold = Color(0xFFD9A514);
  static const Color gold2 = Color(0xFFE8B923);
  static const Color darkGold = Color(0xFF9A7408);
  static const Color champagne = Color(0xFFF7E7CE);
  static const Color text = Color(0xFF1A1A1A);
  static const Color muted = Color(0xFF7C7690);
  static const Color ink = Color(0xFF241243);
  static const Color deepPurple = Color(0xFF2A1458);
  static const Color violet = Color(0xFF6D28D9);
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
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2A1458), Color(0xFF6D28D9), Color(0xFFE84393)],
  );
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
      color: const Color(0xFF4B2E83).withValues(alpha: 0.10),
      blurRadius: 18,
      offset: const Offset(0, 7),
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
      textTheme: _textTheme(base.textTheme),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: text,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: const TextStyle(
          fontFamily: displayFont,
          fontSize: 19,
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
        hintStyle: const TextStyle(fontFamily: bodyFont, color: muted),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: const BorderSide(color: line),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: violet,
        textColor: text,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
        ),
        titleTextStyle: const TextStyle(
          fontFamily: bodyFont,
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: text,
        ),
        subtitleTextStyle: const TextStyle(
          fontFamily: bodyFont,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: muted,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: deepPurple,
        unselectedLabelColor: muted,
        labelStyle: const TextStyle(
          fontFamily: displayFont,
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: bodyFont,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
        indicator: const UnderlineTabIndicator(
          borderSide: BorderSide(color: pink, width: 3),
          insets: EdgeInsets.symmetric(horizontal: 18),
        ),
        dividerColor: Colors.transparent,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: violet,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(
            fontFamily: displayFont,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: violet,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(
            fontFamily: displayFont,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: deepPurple,
          side: const BorderSide(color: line),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(
            fontFamily: displayFont,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: violet,
          textStyle: const TextStyle(
            fontFamily: displayFont,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: pink,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: const TextStyle(
          fontFamily: displayFont,
          fontSize: 19,
          fontWeight: FontWeight.w800,
          color: text,
        ),
        contentTextStyle: const TextStyle(
          fontFamily: bodyFont,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: muted,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        showDragHandle: true,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: deepPurple,
        contentTextStyle: const TextStyle(
          fontFamily: bodyFont,
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dividerTheme: const DividerThemeData(color: line, thickness: 1, space: 1),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: violet),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? Colors.white : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? mint : null,
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: card,
        labelStyle: const TextStyle(fontFamily: bodyFont, color: muted),
      ),
    );
  }

  static TextTheme _textTheme(TextTheme base) {
    TextStyle baloo(TextStyle? s) =>
        (s ?? const TextStyle()).copyWith(fontFamily: displayFont, color: text);
    TextStyle nunito(TextStyle? s) =>
        (s ?? const TextStyle()).copyWith(fontFamily: bodyFont, color: text);
    return TextTheme(
      displayLarge: baloo(base.displayLarge),
      displayMedium: baloo(base.displayMedium),
      displaySmall: baloo(base.displaySmall),
      headlineLarge: baloo(base.headlineLarge),
      headlineMedium: baloo(base.headlineMedium),
      headlineSmall: baloo(base.headlineSmall),
      titleLarge: baloo(base.titleLarge),
      titleMedium: baloo(base.titleMedium),
      titleSmall: baloo(base.titleSmall),
      bodyLarge: nunito(base.bodyLarge),
      bodyMedium: nunito(base.bodyMedium),
      bodySmall: nunito(base.bodySmall),
      labelLarge: nunito(base.labelLarge),
      labelMedium: nunito(base.labelMedium),
      labelSmall: nunito(base.labelSmall),
    );
  }

  static TextStyle display(
    double size, {
    FontWeight weight = FontWeight.w800,
    Color color = text,
  }) {
    return TextStyle(
      fontFamily: displayFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
    );
  }

  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = text,
  }) {
    return TextStyle(
      fontFamily: weight.value >= FontWeight.w800.value
          ? displayFont
          : bodyFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
    );
  }
}
