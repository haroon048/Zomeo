import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/economy_catalog.dart';
import '../../providers/app_state.dart';
import '../../services/error_text.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';

class _TierTheme {
  final List<Color> stage;
  final Color accent;
  final Color panel;
  const _TierTheme(this.stage, this.accent, this.panel);
}

const _themes = <_TierTheme>[
  _TierTheme(
    [Color(0xFF2A1503), Color(0xFF5C3200)],
    Color(0xFFFFB03A),
    Color(0xFF3A2005),
  ),
  _TierTheme(
    [Color(0xFF0B2A1E), Color(0xFF14532D)],
    Color(0xFF34D399),
    Color(0xFF0E2E20),
  ),
  _TierTheme(
    [Color(0xFF0A1E3C), Color(0xFF1D4ED8)],
    Color(0xFF60A5FA),
    Color(0xFF10294D),
  ),
  _TierTheme(
    [Color(0xFF2A1503), Color(0xFF92600A)],
    Color(0xFFFFD76A),
    Color(0xFF3A2505),
  ),
  _TierTheme(
    [Color(0xFF2E1065), Color(0xFF6D28D9)],
    Color(0xFFC084FC),
    Color(0xFF2A1650),
  ),
  _TierTheme(
    [Color(0xFF3B0A1E), Color(0xFFBE185D)],
    Color(0xFFF472B6),
    Color(0xFF380F22),
  ),
  _TierTheme(
    [Color(0xFF3B0764), Color(0xFF9333EA)],
    Color(0xFFE879F9),
    Color(0xFF330A52),
  ),
  _TierTheme(
    [Color(0xFF111827), Color(0xFF92400E)],
    Color(0xFFFDE68A),
    Color(0xFF1F2937),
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
    final theme = _themes[(_tier - 1) % _themes.length];
    final price = _price(state);
    final active = _activeTier(state) >= _tier;
    return Scaffold(
      backgroundColor: const Color(0xFF120A24),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [_stage(state, theme), _privileges(state, theme)],
              ),
            ),
          ),
          Container(
            color: const Color(0xFF1A1206),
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
                          style: AppTheme.display(22, color: Colors.white),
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
                        borderRadius: BorderRadius.circular(10),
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
                        'ZOMEO $_label',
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
                          child: Text(
                            '$_label$tier',
                            style: AppTheme.display(
                              selected ? 19 : 14,
                              color: selected
                                  ? theme.accent
                                  : Colors.white.withValues(alpha: 0.55),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                AnimatedBuilder(
                  animation: _anim,
                  builder: (context, child) {
                    final pulse =
                        1 + 0.03 * math.sin(_anim.value * math.pi * 2);
                    return Transform.scale(scale: pulse, child: child);
                  },
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 168,
                        height: 168,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: SweepGradient(
                            colors: [
                              theme.accent,
                              Colors.white,
                              theme.accent,
                              const Color(0xFF8A5A00),
                              theme.accent,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: theme.accent.withValues(alpha: 0.65),
                              blurRadius: 34,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 148,
                        height: 148,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF1A1206),
                        ),
                      ),
                      AvatarWidget(user: state.me, size: 136),
                      Positioned(
                        top: 2,
                        child: Icon(
                          Icons.emoji_events,
                          color: theme.accent,
                          size: 34,
                        ),
                      ),
                      Positioned(
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [theme.accent, const Color(0xFF8A5A00)],
                            ),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: Colors.white, width: 1.2),
                          ),
                          child: Text(
                            '$_label$_tier',
                            style: AppTheme.body(
                              12,
                              weight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.star, color: theme.accent, size: 18),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        state.me.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.display(20, color: theme.accent),
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Icon(
                      Icons.favorite,
                      color: Color(0xFFF472B6),
                      size: 18,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // podium
                Container(
                  width: 220,
                  height: 26,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.accent.withValues(alpha: 0.25),
                        theme.accent,
                        theme.accent.withValues(alpha: 0.25),
                      ],
                    ),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.elliptical(110, 26),
                    ),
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
        Text('NAME', style: AppTheme.display(20, color: theme.accent)),
      ),
      (
        'Frame',
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: theme.accent, width: 4),
            boxShadow: [
              BoxShadow(
                color: theme.accent.withValues(alpha: 0.6),
                blurRadius: 14,
              ),
            ],
          ),
          child: const Icon(Icons.emoji_events, color: Color(0xFFFFD76A)),
        ),
      ),
      (
        'Entry effect',
        const Icon(Icons.directions_car, color: Color(0xFFFFD76A), size: 40),
      ),
      (
        'Nameplate',
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [theme.accent, const Color(0xFF8A5A00)],
            ),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '$_label$_tier',
            style: AppTheme.body(
              12,
              weight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ),
      ),
      (
        'Chat bubble',
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            'Hello~!',
            style: AppTheme.body(
              13,
              weight: FontWeight.w800,
              color: theme.panel,
            ),
          ),
        ),
      ),
      (
        'Mic wave',
        AnimatedBuilder(
          animation: _anim,
          builder: (context, _) => CustomPaint(
            size: const Size(56, 56),
            painter: _WavePainter(theme.accent, _anim.value),
          ),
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
                color: Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.accent.withValues(alpha: 0.45)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(height: 58, child: Center(child: items[i].$2)),
                  const SizedBox(height: 6),
                  Text(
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
                ],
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

class _WavePainter extends CustomPainter {
  final Color accent;
  final double t;
  const _WavePainter(this.accent, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1.0;
      canvas.drawCircle(
        c,
        8 + p * 18,
        Paint()
          ..color = accent.withValues(alpha: (1 - p) * 0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
    }
    canvas.drawCircle(c, 7, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.t != t;
}
