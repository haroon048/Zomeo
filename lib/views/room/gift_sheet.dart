import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/gift_model.dart';
import '../../models/room_member.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../profile/my_dress_screen.dart';
import '../wallet/recharge_screen.dart';

const _panelBg = Color(0xFF0D1226);
const _teal = Color(0xFF2DD4BF);
const _sendBlue = Color(0xFF38BDF8);

class GiftSheet extends StatefulWidget {
  final String targetUid;
  final String targetName;
  const GiftSheet({
    super.key,
    required this.targetUid,
    required this.targetName,
  });
  @override
  State<GiftSheet> createState() => _GiftSheetState();
}

class _GiftSheetState extends State<GiftSheet> {
  String _category = 'Popular';
  String? _recipientUid;
  String? _error;
  bool _sending = false;
  int? _expPopup;

  static const _tabs = ['Popular', 'Lucky', 'Couple', 'RelationShip'];
  static const _quantities = [1, 7, 10, 99, 520, 1314];

  @override
  void initState() {
    super.initState();
    _recipientUid = widget.targetUid;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final gifts = state.gifts.where((g) => g.category == _category).toList();
    final selected =
        state.selectedGiftIndex != null &&
            state.selectedGiftIndex! < state.gifts.length
        ? state.gifts[state.selectedGiftIndex!]
        : null;
    final total = selected == null ? 0 : selected.price * state.giftQuantity;
    final seated =
        state.roomMembers
            .where(
              (m) => m.online && m.seatIndex >= 0 && m.uid != state.authUid,
            )
            .toList()
          ..sort((a, b) => a.seatIndex.compareTo(b.seatIndex));
    RoomMember? recipient;
    for (final m in seated) {
      if (m.uid == _recipientUid) recipient = m;
    }
    final recipientUid = recipient?.uid ?? widget.targetUid;
    final recipientName = recipient?.nickname ?? widget.targetName;
    final level = state.myProfile?.level ?? 1;
    final exp = state.wallet?.totalGiftSent ?? 0;
    final levelSpan = math.max(1000, level * 10000);
    final expInLevel = exp % levelSpan;
    final expLeft = levelSpan - expInLevel;

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.62,
      decoration: const BoxDecoration(
        color: _panelBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Lv.$level',
                          style: AppTheme.body(
                            14,
                            weight: FontWeight.w800,
                            color: const Color(0xFFFFB020),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Lv.${level + 1}',
                          style: AppTheme.body(
                            14,
                            weight: FontWeight.w800,
                            color: const Color(0xFFFFB020),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: Colors.white54,
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: (expInLevel / levelSpan).clamp(0.02, 1),
                        minHeight: 5,
                        backgroundColor: Colors.white24,
                        valueColor: const AlwaysStoppedAnimation(
                          Color(0xFFFF5A3C),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$expLeft Exp lefts to the next level',
                      style: AppTheme.body(11, color: Colors.white54),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 52,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _collapseButton(),
                          const SizedBox(width: 10),
                          if (seated.isEmpty)
                            _recipientChip(
                              name: widget.targetName,
                              seat: null,
                              avatarUrl: '',
                              selected: true,
                              onTap: () {},
                            ),
                          for (final m in seated) ...[
                            _recipientChip(
                              name: m.nickname,
                              seat: m.seatIndex + 1,
                              avatarUrl: m.avatarUrl,
                              selected: m.uid == recipientUid,
                              onTap: () =>
                                  setState(() => _recipientUid = m.uid),
                            ),
                            const SizedBox(width: 10),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final tab in _tabs)
                          Padding(
                            padding: const EdgeInsets.only(right: 18),
                            child: GestureDetector(
                              onTap: () => setState(() {
                                _category = tab;
                                state.selectedGiftIndex = null;
                              }),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    tab,
                                    style: AppTheme.body(
                                      15,
                                      weight: _category == tab
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: _category == tab
                                          ? _teal
                                          : Colors.white70,
                                    ),
                                  ),
                                  if (tab == 'Popular')
                                    Icon(
                                      Icons.swap_vert,
                                      size: 14,
                                      color: _category == tab
                                          ? _teal
                                          : Colors.white54,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        const Spacer(),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            Icons.shopping_bag_outlined,
                            color: Colors.white70,
                            size: 20,
                          ),
                          tooltip: 'My bag',
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const MyDressScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    childAspectRatio: 0.72,
                  ),
                  itemCount: gifts.length,
                  itemBuilder: (_, i) {
                    final g = gifts[i];
                    final idx = state.gifts.indexOf(g);
                    final on = state.selectedGiftIndex == idx;
                    return _giftCell(state, g, on, () {
                      setState(() {
                        state.selectedGiftIndex = idx;
                        _error = null;
                      });
                    });
                  },
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                  child: Text(
                    _error!,
                    style: AppTheme.body(12, color: const Color(0xFFFF7A7A)),
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  6,
                  16,
                  12 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.monetization_on,
                      size: 20,
                      color: Color(0xFFFFC107),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      state.formatNumber(state.coins),
                      style: AppTheme.body(
                        15,
                        weight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.chevron_right,
                        color: Colors.white70,
                        size: 20,
                      ),
                      tooltip: 'Recharge',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const RechargeScreen(),
                        ),
                      ),
                    ),
                    const Spacer(),
                    _quantityPill(state),
                    _sendButton(
                      state,
                      selected,
                      total,
                      recipientUid,
                      recipientName,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_expPopup != null)
            Positioned(
              top: 8,
              left: 0,
              right: 0,
              child: Center(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.6, end: 1),
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.elasticOut,
                  builder: (_, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF8A5A00),
                          Color(0xFFFFC107),
                          Color(0xFFFFD54F),
                          Color(0xFF8A5A00),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFFFFF3C4)),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFFC107).withValues(alpha: .6),
                          blurRadius: 18,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.bolt,
                          size: 16,
                          color: Color(0xFF5C3A00),
                        ),
                        Text(
                          '+$_expPopup Exp',
                          style: AppTheme.body(
                            14,
                            weight: FontWeight.w900,
                            color: const Color(0xFF5C3A00),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _collapseButton() {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24),
        ),
        child: const Icon(Icons.keyboard_arrow_down, color: _teal, size: 22),
      ),
    );
  }

  Widget _recipientChip({
    required String name,
    required int? seat,
    required String avatarUrl,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 46,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? _teal : Colors.white24,
                  width: selected ? 2.2 : 1,
                ),
              ),
              child: CircleAvatar(
                backgroundColor: const Color(0xFF2A1458),
                backgroundImage: avatarUrl.isEmpty
                    ? null
                    : NetworkImage(avatarUrl),
                child: avatarUrl.isEmpty
                    ? Text(
                        name.isEmpty ? '?' : name.characters.first,
                        style: AppTheme.body(
                          15,
                          weight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      )
                    : null,
              ),
            ),
            if (seat != null)
              Positioned(
                right: 0,
                bottom: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? _teal : const Color(0xFF334155),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '$seat',
                    style: AppTheme.body(
                      10,
                      weight: FontWeight.w800,
                      color: selected ? const Color(0xFF04211C) : Colors.white,
                    ),
                  ),
                ),
              ),
            if (selected)
              const Positioned(
                left: 0,
                bottom: 4,
                child: Icon(Icons.check_circle, size: 15, color: _teal),
              ),
          ],
        ),
      ),
    );
  }

  Widget _giftCell(AppState state, GiftModel g, bool on, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: on ? const Color(0xFF123B3A) : Colors.transparent,
          border: Border.all(
            color: on ? _teal : Colors.transparent,
            width: 1.4,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
        child: Column(
          children: [
            Expanded(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Center(child: GiftArt(gift: g, size: 52)),
                  if (g.badge.isNotEmpty)
                    Positioned(
                      top: -2,
                      left: -2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: switch (g.badge) {
                            'Lucky' => const Color(0xFF65D90F),
                            'New' => const Color(0xFF8BE000),
                            _ => const Color(0xFF9333EA),
                          },
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          g.badge,
                          style: AppTheme.body(
                            9,
                            weight: FontWeight.w800,
                            color: g.badge == 'Effect'
                                ? Colors.white
                                : const Color(0xFF173300),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Text(
              g.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTheme.body(11, color: Colors.white),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.monetization_on,
                  size: 12,
                  color: Color(0xFFFFC107),
                ),
                const SizedBox(width: 3),
                Text(
                  state.formatNumber(g.price),
                  style: AppTheme.body(11, color: Colors.white70),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _quantityPill(AppState state) {
    return PopupMenuButton<int>(
      initialValue: state.giftQuantity,
      color: const Color(0xFF1B2340),
      onSelected: (q) => setState(() => state.giftQuantity = q),
      itemBuilder: (_) => [
        for (final q in _quantities)
          PopupMenuItem(
            value: q,
            child: Text('$q', style: AppTheme.body(14, color: Colors.white)),
          ),
      ],
      child: Container(
        width: 92,
        height: 42,
        decoration: const BoxDecoration(
          color: Color(0xFF111A33),
          borderRadius: BorderRadius.horizontal(left: Radius.circular(99)),
          border: Border(
            top: BorderSide(color: Colors.white24),
            bottom: BorderSide(color: Colors.white24),
            left: BorderSide(color: Colors.white24),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${state.giftQuantity}',
              style: AppTheme.body(
                15,
                weight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.keyboard_arrow_up,
              size: 18,
              color: Colors.white70,
            ),
          ],
        ),
      ),
    );
  }

  Widget _sendButton(
    AppState state,
    GiftModel? selected,
    int total,
    String recipientUid,
    String recipientName,
  ) {
    return GestureDetector(
      onTap: _sending
          ? null
          : () async {
              if (selected == null) {
                setState(() => _error = 'Choose a gift first.');
                return;
              }
              if (recipientUid.isEmpty || recipientUid == state.authUid) {
                setState(() => _error = 'You cannot send a gift to yourself.');
                return;
              }
              if (total > state.coins) {
                setState(
                  () => _error =
                      'Not enough coins. You need ${state.formatNumber(total - state.coins)} more.',
                );
                return;
              }
              setState(() {
                _sending = true;
                _error = null;
              });
              try {
                await state.sendGiftTo(
                  recipientUid: recipientUid,
                  recipientName: recipientName,
                );
                if (!mounted) return;
                setState(() => _expPopup = total);
                await Future<void>.delayed(const Duration(milliseconds: 1100));
                if (!context.mounted) return;
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Sent ${selected.name} x${state.giftQuantity} to $recipientName',
                    ),
                  ),
                );
              } catch (error) {
                if (!mounted) return;
                setState(() {
                  _sending = false;
                  _error = error.toString().replaceFirst(
                    'EconomyException: ',
                    '',
                  );
                });
              }
            },
      child: Container(
        width: 92,
        height: 42,
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [_teal, _sendBlue]),
          borderRadius: BorderRadius.horizontal(right: Radius.circular(99)),
        ),
        alignment: Alignment.center,
        child: _sending
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                'Send',
                style: AppTheme.body(
                  15,
                  weight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }
}

/// Original drawn gift artwork: glowing gradient orb, sparkles and a
/// themed glyph. No third-party gift assets are used.
class GiftArt extends StatelessWidget {
  final GiftModel gift;
  final double size;
  const GiftArt({super.key, required this.gift, this.size = 52});

  static const _palettes = <List<Color>>[
    [Color(0xFF7ED957), Color(0xFF1E7A34)],
    [Color(0xFFFFD54F), Color(0xFFFF8A3D)],
    [Color(0xFFFF9AC1), Color(0xFFE84393)],
    [Color(0xFF7ED6F2), Color(0xFF2563EB)],
    [Color(0xFFFFB020), Color(0xFFB45309)],
    [Color(0xFFC084FC), Color(0xFF6D28D9)],
    [Color(0xFFFCA5A5), Color(0xFFDC2626)],
    [Color(0xFF5EEAD4), Color(0xFF0F766E)],
  ];

  IconData get _icon => switch (gift.icon) {
    'clover' => Icons.eco,
    'star' => Icons.star,
    'pets' => Icons.pets,
    'waves' => Icons.waves,
    'lion' || 'roar' => Icons.pets,
    'heart' => Icons.favorite,
    'slide' => Icons.park,
    'tree' => Icons.park,
    'mask' => Icons.theater_comedy,
    'car' => Icons.directions_car,
    'tent' => Icons.cabin,
    'lollipop' => Icons.icecream,
    'duck' => Icons.egg_alt,
    'flower' || 'rose' => Icons.local_florist,
    'cake' => Icons.cake,
    'gem' => Icons.diamond,
    'moon' || 'crescent' => Icons.nightlight_round,
    'prayer' => Icons.volunteer_activism,
    'castle' => Icons.castle,
    'sea' => Icons.water,
    'letter' => Icons.mail,
    'bunny' => Icons.cruelty_free,
    'crown' => Icons.workspace_premium,
    'shisha' => Icons.smoking_rooms,
    'egg' => Icons.egg,
    'donkey' || 'cat' => Icons.pets,
    'dress' => Icons.checkroom,
    'watch' => Icons.watch,
    'rings' => Icons.circle_outlined,
    'scepter' => Icons.auto_fix_high,
    'carnival' => Icons.celebration,
    'couple' => Icons.favorite_border,
    'knight' => Icons.shield,
    'rocket' => Icons.rocket_launch,
    'coin' => Icons.monetization_on,
    'bolt' => Icons.bolt,
    'gift' => Icons.card_giftcard,
    'badge' => Icons.verified,
    'shield' => Icons.shield,
    'mic' => Icons.mic,
    'trophy' => Icons.emoji_events,
    _ => Icons.card_giftcard,
  };

  @override
  Widget build(BuildContext context) {
    final colors = _palettes[gift.id.hashCode.abs() % _palettes.length];
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GiftArtPainter(colors),
        child: Center(
          child: Icon(
            _icon,
            size: size * 0.52,
            color: Colors.white,
            shadows: const [Shadow(color: Colors.black45, blurRadius: 6)],
          ),
        ),
      ),
    );
  }
}

class _GiftArtPainter extends CustomPainter {
  final List<Color> colors;
  const _GiftArtPainter(this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * 0.42;
    canvas.drawCircle(
      center,
      radius * 1.18,
      Paint()
        ..color = colors.last.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.5),
          colors: [Colors.white, colors.first, colors.last],
          stops: const [0, 0.35, 1],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withValues(alpha: 0.75),
    );
    final sparkle = Paint()..color = const Color(0xFFFFE082);
    for (final offset in const [
      Offset(0.12, 0.2),
      Offset(0.86, 0.3),
      Offset(0.78, 0.84),
    ]) {
      final p = Offset(size.width * offset.dx, size.height * offset.dy);
      canvas.drawCircle(p, 2, sparkle);
    }
  }

  @override
  bool shouldRepaint(_GiftArtPainter old) => old.colors != colors;
}
