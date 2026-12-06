import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/mock_data.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';

class MyDressScreen extends StatefulWidget {
  const MyDressScreen({super.key});
  @override
  State<MyDressScreen> createState() => _MyDressScreenState();
}

class _MyDressScreenState extends State<MyDressScreen> {
  String _using = 'Golden SUV';
  String _tab = 'Cars';
  static const _tabs = ['Cars', 'Frames', 'Seat Frames', 'Mic Waves'];

  List<Map<String, dynamic>> _itemsFor(String tab) {
    switch (tab) {
      case 'Frames':
        return MockData.storeItems('Frame').take(3).map((i) => {'name': i.name, 'price': i.price, 'icon': i.icon, 'colors': i.colors}).toList();
      case 'Seat Frames':
        return MockData.storeItems('Seat Frame').take(2).map((i) => {'name': i.name, 'price': i.price, 'icon': i.icon, 'colors': i.colors}).toList();
      case 'Mic Waves':
        return MockData.storeItems('Mic Wave').take(2).map((i) => {'name': i.name, 'price': i.price, 'icon': i.icon, 'colors': i.colors}).toList();
      default:
        return MockData.storeItems('Car').take(4).map((i) => {'name': i.name, 'price': i.price, 'icon': i.icon, 'colors': i.colors}).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _itemsFor(_tab);
    return Scaffold(
      appBar: AppBar(title: const Text('My dress')),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: _tabs.map((t) {
                final selected = _tab == t;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    onTap: () => setState(() => _tab = t),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                      decoration: BoxDecoration(
                        gradient: selected ? AppTheme.goldGradient : null,
                        color: selected ? null : AppTheme.card,
                        border: Border.all(color: selected ? Colors.transparent : AppTheme.line),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(t, style: AppTheme.body(13, weight: selected ? FontWeight.w800 : FontWeight.w600, color: selected ? AppTheme.darkText : AppTheme.muted)),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 14,
                childAspectRatio: 0.78,
              ),
              itemCount: items.length,
              itemBuilder: (_, i) {
                final item = items[i];
                final name = item['name'] as String;
                final using = _using == name;
                return InkWell(
                  onTap: () {
                    setState(() => _using = name);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Now using $name')));
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Column(
                    children: [
                      Expanded(
                        child: Stack(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [((item['colors'] as List).first as Color).withValues(alpha: 0.55), ((item['colors'] as List).last as Color).withValues(alpha: 0.75)],
                                ),
                                border: Border.all(color: using ? AppTheme.gold : Colors.transparent, width: 2),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: AppTheme.cardShadow,
                              ),
                              child: Center(child: Icon(item['icon'] as IconData, size: 44, color: Colors.white)),
                            ),
                            if (using)
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(color: AppTheme.gold, borderRadius: BorderRadius.circular(999)),
                                  child: Text('Using', style: AppTheme.body(10, weight: FontWeight.w800, color: AppTheme.darkText)),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTheme.body(12, weight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(
                        '${context.read<AppState>().formatNumber(item['price'] as int)}/day',
                        style: AppTheme.body(11, color: AppTheme.muted),
                      ),
                    ],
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
