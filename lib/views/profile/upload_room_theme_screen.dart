import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';

class UploadRoomThemeScreen extends StatefulWidget {
  const UploadRoomThemeScreen({super.key});
  @override
  State<UploadRoomThemeScreen> createState() => _UploadRoomThemeScreenState();
}

class _UploadRoomThemeScreenState extends State<UploadRoomThemeScreen> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final themes = MockData.roomThemes;
    return Scaffold(
      appBar: AppBar(title: const Text('Upload room theme')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              'Pick a theme for your room. It shows behind the mic seats when people join.',
              style: AppTheme.body(13, color: AppTheme.muted),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              itemCount: themes.length,
              itemBuilder: (_, i) {
                final t = themes[i];
                final selected = _selected == i;
                final colors = (t['colors'] as List).map((c) => Color(c as int)).toList();
                return InkWell(
                  onTap: () => setState(() => _selected = i),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 96,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
                      border: Border.all(color: selected ? AppTheme.gold : Colors.transparent, width: 2.5),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          left: 16,
                          bottom: 14,
                          child: Text(t['name'] as String, style: AppTheme.display(18).copyWith(color: Colors.white)),
                        ),
                        if (selected)
                          Positioned(
                            right: 14,
                            top: 14,
                            child: Container(
                              width: 28,
                              height: 28,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(color: AppTheme.gold, shape: BoxShape.circle),
                              child: const Icon(Icons.check, size: 16, color: AppTheme.darkText),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: GoldButton(
                label: 'Save theme',
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${themes[_selected]['name']} theme saved')),
                  );
                  Navigator.of(context).pop();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
