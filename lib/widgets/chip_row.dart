import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ChipRow extends StatelessWidget {
  final List<String> items;
  final String selected;
  final ValueChanged<String> onSelected;
  const ChipRow({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
  });
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: items.map((c) {
          final on = c == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(c),
              selected: on,
              showCheckmark: false,
              onSelected: (_) => onSelected(c),
              selectedColor: AppTheme.selection,
              backgroundColor: AppTheme.card,
              labelStyle: AppTheme.body(
                13,
                weight: on ? FontWeight.w700 : FontWeight.w500,
                color: on ? AppTheme.darkText : AppTheme.muted,
              ),
              side: BorderSide(color: on ? AppTheme.gold : AppTheme.line),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
