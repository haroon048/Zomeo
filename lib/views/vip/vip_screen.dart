import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/economy_catalog.dart';
import '../../providers/app_state.dart';
import '../../services/error_text.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/vip_decor.dart';

class _TierTheme {
  final List<Color> stage;
  final Color accent;
  final Color panel;
  final Color card;
  final List<Color> nameColors;
  const _TierTheme(
    this.stage,
    this.accent,
    this.panel,
    this.card,
    this.nameColors,
  );
}

// Ayome-style level identity: dark stage, whole page (tabs, name,
// privileges, price) recolours per selected level.
const _vipThemes = <_TierTheme>[
  _TierTheme(
    [Color(0xFF1D1002), Color(0xFF4A2A05)],
    Color(0xFFCD7F32),
    Color(0xFF2A1A05),
    Color(0xFF4A2E0E),
    [Color(0xFFFFC890), Color(0xFFCD7F32)],
  ),
  _TierTheme(
    [Color(0xFF0B1220), Color(0xFF27364D)],
    Color(0xFFC0C8D4),
    Color(0xFF16202F),
    Color(0xFF2A3A52),
    [Color(0xFFFFFFFF), Color(0xFF9FB4CC)],
  ),
  _TierTheme(
    [Color(0xFF04122E), Color(0xFF0B3A8A)],
    Color(0xFF4DA3FF),
    Color(0xFF0A2450),
    Color(0xFF14418F),
    [Color(0xFF9FD4FF), Color(0xFF1E7BFF)],
  ),
  _TierTheme(
    [Color(0xFF03180B), Color(0xFF0B4D24)],
    Color(0xFF2ED573),
    Color(0xFF07331A),
    Color(0xFF0E5C2E),
    [Color(0xFFFFD75E), Color(0xFF18C83C)],
  ),
  _TierTheme(
    [Color(0xFF1D0533), Color(0xFF4C1082)],
    Color(0xFFC084FC),
    Color(0xFF2A0A4A),
    Color(0xFF47157A),
    [Color(0xFFDCAAFF), Color(0xFF963CDC)],
  ),
  _TierTheme(
    [Color(0xFF2B0208), Color(0xFF7A0C1E)],
    Color(0xFFFF5C5C),
    Color(0xFF42060F),
    Color(0xFF6D0F1E),
    [Color(0xFFFFAAAA), Color(0xFFDC2830)],
  ),
  _TierTheme(
    [Color(0xFF0A0A0C), Color(0xFF2B2110)],
    Color(0xFFFFD76E),
    Color(0xFF17130A),
    Color(0xFF33270F),
    [Color(0xFFFFF3C4), Color(0xFFD4AF37)],
  ),
  _TierTheme(
    [Color(0xFF0A1626), Color(0xFF274B73)],
    Color(0xFFAAE1FF),
    Color(0xFF12283F),
    Color(0xFF1E4468),
    [Color(0xFFFFFFFF), Color(0xFF7DD3FC), Color(0xFFFFD76E)],
  ),
];

const _svipThemes = <_TierTheme>[
  _TierTheme(
    [Color(0xFF0D0B06), Color(0xFF33270F)],
    Color(0xFFFFD76E),
    Color(0xFF1F1808),
    Color(0xFF3D2E10),
    [Color(0xFFFFF3C4), Color(0xFFD4AF37)],
  ),
  _TierTheme(
    [Color(0xFF02141F), Color(0xFF0B4F6E)],
    Color(0xFF7DD3FC),
    Color(0xFF06384A),
    Color(0xFF0E5A7A),
    [Color(0xFFBAE6FD), Color(0xFF38BDF8)],
  ),
  _TierTheme(
    [Color(0xFF04122E), Color(0xFF123A8A)],
    Color(0xFF60A5FA),
    Color(0xFF0A2450),
    Color(0xFF173F8F),
    [Color(0xFFBFDBFE), Color(0xFF3B82F6)],
  ),
  _TierTheme(
    [Color(0xFF200A02), Color(0xFF6D2A05)],
    Color(0xFFFFB03A),
    Color(0xFF381A05),
    Color(0xFF5C3208),
    [Color(0xFFFFE9A8), Color(0xFFF59E0B), Color(0xFFEC4899)],
  ),
  _TierTheme(
    [Color(0xFF22052E), Color(0xFF5B1042)],
    Color(0xFFFF5ED2),
    Color(0xFF330A2E),
    Color(0xFF52124A),
    [Color(0xFF9FE8FF), Color(0xFFFF5ED2), Color(0xFFFFD76E)],
  ),
];

class VipScreen extends StatefulWidget {
  final bool svip;
  const VipScreen({super.key, this.svip = true});

  @override
  State<VipScreen> createState() => _VipScreenState();
}

class _VipScreenState extends State<VipScreen>
    with SingleTickerProviderStateMixin {
  int _tier = 1;
  bool get _svip => widget.svip;
  int get _maxTier => _svip ? 5 : 8;
  String get _label => _svip ? 'SVIP' : 'VIP';
  // Price set by the Global Manager Panel (appConfig), falling back
  // to the catalog price when the panel has not changed it.
  int _price(AppState state) =>
      _svip ? state.svipPrice(_tier) : state.vipPrice(_tier);
  int _activeTier(AppState st) => _svip ? st.svipTier : st.vipTier;
  // Exact supplied frame/tag for the selected level preview:
  // DP inside that level's frame, that level's tag artwork.
  Widget _tierFrame(AppState state, double size) => SvipDecor.frame(
    vipTier: _svip ? 0 : _tier,
    svipTier: _svip ? _tier : 0,
    size: size,
    child: AvatarWidget(user: state.me, size: size),
  );

  Widget _tierTag(double scale) => _svip
      ? SvipBadge(tier: _tier, scale: scale)
      : VipBadge(tier: _tier, scale: scale);

  bool _buying = false;
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  Future<void> _join(AppState state) async {
    final price = _price(state);
    if (_activeTier(state) >= _tier) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$_label ${_activeTier(state)} is already active.'),
        ),
      );
      return;
    }
    if (state.coins < price) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Not enough coins. You need ${state.formatNumber(price - state.coins)} more.',
          ),
        ),
      );
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Join $_label $_tier?'),
        content: Text(
          '${state.formatNumber(price)} testing coins for '
          '${EconomyCatalog.svipDays} days. No real money is charged.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Join'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _buying = true);
    try {
      if (_svip) {
        await state.buySvip(_tier);
      } else {
        await state.buyVip(_tier);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Welcome to $_label $_tier!')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            friendlyErrorText('$_label could not be joined', error),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _buying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = (_svip ? _svipThemes : _vipThemes)[_tier - 1];
    final price = _price(state);
    final active = _activeTier(state) >= _tier;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: ProBackground(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [_stage(state, theme), _privileges(state, theme)],
                ),
              ),
            ),
            Container(
              color: const Color(0xFF0D0903),
              padding: EdgeInsets.fromLTRB(
                18,
                12,
                18,
                12 + MediaQuery.of(context).padding.bottom,
              ),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.monetization_on,
                            color: Color(0xFFFFC400),
                            size: 20,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            state.formatNumber(price),
                            style: AppTheme.display(
                              24,
                              color: const Color(0xFFFFC400),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${EconomyCatalog.svipDays} Days',
                        style: AppTheme.body(11.5, color: Colors.white70),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: _buying ? null : () => _join(state),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 34,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFE9A8), Color(0xFFFFC400)],
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _buying
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                  ),
                                )
                              : Text(
                                  active
                                      ? 'ACTIVE $_label ${_activeTier(state)}'
                                      : 'JOIN $_label',
                                  style: AppTheme.body(
                                    16,
                                    weight: FontWeight.w900,
                                    color: const Color(0xFF5A3A00),
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stage(AppState state, _TierTheme theme) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: theme.stage,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _anim,
                builder: (context, _) => CustomPaint(
                  painter: _StagePainter(theme.accent, _anim.value),
                ),
              ),
            ),
            Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Text(
                        'MINI VOICE PARTY $_label',
                        textAlign: TextAlign.center,
                        style: AppTheme.display(19, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
                SizedBox(
                  height: 38,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _maxTier,
                    itemBuilder: (context, i) {
                      final tier = i + 1;
                      final selected = _tier == tier;
                      return GestureDetector(
                        onTap: () => setState(() => _tier = tier),
                        child: Container(
                          margin: const EdgeInsets.only(right: 18),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: selected
                                    ? theme.accent
                                    : Colors.transparent,
                                width: 2.4,
                              ),
                            ),
                          ),
                          child: Text(
                            '$_label$tier',
                            style: AppTheme.display(
                              selected ? 20 : 14,
                              color: selected
                                  ? const Color(0xFFFFE9A8)
                                  : theme.accent.withValues(alpha: 0.75),
                            ).copyWith(fontStyle: FontStyle.italic),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 184,
                      height: 184,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            theme.accent.withValues(alpha: 0.45),
                            theme.accent.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                    // Selected level's exact frame around the DP,
                    // static art so it stays sharp and set.
                    _tierFrame(state, 104),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.star, color: theme.accent, size: 18),
                    const SizedBox(width: 5),
                    Flexible(
                      child: ShaderMask(
                        shaderCallback: (bounds) => LinearGradient(
                          colors: theme.nameColors,
                        ).createShader(bounds),
                        child: Text(
                          state.me.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.display(21, color: Colors.white),
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Icon(Icons.favorite, color: theme.accent, size: 18),
                  ],
                ),
                const SizedBox(height: 6),
                _tierTag(2.0),
                const SizedBox(height: 10),
                // Dark podium with a gold rim, Ayome-style.
                Container(
                  width: 250,
                  height: 30,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF4A3410), Color(0xFF120B03)],
                    ),
                    borderRadius: const BorderRadius.all(
                      Radius.elliptical(125, 30),
                    ),
                    border: Border.all(color: theme.accent, width: 1.4),
                    boxShadow: [
                      BoxShadow(
                        color: theme.accent.withValues(alpha: 0.45),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _privileges(AppState state, _TierTheme theme) {
    final items = <(String, Widget)>[
      (
        'Color name',
        ShaderMask(
          shaderCallback: (bounds) =>
              LinearGradient(colors: theme.nameColors).createShader(bounds),
          child: Text('NAME', style: AppTheme.display(21, color: Colors.white)),
        ),
      ),
      ('Frame', _tierFrame(state, 34)),
      (
        'Entry effect',
        _svip && SvipDecor.entryAsset(_tier) != null
            ? Image.asset(SvipDecor.entryAsset(_tier)!, fit: BoxFit.contain)
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _tierFrame(state, 24),
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [theme.accent, theme.panel],
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        state.me.name,
                        maxLines: 1,
                        style: AppTheme.body(
                          11,
                          weight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
      (
        'Exclusive page',
        Container(
          width: 82,
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [theme.card, theme.panel]),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: theme.accent),
          ),
          child: Row(
            children: [
              _tierFrame(state, 22),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.me.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        10,
                        weight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 3),
                    _tierTag(0.95),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      (
        'Bubble',
        _svip
            ? Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: theme.panel,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: theme.accent, width: 1.4),
                    ),
                    child: Text(
                      'Hello~!',
                      style: AppTheme.body(
                        13,
                        weight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Positioned(top: -9, right: -8, child: _tierTag(0.85)),
                ],
              )
            : Image.asset(
                VipStyle.bubbleAsset(_tier),
                // Exact supplied bubble art, big enough to read
                // the crown and VIP badge in the card (Haroon
                // photo 24 Dec: preview was a tiny generic pill).
                width: 104,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
      ),
      if (_svip) ('Tag', _tierTag(1.6)),
      if (_svip && SvipDecor.badgeAsset(_tier) != null)
        (
          'Badge',
          Image.asset(SvipDecor.badgeAsset(_tier)!, fit: BoxFit.contain),
        ),
      if (_svip && SvipDecor.vehicleAsset(_tier) != null)
        (
          'Vehicle',
          Image.asset(SvipDecor.vehicleAsset(_tier)!, fit: BoxFit.contain),
        ),
      if (_svip && SvipDecor.nameplateAsset(_tier) != null)
        (
          'Nameplate',
          Image.asset(SvipDecor.nameplateAsset(_tier)!, fit: BoxFit.contain),
        ),
      (
        'Mic Wave',
        _svip
            ? SvipMicEffect(
                tier: _tier,
                speaking: true,
                muted: false,
                level: 0.8,
                size: 42,
              )
            : VipMicEffect(
                tier: _tier,
                speaking: true,
                muted: false,
                level: 0.8,
                size: 42,
              ),
      ),
    ];
    return Container(
      color: theme.panel,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 22),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Divider(color: theme.accent.withValues(alpha: 0.5)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  '$_label Privileges',
                  style: AppTheme.display(17, color: const Color(0xFFFFE9A8)),
                ),
              ),
              Expanded(
                child: Divider(color: theme.accent.withValues(alpha: 0.5)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              // Taller cells at large text scale so labels never overflow.
              childAspectRatio:
                  0.92 /
                  MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.3),
            ),
            itemBuilder: (context, i) => Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [theme.card, theme.panel],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.accent.withValues(alpha: 0.65)),
                boxShadow: [
                  BoxShadow(
                    color: theme.accent.withValues(alpha: 0.22),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  children: [
                    Column(
                      children: [
                        Expanded(
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(6, 12, 6, 4),
                              child: items[i].$2,
                            ),
                          ),
                        ),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          color: Colors.black.withValues(alpha: 0.42),
                          child: Text(
                            items[i].$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: AppTheme.body(
                              12,
                              weight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Positioned(
                      top: 5,
                      right: 5,
                      child: Icon(
                        Icons.open_in_new,
                        size: 13,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_activeTier(state) > 0) ...[
            const SizedBox(height: 14),
            Text(
              'Your $_label ${_activeTier(state)} is active'
              '${state.vipExpiresAt != null ? ' until ${state.vipExpiresAt!.day}/${state.vipExpiresAt!.month}/${state.vipExpiresAt!.year}' : ''}.',
              style: AppTheme.body(13, color: const Color(0xFFFFE9A8)),
            ),
          ],
        ],
      ),
    );
  }
}

class _StagePainter extends CustomPainter {
  final Color accent;
  final double t;
  const _StagePainter(this.accent, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    // curtains
    for (final side in [0, 1]) {
      final x0 = side == 0 ? 0.0 : size.width;
      final dir = side == 0 ? 1.0 : -1.0;
      for (var i = 0; i < 4; i++) {
        final path = Path()
          ..moveTo(x0, 0)
          ..quadraticBezierTo(
            x0 + dir * (26 + i * 16),
            size.height * 0.45,
            x0 + dir * (10 + i * 13),
            size.height,
          )
          ..lineTo(x0, size.height)
          ..close();
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xFF2A0A2E).withValues(alpha: 0.55 - i * 0.1),
        );
      }
    }
    // sparkles
    final rnd = math.Random(7);
    for (var i = 0; i < 36; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final tw =
          0.35 + 0.65 * (0.5 + 0.5 * math.sin((t + i / 36) * math.pi * 2));
      canvas.drawCircle(
        Offset(x, y),
        1.6,
        Paint()..color = accent.withValues(alpha: tw * 0.8),
      );
    }
  }

  @override
  bool shouldRepaint(_StagePainter old) => old.t != t || old.accent != accent;
}
