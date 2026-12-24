import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/theme/app_theme.dart';

void main() {
  test('selection colour is professional antique gold everywhere', () {
    const professional = Color(0xFFD4AF37);
    final theme = AppTheme.theme;

    expect(AppTheme.selection, professional);
    expect(theme.colorScheme.secondary, professional);
    expect(theme.colorScheme.secondaryContainer, professional);
    expect(theme.chipTheme.selectedColor, professional);
    expect(theme.chipTheme.checkmarkColor, AppTheme.darkText);
    expect(theme.tabBarTheme.labelColor, professional);
    expect(theme.textSelectionTheme.cursorColor, professional);
    expect(theme.textSelectionTheme.selectionHandleColor, professional);
    expect(
      theme.checkboxTheme.fillColor!.resolve({WidgetState.selected}),
      professional,
    );
    expect(
      theme.radioTheme.fillColor!.resolve({WidgetState.selected}),
      professional,
    );
    expect(
      theme.segmentedButtonTheme.style!.backgroundColor!.resolve({
        WidgetState.selected,
      }),
      professional,
    );
    expect(
      theme.navigationBarTheme.indicatorColor,
      professional.withValues(alpha: 0.22),
    );
  });

  test('no bright yellow selection colour remains in app controls', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    const brightSelection = [
      'selectedColor: const Color(0xFFFFC400)',
      'selectedColor: AppTheme.gold,',
      'selectedColor: AppTheme.gold2,',
      'activeThumbColor: const Color(0xFFFFC400)',
      'selected ? const Color(0xFFFFC400)',
      'selected ? const Color(0xFFFFC107)',
      'selected ? const Color(0xFFFFD54F)',
      'selected ? const Color(0xFFFFC312)',
      'active ? const Color(0xFFFFC312)',
    ];

    for (final file in files) {
      final source = file.readAsStringSync();
      for (final pattern in brightSelection) {
        expect(
          source.contains(pattern),
          isFalse,
          reason: '${file.path} still uses bright yellow selection: $pattern',
        );
      }
      if (file.path.contains('lib/views/admin/')) {
        expect(
          source.contains('0xFFFFC400'),
          isFalse,
          reason: '${file.path} still uses bright yellow panel colour',
        );
      }
    }
  });
}
