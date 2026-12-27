import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/economy_catalog.dart';
import '../../models/store_item.dart';
import '../../providers/app_state.dart';
import '../../services/error_text.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/decoration_frame.dart';
import '../../widgets/pro_widgets.dart';
import '../store/store_screen.dart';
import '../../widgets/app_popup.dart';

class MyDressScreen extends StatefulWidget {
  const MyDressScreen({super.key});
  @override
  State<MyDressScreen> createState() => _MyDressScreenState();
}

class _MyDressScreenState extends State<MyDressScreen> {
  String _tab = 'Cars';
  static const _tabs = ['Cars', 'Frames', 'Mic Waves', 'Entry'];

  String _category(String tab) {
    switch (tab) {
      case 'Frames':
        return 'Frame';
      case 'Mic Waves':
        return 'Mic Wave';
      case 'Entry':
        return 'Entry';
      default:
        return 'Car';
    }
  }

  bool _isEquipped(AppState state, StoreItem item) {
    final profile = state.myProfile;
    if (profile == null) return false;
    switch (item.equipField) {
      case 'equippedFrameId':
        return profile.equippedFrameId == item.id;
      case 'equippedSeatFrameId':
        return profile.equippedSeatFrameId == item.id;
      case 'equippedMicWaveId':
        return profile.equippedMicWaveId == item.id;
      case 'equippedVehicleId':
        return profile.equippedVehicleId == item.id;
      case 'equippedEntryId':
        return profile.equippedEntryId == item.id;
      default:
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    // Grant-only frames (OFFICIAL, OWNER, role frames) never
    // appear in the Store, but once granted/equipped they must
    // show in My Dress with their original name so the owner
    // can see and unequip them. Only owned/equipped ones join
    // the list; unowned grant-only frames stay hidden.
    final category = _category(_tab);
    final items = [
      ...EconomyCatalog.storeItemsFor(category),
      for (final item in EconomyCatalog.storeItems)
        if (item.category == category &&
            !EconomyCatalog.storeItemsFor(category).contains(item) &&
            (state.ownedStoreItems.contains(item.id) ||
                _isEquipped(state, item)))
          item,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('My dress')),
      body: ProBackground(
        child: Column(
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          gradient: selected
                              ? AppTheme.selectionGradient
                              : null,
                          color: selected ? null : AppTheme.card,
                          border: Border.all(
                            color: selected
                                ? Colors.transparent
                                : AppTheme.line,
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          t,
                          style: AppTheme.body(
                            13,
                            weight: selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: selected
                                ? AppTheme.darkText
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
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 14,
                  childAspectRatio: 0.72,
                ),
                itemCount: items.length,
                itemBuilder: (_, i) {
                  final item = items[i];
                  final owned = state.ownedStoreItems.contains(item.id);
                  final using = _isEquipped(state, item);
                  final inventory = state.inventoryItems
                      .where((entry) => entry.itemId == item.id)
                      .firstOrNull;
                  return InkWell(
                    onTap: () async {
                      // An equipped frame can always be removed
                      // from My Dress, including a panel-granted
                      // official frame whose inventory entry has
                      // expired or is missing. Only equipping a
                      // frame the ID does not own goes to Store.
                      if (!owned && !using) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const StoreScreen(),
                          ),
                        );
                        return;
                      }
                      try {
                        if (using) {
                          await state.unequipStoreItem(item);
                        } else {
                          await state.equipStoreItem(item);
                        }
                        if (!context.mounted) return;
                        AppPopup.show(
                          context,
                          using
                              ? '${item.name} removed'
                              : 'Now using ${item.name}',
                        );
                      } catch (error) {
                        if (!context.mounted) return;
                        AppPopup.show(
                          context,
                          friendlyErrorText('Item could not update', error),
                        );
                      }
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Column(
                      children: [
                        Expanded(
                          child: Stack(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  // Clean uniform deep-red card,
                                  // same as Store: exact frame art
                                  // with no colour tint behind it.
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFF2B0B10),
                                      Color(0xFF180307),
                                      Color(0xFF3D1016),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: using
                                        ? AppTheme.gold
                                        : Colors.white.withValues(alpha: 0.14),
                                    width: using ? 2 : 1,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: AppTheme.cardShadow,
                                ),
                                child: Center(
                                  child: DecorationPreview(
                                    item: item,
                                    sampleAvatar: AvatarWidget(
                                      user: state.me,
                                      size: 50,
                                    ),
                                  ),
                                ),
                              ),
                              if (!owned)
                                Positioned(
                                  top: 8,
                                  left: 8,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.45,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.lock,
                                      size: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              if (using || owned)
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.gold,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      using ? 'Equipped' : 'Owned',
                                      style: AppTheme.body(
                                        10,
                                        weight: FontWeight.w800,
                                        color: AppTheme.darkText,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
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
                        Text(
                          owned
                              ? (inventory?.expiresAt == null
                                    ? 'Permanent'
                                    : 'Expires ${inventory!.expiresAt!.day}/${inventory.expiresAt!.month}')
                              : '${state.formatNumber(item.price)}/7 days',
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
      ),
    );
  }
}
