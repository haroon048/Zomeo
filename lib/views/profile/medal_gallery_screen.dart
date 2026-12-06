import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../theme/app_theme.dart';

class MedalGalleryScreen extends StatelessWidget {
  const MedalGalleryScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final medals = MockData.medals;
    final earned = medals.where((m) => m['locked'] == false).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Medal gallery')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text('$earned of ${medals.length} medals earned', style: AppTheme.body(14, weight: FontWeight.w700, color: AppTheme.darkGold)),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 14,
                childAspectRatio: 0.82,
              ),
              itemCount: medals.length,
              itemBuilder: (_, i) {
                final m = medals[i];
                final locked = m['locked'] == true;
                return InkWell(
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(locked ? '${m['name']}: ${m['desc']}' : '${m['name']} earned: ${m['desc']}')),
                  ),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.card,
                      border: Border.all(color: locked ? AppTheme.line : AppTheme.gold),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: locked
                                ? const LinearGradient(colors: [Color(0xFFB0B0B0), Color(0xFF8A8A93)])
                                : AppTheme.goldGradient,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(locked ? Icons.lock : m['icon'] as IconData, size: 26, color: Colors.white),
                        ),
                        const SizedBox(height: 8),
                        Text(m['name'] as String, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTheme.body(12, weight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(
                          locked ? 'Locked' : 'Earned',
                          style: AppTheme.body(11, weight: FontWeight.w600, color: locked ? AppTheme.muted : AppTheme.ok),
                        ),
                      ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
