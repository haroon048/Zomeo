import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/mock_data.dart';
import '../../models/store_item.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';

class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key});
  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  String _tab = 'Car';
  String _subTab = 'Sell';
  static const _tabs = ['Car', 'Frame', 'Seat Frame', 'Mic Wave', 'Special', 'Unique ID'];
  static const _subTabs = ['Sell', 'Exhibits', 'Custom'];

  @override
  Widget build(BuildContext context) {
    final items = MockData.storeItems(_tab);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Store'),
        actions: [
          IconButton(
            icon: const Icon(Icons.shopping_bag_outlined),
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your exhibits are empty'))),
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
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
                        boxShadow: selected ? AppTheme.cardShadow : null,
                      ),
                      child: Text(
                        t,
                        style: AppTheme.body(13, weight: selected ? FontWeight.w800 : FontWeight.w600, color: selected ? AppTheme.darkText : AppTheme.muted),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: Row(
              children: _subTabs.map((t) {
                final selected = _subTab == t;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    onTap: () => setState(() => _subTab = t),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                      decoration: BoxDecoration(
                        color: selected ? AppTheme.champagne : AppTheme.card,
                        border: Border.all(color: selected ? AppTheme.gold : AppTheme.line),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        t,
                        style: AppTheme.body(13, weight: selected ? FontWeight.w800 : FontWeight.w600, color: selected ? AppTheme.darkGold : AppTheme.muted),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _subTab == 'Sell'
                ? GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 14,
                      childAspectRatio: 0.78,
                    ),
                    itemCount: items.length,
                    itemBuilder: (_, i) => _itemTile(context, items[i]),
                  )
                : Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(_subTab == 'Exhibits' ? Icons.store : Icons.tune, size: 48, color: AppTheme.gold),
                        const SizedBox(height: 10),
                        Text(_subTab == 'Exhibits' ? 'Nothing on display yet' : 'No custom items yet', style: AppTheme.display(16)),
                        const SizedBox(height: 4),
                        Text(
                          _subTab == 'Exhibits' ? 'Items you buy appear here.' : 'Custom items you design appear here.',
                          style: AppTheme.body(13, color: AppTheme.muted),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _itemTile(BuildContext context, StoreItem item) {
    return InkWell(
      onTap: () => _itemSheet(context, item),
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [item.colors[0].withOpacity(0.55), item.colors[1].withOpacity(0.75)]),
                borderRadius: BorderRadius.circular(16),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Stack(
                children: [
                  Center(child: Icon(item.icon, size: 44, color: Colors.white)),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.85), borderRadius: BorderRadius.circular(6)),
                      child: const Icon(Icons.open_in_full, size: 12, color: AppTheme.muted),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTheme.body(12, weight: FontWeight.w600)),
          const SizedBox(height: 2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.monetization_on, size: 14, color: AppTheme.gold),
              const SizedBox(width: 3),
              Text(
                '${context.read<AppState>().formatNumber(item.price)}${item.perDay ? '/day' : ''}',
                style: AppTheme.body(12, weight: FontWeight.w800, color: AppTheme.darkGold),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _itemSheet(BuildContext context, StoreItem item) {
    final state = context.read<AppState>();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 110,
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: item.colors),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(child: Icon(item.icon, size: 56, color: Colors.white)),
            ),
            const SizedBox(height: 14),
            Text(item.name, style: AppTheme.display(20)),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.monetization_on, size: 16, color: AppTheme.gold),
                const SizedBox(width: 4),
                Text(
                  '${state.formatNumber(item.price)} coins${item.perDay ? ' / day' : ''}',
                  style: AppTheme.body(14, weight: FontWeight.w800, color: AppTheme.darkGold),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('Your balance: ${state.formatNumber(state.coins)} coins', style: AppTheme.body(12, color: AppTheme.muted)),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: GoldButton(
                label: item.perDay ? 'Rent for 1 day' : 'Buy now',
                onPressed: () {
                  if (item.price > state.coins) {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Not enough coins. Recharge first.')));
                    return;
                  }
                  state.coins -= item.price;
                  state.addTransaction('${item.name} rented', -item.price);
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${item.name} ${item.perDay ? 'rented for 1 day' : 'bought'}')));
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
