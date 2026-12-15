import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/economy_catalog.dart';
import '../../models/store_item.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/decoration_frame.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/pro_widgets.dart';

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
    final items = EconomyCatalog.storeItemsFor(_tab);
    final ownedItems = EconomyCatalog.storeItems
        .where((item) => state.ownedStoreItems.contains(item.id))
        .toList();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        title: const Text('Store'),
        actions: [
          IconButton(
            tooltip: 'Exhibits',
            icon: const Icon(Icons.shopping_bag_outlined),
            onPressed: () => setState(() => _subTab = 'Exhibits'),
          ),
        ],
      ),
      body: ProBackground(
        child: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Row(
                children: _tabs.map((t) {
                  final selected = _tab == t;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _tabChip(
                      label: t,
                      selected: selected,
                      selectedGradient: AppTheme.brandGradient,
                      selectedTextColor: Colors.white,
                      onTap: () => setState(() => _tab = t),
                    ),
                  );
                }).toList(),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Row(
                children: _subTabs.map((t) {
                  final selected = _subTab == t;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _tabChip(
                      label: t,
                      selected: selected,
                      selectedGradient: AppTheme.goldGradient,
                      selectedTextColor: AppTheme.darkText,
                      compact: true,
                      onTap: () => setState(() => _subTab = t),
                    ),
                  );
                }).toList(),
              ),
            ),
            Expanded(
              child: _subTab == 'Sell'
                  ? _grid(items)
                  : _subTab == 'Exhibits' && ownedItems.isNotEmpty
                  ? _grid(ownedItems)
                  : LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: ProEmptyState(
                            icon: _subTab == 'Exhibits'
                                ? Icons.store
                                : Icons.tune,
                            title: _subTab == 'Exhibits'
                                ? 'Nothing on display yet'
                                : _customRequests.isEmpty
                                ? 'No custom items yet'
                                : 'Custom requests',
                            subtitle: _subTab == 'Exhibits'
                                ? 'Items you buy or rent appear here.'
                                : _customRequests.isEmpty
                                ? 'Request a custom item for your profile or room.'
                                : _customRequests.join('\n'),
                            action: _subTab == 'Custom'
                                ? GoldButton(
                                    label: 'Request custom item',
                                    onPressed: () => _customSheet(context),
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabChip({
    required String label,
    required bool selected,
    required Gradient selectedGradient,
    required Color selectedTextColor,
    required VoidCallback onTap,
    bool compact = false,
  }) {
    final radius = BorderRadius.circular(999);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          constraints: BoxConstraints(minHeight: compact ? 38 : 42),
          padding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: compact ? 8 : 10,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: selected ? selectedGradient : null,
            color: selected ? null : AppTheme.card,
            borderRadius: radius,
            border: Border.all(
              color: selected
                  ? Colors.white.withValues(alpha: 0.55)
                  : AppTheme.line,
            ),
            boxShadow: selected ? AppTheme.cardShadow : null,
          ),
          child: Text(
            label,
            maxLines: 1,
            style: AppTheme.body(
              13.5,
              weight: selected ? FontWeight.w800 : FontWeight.w700,
              color: selected ? selectedTextColor : AppTheme.muted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _grid(List<StoreItem> items) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = width >= 720
            ? 5
            : width >= 520
            ? 4
            : 3;
        // Taller cells on narrow screens / large text so the name and price
        // rows never squeeze the preview area into an overflow.
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        final childAspectRatio = textScale > 1.15
            ? 0.66
            : width < 340
            ? 0.72
            : 0.76;
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 12,
            mainAxisSpacing: 14,
            childAspectRatio: childAspectRatio,
          ),
          itemCount: items.length,
          itemBuilder: (_, i) => _itemTile(context, items[i]),
        );
      },
    );
  }

  Widget _itemTile(BuildContext context, StoreItem item) {
    final state = context.watch<AppState>();
    final owned = state.ownedStoreItems.contains(item.id);
    return ProCard(
      onTap: () => _itemSheet(context, item),
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    item.colors[0].withValues(alpha: 0.22),
                    item.colors[1].withValues(alpha: 0.34),
                  ],
                ),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                border: Border.all(color: Colors.white.withValues(alpha: 0.65)),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      // DecorationPreview has fixed intrinsic sizes (up to
                      // 88x82 for Mic Wave); scale it down to the cell on
                      // narrow screens instead of clipping/overflowing.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: DecorationPreview(
                          item: item,
                          sampleAvatar: AvatarWidget(user: state.me, size: 38),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppTheme.deepPurple.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: const Icon(
                        Icons.open_in_full,
                        size: 12,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (owned)
                    Positioned(
                      left: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppTheme.mint, AppTheme.ok],
                          ),
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.ok.withValues(alpha: 0.3),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          'Owned',
                          maxLines: 1,
                          style: AppTheme.body(
                            9.5,
                            weight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTheme.body(12.5, weight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.monetization_on,
                  size: 15,
                  color: AppTheme.gold,
                ),
                const SizedBox(width: 3),
                Text(
                  '${state.formatNumber(item.price)}${item.perDay ? '/7 days' : ''}',
                  maxLines: 1,
                  style: AppTheme.body(
                    12.5,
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
      isScrollControlled: true,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 140,
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.deepPurple,
                      item.colors.last.withValues(alpha: 0.72),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.deepPurple.withValues(alpha: 0.28),
                      blurRadius: 16,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Transform.scale(
                    scale: 1.35,
                    child: DecorationPreview(
                      item: item,
                      sampleAvatar: AvatarWidget(user: state.me, size: 42),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                item.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTheme.display(21),
              ),
              const SizedBox(height: 8),
              ProPill(
                label:
                    '${state.formatNumber(item.price)} coins${item.perDay ? ' / 7 days' : ''}',
                icon: Icons.monetization_on,
              ),
              const SizedBox(height: 8),
              Text(
                'Your balance: ${state.formatNumber(state.coins)} coins',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTheme.body(
                  12.5,
                  weight: FontWeight.w600,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 18),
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
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 4,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: StatefulBuilder(
            builder: (context, setSheetState) {
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const ProIconBadge(icon: Icons.tune, size: 46),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Request custom item',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.display(20),
                              ),
                              Text(
                                'Tell the Zomeo team what you want designed.',
                                style: AppTheme.body(
                                  13,
                                  weight: FontWeight.w600,
                                  color: AppTheme.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      style: AppTheme.body(14.5, weight: FontWeight.w600),
                      decoration: InputDecoration(
                        labelText: 'Item name',
                        errorText: error,
                        prefixIcon: const Icon(Icons.label_outline),
                        filled: true,
                        fillColor: AppTheme.card2,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusMd,
                          ),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusMd,
                          ),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusMd,
                          ),
                          borderSide: const BorderSide(color: AppTheme.violet),
                        ),
                      ),
                      onChanged: (value) => name = value,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      minLines: 2,
                      maxLines: 4,
                      style: AppTheme.body(14.5, weight: FontWeight.w600),
                      decoration: InputDecoration(
                        labelText: 'Design details',
                        alignLabelWithHint: true,
                        prefixIcon: const Icon(Icons.design_services_outlined),
                        filled: true,
                        fillColor: AppTheme.card2,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusMd,
                          ),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusMd,
                          ),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusMd,
                          ),
                          borderSide: const BorderSide(color: AppTheme.violet),
                        ),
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
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
