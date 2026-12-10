import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/mock_data.dart';
import '../../models/store_item.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/decoration_frame.dart';
import '../../widgets/gold_button.dart';

class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key});
  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  String _tab = 'Car';
  String _subTab = 'Sell';
  static const _tabs = [
    'Car',
    'Frame',
    'Seat Frame',
    'Mic Wave',
    'Special',
    'Unique ID',
  ];
  static const _subTabs = ['Sell', 'Exhibits', 'Custom'];
  final List<String> _customRequests = [];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final items = MockData.storeItems(_tab);
    final ownedItems = _tabs
        .expand(MockData.storeItems)
        .where((item) => state.ownedStoreItems.contains(item.id))
        .toList();
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppTheme.mintPale,
        foregroundColor: AppTheme.text,
        elevation: 0,
        title: const Text('Store'),
        actions: [
          IconButton(
            icon: const Icon(Icons.shopping_bag_outlined),
            onPressed: () => setState(() => _subTab = 'Exhibits'),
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppTheme.mint
                            : const Color(0xFFF0F4F1),
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: selected ? AppTheme.cardShadow : null,
                      ),
                      child: Text(
                        t,
                        style: AppTheme.body(
                          13,
                          weight: selected ? FontWeight.w800 : FontWeight.w600,
                          color: selected ? Colors.white : AppTheme.muted,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFFDFF8FF)
                            : const Color(0xFFF3F5F9),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        t,
                        style: AppTheme.body(
                          13,
                          weight: selected ? FontWeight.w800 : FontWeight.w600,
                          color: selected
                              ? const Color(0xFF159A8C)
                              : AppTheme.muted,
                        ),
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
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 14,
                          childAspectRatio: 0.78,
                        ),
                    itemCount: items.length,
                    itemBuilder: (_, i) => _itemTile(context, items[i]),
                  )
                : _subTab == 'Exhibits' && ownedItems.isNotEmpty
                ? GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 14,
                          childAspectRatio: 0.78,
                        ),
                    itemCount: ownedItems.length,
                    itemBuilder: (_, i) => _itemTile(context, ownedItems[i]),
                  )
                : Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _subTab == 'Exhibits' ? Icons.store : Icons.tune,
                            size: 48,
                            color: AppTheme.gold,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _subTab == 'Exhibits'
                                ? 'Nothing on display yet'
                                : _customRequests.isEmpty
                                ? 'No custom items yet'
                                : 'Custom requests',
                            style: AppTheme.display(16),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _subTab == 'Exhibits'
                                ? 'Items you buy or rent appear here.'
                                : _customRequests.isEmpty
                                ? 'Request a custom item for your profile or room.'
                                : _customRequests.join('\n'),
                            textAlign: TextAlign.center,
                            style: AppTheme.body(13, color: AppTheme.muted),
                          ),
                          if (_subTab == 'Custom') ...[
                            const SizedBox(height: 16),
                            GoldButton(
                              label: 'Request custom item',
                              onPressed: () => _customSheet(context),
                            ),
                          ],
                        ],
                      ),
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
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    item.colors[0].withValues(alpha: 0.16),
                    item.colors[1].withValues(alpha: 0.24),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                children: [
                  Center(
                    child: DecorationPreview(
                      item: item,
                      sampleAvatar: AvatarWidget(
                        user: context.watch<AppState>().me,
                        size: 38,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF9AA0A6),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.open_in_full,
                        size: 12,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (context.watch<AppState>().ownedStoreItems.contains(
                    item.id,
                  ))
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.ok,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Owned',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.body(12, weight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.monetization_on,
                  size: 14,
                  color: AppTheme.gold,
                ),
                const SizedBox(width: 3),
                Text(
                  '${context.read<AppState>().formatNumber(item.price)}${item.perDay ? '/7 days' : ''}',
                  style: AppTheme.body(
                    12,
                    weight: FontWeight.w800,
                    color: AppTheme.darkGold,
                  ),
                ),
              ],
            ),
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 128,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFF241332),
                    item.colors.last.withValues(alpha: 0.72),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Transform.scale(
                  scale: 1.35,
                  child: DecorationPreview(
                    item: item,
                    sampleAvatar: AvatarWidget(user: state.me, size: 42),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(item.name, style: AppTheme.display(20)),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.monetization_on,
                  size: 16,
                  color: AppTheme.gold,
                ),
                const SizedBox(width: 4),
                Text(
                  '${state.formatNumber(item.price)} coins${item.perDay ? ' / 7 days' : ''}',
                  style: AppTheme.body(
                    14,
                    weight: FontWeight.w800,
                    color: AppTheme.darkGold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Your balance: ${state.formatNumber(state.coins)} coins',
              style: AppTheme.body(12, color: AppTheme.muted),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: GoldButton(
                label: state.ownedStoreItems.contains(item.id)
                    ? (item.equipField.isEmpty ? 'Owned' : 'Equip now')
                    : item.perDay
                    ? 'Rent for 7 days'
                    : 'Buy now',
                onPressed: () async {
                  try {
                    if (state.ownedStoreItems.contains(item.id)) {
                      if (item.equipField.isNotEmpty) {
                        await state.equipStoreItem(item);
                      }
                      if (!context.mounted) return;
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${item.name} equipped')),
                      );
                      return;
                    }
                    await state.buyStoreItem(item);
                    if (item.equipField.isNotEmpty) {
                      await state.equipStoreItem(item);
                    }
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '${item.name} ${item.perDay ? 'rented for 7 days and equipped' : 'bought'}',
                        ),
                      ),
                    );
                  } catch (error) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          error.toString().replaceFirst(
                            'EconomyException: ',
                            '',
                          ),
                        ),
                      ),
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _customSheet(BuildContext context) {
    var name = '';
    var details = '';
    String? error;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: StatefulBuilder(
            builder: (context, setSheetState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Request custom item', style: AppTheme.display(20)),
                  const SizedBox(height: 4),
                  Text(
                    'Tell the Zomeo team what you want designed.',
                    style: AppTheme.body(13, color: AppTheme.muted),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    decoration: InputDecoration(
                      labelText: 'Item name',
                      errorText: error,
                    ),
                    onChanged: (value) => name = value,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Design details',
                    ),
                    onChanged: (value) => details = value,
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: GoldButton(
                      label: 'Submit request',
                      onPressed: () {
                        if (name.trim().length < 3) {
                          setSheetState(() => error = 'Enter an item name.');
                          return;
                        }
                        setState(() {
                          _customRequests.add(
                            details.trim().isEmpty
                                ? name.trim()
                                : '${name.trim()} — ${details.trim()}',
                          );
                        });
                        Navigator.of(sheetContext).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Custom item request submitted'),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
