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
import '../wallet/recharge_screen.dart';

/// Ayome-style store: mint shop-awning header, category chips, pale
/// Sell / Exhibits / Custom pills and a 3-column pastel card grid with a
/// bottom purchase bar for the selected item.
///
/// Prices are honest about the economy: rental items (`perDay` in the
/// catalog) are actually rented for 7 days, so they are labelled
/// "/7 days" — never "/Day".
class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key});
  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  // Mint / teal palette (Ayome store look), kept local to this screen.
  static const _teal = Color(0xFF0DBB9B);
  static const _tealDark = Color(0xFF07856F);
  static const _mintHeaderTop = Color(0xFFA9EED6);
  static const _mintHeaderBottom = Color(0xFFE2FBF1);
  static const _palePill = Color(0xFFF1F4F3);
  static const _palePillSelected = Color(0xFFD9F6EC);
  static const _priceOrange = Color(0xFFF57C00);
  static const _coinOrange = Color(0xFFFF9F1C);

  String _tab = 'Car';
  String _subTab = 'Sell';
  String? _selectedId;
  bool _busy = false;

  static const _tabs = [
    'Car',
    'Frame',
    'Seat Frame',
    'Mic Wave',
    'Entry',
    'Special',
    'Unique ID',
  ];
  static const _tabIcons = <String, IconData>{
    'Car': Icons.directions_car_filled_outlined,
    'Frame': Icons.crop_square_rounded,
    'Seat Frame': Icons.chair_outlined,
    'Mic Wave': Icons.graphic_eq_rounded,
    'Entry': Icons.auto_awesome_rounded,
    'Special': Icons.auto_awesome_outlined,
    'Unique ID': Icons.badge_outlined,
  };
  static const _subTabs = ['Sell', 'Exhibits', 'Custom'];
  final List<String> _customRequests = [];

  void _selectTab(String tab) => setState(() {
    _tab = tab;
    _selectedId = null; // fall back to the first item of the new tab
  });

  void _selectSubTab(String subTab) => setState(() {
    _subTab = subTab;
    _selectedId = null;
  });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final items = EconomyCatalog.storeItemsFor(_tab);
    final ownedItems = EconomyCatalog.storeItems
        .where((item) => state.ownedStoreItems.contains(item.id))
        .toList();

    final visibleItems = _subTab == 'Sell'
        ? items
        : _subTab == 'Exhibits'
        ? ownedItems
        : const <StoreItem>[];
    StoreItem? selected;
    for (final item in visibleItems) {
      if (item.id == _selectedId) {
        selected = item;
        break;
      }
    }
    selected ??= visibleItems.isEmpty ? null : visibleItems.first;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _header(context, ownedCount: ownedItems.length),
          _categoryChips(),
          _subTabPills(),
          Expanded(
            child: visibleItems.isNotEmpty
                ? _grid(visibleItems, selected?.id)
                : LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: ProEmptyState(
                          icon: _subTab == 'Exhibits'
                              ? Icons.store_outlined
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
          if (selected != null) _purchaseBar(context, state, selected),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- header

  Widget _header(BuildContext context, {required int ownedCount}) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_mintHeaderTop, _mintHeaderBottom],
        ),
      ),
      child: Stack(
        children: [
          // Soft decorative circles, top-right.
          Positioned(top: -34, right: -18, child: _softCircle(110)),
          Positioned(top: 26, right: 64, child: _softCircle(44)),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SafeArea(
                bottom: false,
                child: SizedBox(
                  height: 56,
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Back',
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 20,
                          color: Color(0xFF173B33),
                        ),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      Expanded(
                        child: Text(
                          'Store',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.display(
                            21,
                            color: const Color(0xFF173B33),
                          ),
                        ),
                      ),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          IconButton(
                            tooltip: 'Exhibits',
                            icon: const Icon(
                              Icons.shopping_bag_outlined,
                              size: 25,
                              color: Color(0xFF173B33),
                            ),
                            onPressed: () => _selectSubTab('Exhibits'),
                          ),
                          if (ownedCount > 0)
                            Positioned(
                              top: 4,
                              right: 2,
                              child: Container(
                                constraints: const BoxConstraints(
                                  minWidth: 17,
                                  minHeight: 17,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _priceOrange,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 1.4,
                                  ),
                                ),
                                child: Text(
                                  ownedCount > 99 ? '99+' : '$ownedCount',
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
                      const SizedBox(width: 6),
                    ],
                  ),
                ),
              ),
              // Shop-awning motif along the bottom edge of the header.
              // Tall enough that the stripe bodies read as one continuous
              // band above the scalloped hem.
              const SizedBox(
                height: 30,
                width: double.infinity,
                child: CustomPaint(painter: _AwningPainter()),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _softCircle(double size) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: 0.28),
    ),
  );

  // ------------------------------------------------------------------ chips

  Widget _categoryChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 2),
      child: Row(
        children: _tabs.map((t) {
          final selected = _tab == t;
          final radius = BorderRadius.circular(999);
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Material(
              color: Colors.transparent,
              borderRadius: radius,
              child: InkWell(
                onTap: () => _selectTab(t),
                borderRadius: radius,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 38),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    gradient: selected
                        ? const LinearGradient(
                            colors: [Color(0xFF17CBA6), _teal],
                          )
                        : null,
                    color: selected ? null : _palePill,
                    borderRadius: radius,
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: _teal.withValues(alpha: 0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _tabIcons[t],
                        size: 15,
                        color: selected
                            ? Colors.white
                            : const Color(0xFF8A9691),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        t,
                        maxLines: 1,
                        style: AppTheme.body(
                          13.5,
                          weight: selected ? FontWeight.w800 : FontWeight.w700,
                          color: selected
                              ? Colors.white
                              : const Color(0xFF4A5551),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _subTabPills() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      child: Row(
        children: _subTabs.map((t) {
          final selected = _subTab == t;
          final radius = BorderRadius.circular(999);
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Material(
              color: Colors.transparent,
              borderRadius: radius,
              child: InkWell(
                onTap: () => _selectSubTab(t),
                borderRadius: radius,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 34),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 7,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? _palePillSelected : _palePill,
                    borderRadius: radius,
                    border: Border.all(
                      color: selected
                          ? _teal.withValues(alpha: 0.45)
                          : Colors.transparent,
                    ),
                  ),
                  child: Text(
                    t,
                    maxLines: 1,
                    style: AppTheme.body(
                      13,
                      weight: selected ? FontWeight.w800 : FontWeight.w700,
                      color: selected ? _tealDark : const Color(0xFF8A9691),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ------------------------------------------------------------------- grid

  Widget _grid(List<StoreItem> items, String? selectedId) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = width >= 720
            ? 5
            : width >= 520
            ? 4
            : 3;
        // Taller cells on narrow screens / large text so the name and price
        // rows below the card never squeeze it into an overflow.
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        final childAspectRatio = textScale > 1.15
            ? 0.62
            : width < 340
            ? 0.70
            : 0.74;
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 18),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 11,
            mainAxisSpacing: 16,
            childAspectRatio: childAspectRatio,
          ),
          itemCount: items.length,
          itemBuilder: (_, i) =>
              _itemTile(context, items[i], selected: items[i].id == selectedId),
        );
      },
    );
  }

  Widget _itemTile(
    BuildContext context,
    StoreItem item, {
    required bool selected,
  }) {
    final state = context.watch<AppState>();
    final owned = state.ownedStoreItems.contains(item.id);
    final equipped = state.isEquipped(item);
    final radius = BorderRadius.circular(16);

    // Whole tile (card + name + price) selects the item; the expand icon
    // inside the card opens the preview sheet instead.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _selectedId = item.id),
      child: Column(
        children: [
          Expanded(
            child: Material(
              color: Colors.transparent,
              borderRadius: radius,
              child: InkWell(
                onTap: () => setState(() => _selectedId = item.id),
                borderRadius: radius,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    // Dark jewel card: premium frames read as luxury
                    // cosmetics, not pastel toys.
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.alphaBlend(
                          item.colors.first.withValues(alpha: 0.38),
                          const Color(0xFF141126),
                        ),
                        const Color(0xFF0D0B1E),
                        Color.alphaBlend(
                          item.colors.last.withValues(alpha: 0.45),
                          const Color(0xFF171233),
                        ),
                      ],
                    ),
                    borderRadius: radius,
                    border: Border.all(
                      color: equipped
                          ? const Color(0xFFD4AF37)
                          : selected
                          ? _teal
                          : Colors.white.withValues(alpha: 0.14),
                      width: selected ? 2.4 : 1,
                    ),
                    boxShadow: equipped || selected
                        ? [
                            BoxShadow(
                              color:
                                  (equipped ? const Color(0xFFD4AF37) : _teal)
                                      .withValues(alpha: 0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ]
                        : null,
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
                              sampleAvatar: AvatarWidget(
                                user: state.me,
                                size: 54,
                              ),
                            ),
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
                              gradient: LinearGradient(
                                colors: equipped
                                    ? const [
                                        Color(0xFFF5D76E),
                                        Color(0xFFD4AF37),
                                      ]
                                    : const [Color(0xFF17CBA6), _tealDark],
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              equipped ? 'Equipped' : 'Owned',
                              maxLines: 1,
                              style: AppTheme.body(
                                9.5,
                                weight: FontWeight.w800,
                                color: equipped
                                    ? const Color(0xFF2A1A05)
                                    : Colors.white,
                              ),
                            ),
                          ),
                        ),
                      // Expand = open the full preview / purchase sheet.
                      Positioned(
                        top: 2,
                        right: 2,
                        child: IconButton(
                          tooltip: 'Preview ${item.name}',
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(
                            minWidth: 30,
                            minHeight: 30,
                          ),
                          padding: EdgeInsets.zero,
                          icon: Icon(
                            Icons.open_in_full_rounded,
                            size: 15,
                            color: Colors.white.withValues(alpha: 0.75),
                          ),
                          onPressed: () {
                            setState(() => _selectedId = item.id);
                            _itemSheet(context, item);
                          },
                        ),
                      ),
                      if (selected)
                        const Positioned(
                          right: 6,
                          bottom: 6,
                          child: Icon(
                            Icons.check_circle_rounded,
                            size: 17,
                            color: _teal,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTheme.body(
              12.5,
              weight: selected ? FontWeight.w800 : FontWeight.w700,
              color: selected ? _tealDark : const Color(0xFF2B3532),
            ),
          ),
          const SizedBox(height: 1),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.monetization_on_rounded,
                  size: 15,
                  color: _coinOrange,
                ),
                const SizedBox(width: 3),
                Text(
                  state.formatNumber(item.price),
                  maxLines: 1,
                  style: AppTheme.body(
                    13,
                    weight: FontWeight.w800,
                    color: _priceOrange,
                  ),
                ),
                if (item.perDay)
                  Text(
                    '/7 days',
                    maxLines: 1,
                    style: AppTheme.body(
                      10.5,
                      weight: FontWeight.w700,
                      color: _priceOrange.withValues(alpha: 0.75),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------- purchase bar

  Widget _purchaseBar(BuildContext context, AppState state, StoreItem item) {
    final owned = state.ownedStoreItems.contains(item.id);
    final canEquip = owned && item.equipField.isNotEmpty;
    final equipped = state.isEquipped(item);
    final label = owned
        ? (canEquip ? (equipped ? 'Unequip' : 'Equip') : 'Owned')
        : (item.id == 'admin-dragon-frame' && !state.isAdmin
              ? 'Admin only'
              : 'Purchase');
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: Color(0xFFE7EFEC))),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              const Icon(
                Icons.monetization_on_rounded,
                size: 24,
                color: _coinOrange,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    state.formatNumber(state.coins),
                    maxLines: 1,
                    style: AppTheme.body(
                      16,
                      weight: FontWeight.w800,
                      color: const Color(0xFF2B3532),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Plus goes to the real Recharge screen (which honestly says
              // recharge is not live yet) — it never fakes a top-up.
              Material(
                color: _palePillSelected,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RechargeScreen()),
                  ),
                  child: const SizedBox(
                    width: 30,
                    height: 30,
                    child: Icon(Icons.add_rounded, size: 19, color: _tealDark),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 118,
                      maxWidth: 190,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: owned && !canEquip
                              ? null
                              : const LinearGradient(
                                  colors: [Color(0xFF17CBA6), _teal],
                                ),
                          color: owned && !canEquip ? _palePill : null,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: owned && !canEquip
                              ? null
                              : [
                                  BoxShadow(
                                    color: _teal.withValues(alpha: 0.35),
                                    blurRadius: 12,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(999),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: _busy || (owned && !canEquip)
                                ? null
                                : () => _purchaseOrEquip(item),
                            child: Center(
                              child: _busy
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.4,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTheme.body(
                                        15,
                                        weight: FontWeight.w800,
                                        color: owned && !canEquip
                                            ? const Color(0xFF8A9691)
                                            : Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Shared buy / rent / equip flow used by both the bottom purchase bar
  /// and the preview sheet. Keeps the existing economy calls exactly:
  /// owned items equip, new items are bought (rented 7 days when
  /// `perDay`) and then equipped when they have an equip field.
  Future<void> _purchaseOrEquip(
    StoreItem item, {
    VoidCallback? onSuccess,
  }) async {
    if (_busy) return;
    final state = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    if (item.id == 'admin-dragon-frame' &&
        !state.isAdmin &&
        !state.ownedStoreItems.contains(item.id)) {
      messenger.showSnackBar(
        const SnackBar(content: Text('ADMIN Dragon sirf admin ke liye hai')),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      if (state.ownedStoreItems.contains(item.id)) {
        if (item.equipField.isEmpty) {
          messenger.showSnackBar(
            SnackBar(content: Text('${item.name} is already owned')),
          );
          return;
        }
        if (state.isEquipped(item)) {
          await state.unequipStoreItem(item);
          onSuccess?.call();
          messenger.showSnackBar(
            SnackBar(content: Text('${item.name} removed')),
          );
          return;
        }
        await state.equipStoreItem(item);
        onSuccess?.call();
        messenger.showSnackBar(
          SnackBar(
            content: Text('${item.name} equipped — previous one replaced'),
          ),
        );
        return;
      }
      await state.buyStoreItem(item);
      if (item.equipField.isNotEmpty) {
        try {
          await state.equipStoreItem(item);
        } catch (_) {
          onSuccess?.call();
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                '${item.name} purchase ho gaya, equip nahi ho saka. '
                'Dobara tap karke equip karo.',
              ),
            ),
          );
          return;
        }
      }
      onSuccess?.call();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${item.name} ${item.perDay ? 'rented for 7 days and equipped' : 'bought'}',
          ),
        ),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('EconomyException: ', ''),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ------------------------------------------------------------------ sheets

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
      builder: (sheetContext) {
        final owned = state.ownedStoreItems.contains(item.id);
        return SafeArea(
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
                        const Color(0xFF173B33),
                        Color.alphaBlend(
                          item.colors.last.withValues(alpha: 0.65),
                          const Color(0xFF0B2E28),
                        ),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    boxShadow: [
                      BoxShadow(
                        color: _tealDark.withValues(alpha: 0.28),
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
                        sampleAvatar: AvatarWidget(user: state.me, size: 56),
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
                  icon: Icons.monetization_on_rounded,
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
                    label: owned
                        ? (item.equipField.isEmpty
                              ? 'Owned'
                              : state.isEquipped(item)
                              ? 'Unequip'
                              : 'Equip now')
                        : item.perDay
                        ? 'Rent for 7 days'
                        : 'Buy now',
                    onPressed: owned && item.equipField.isEmpty
                        ? null
                        : () => _purchaseOrEquip(
                            item,
                            onSuccess: () {
                              if (sheetContext.mounted) {
                                Navigator.of(sheetContext).pop();
                              }
                            },
                          ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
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

/// Alternating teal / pale-mint shop-awning stripes with a scalloped
/// hem, drawn along the bottom edge of the mint header.
///
/// The pale stripes are mint, never white: white stripes vanished into
/// the white page below, leaving the teal scallops looking like broken,
/// disjointed semicircles. Stripes divide the width exactly so the band
/// starts and ends flush with the screen edges, and a soft shadow under
/// the hem lifts the whole awning off the page as one piece.
class _AwningPainter extends CustomPainter {
  const _AwningPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Whole stripes only, flush with both edges.
    final stripeCount = (size.width / 36).round().clamp(8, 16);
    final stripeWidth = size.width / stripeCount;
    final hemRadius = stripeWidth / 2;
    final stripeHeight = size.height - hemRadius;
    final teal = Paint()..color = const Color(0xFF10BFA0);
    final mint = Paint()..color = const Color(0xFFCFF3E4);
    final shadow = Paint()
      ..color = const Color(0xFF07856F).withValues(alpha: 0.18);
    final hemOutline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFF07856F).withValues(alpha: 0.22);

    for (var index = 0; index < stripeCount; index++) {
      final x = index * stripeWidth;
      final paint = index.isEven ? teal : mint;
      final hemRect = Rect.fromCircle(
        center: Offset(x + hemRadius, stripeHeight),
        radius: hemRadius,
      );
      // Soft shadow first, slightly below the hem.
      canvas.drawArc(
        hemRect.shift(const Offset(0, 2.5)),
        0,
        3.141592653589793,
        true,
        shadow,
      );
      // Stripe body.
      canvas.drawRect(
        Rect.fromLTWH(x, 0, stripeWidth + 0.5, stripeHeight + 1),
        paint,
      );
      // Scalloped hem: a semicircle hanging below the stripe, outlined
      // so pale stripes stay visible against the white page.
      canvas.drawArc(hemRect, 0, 3.141592653589793, true, paint);
      canvas.drawArc(hemRect, 0, 3.141592653589793, false, hemOutline);
    }
    // Clean top edge where the awning meets the mint header.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, 1.5),
      Paint()..color = const Color(0xFF07856F).withValues(alpha: 0.15),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
