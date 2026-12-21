import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';
import 'bounty_football_engine.dart';

enum _Phase { betting, drawing, result }

class BountyFootballScreen extends StatefulWidget {
  const BountyFootballScreen({super.key});
  @override
  State<BountyFootballScreen> createState() => _BountyFootballScreenState();
}

class _BountyFootballScreenState extends State<BountyFootballScreen> {
  final _random = Random();
  Timer? _timer;
  int _balance = 100000;
  int _chip = 20;
  int _seconds = 15;
  int _round = 1212000261;
  int _highlight = -1;
  int? _winner;
  int _lastWin = 0;
  bool _sound = true;
  _Phase _phase = _Phase.betting;
  Map<int, int> _bets = {};
  Map<int, int> _lastBets = {};
  final List<int> _history = [];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _phase != _Phase.betting) return;
      if (_seconds > 1) {
        setState(() => _seconds--);
      } else {
        _draw();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _place(int team) {
    if (_phase != _Phase.betting) return;
    if (_balance < _chip) {
      _tips('Insufficient balance, please top up');
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _balance -= _chip;
      _bets[team] = (_bets[team] ?? 0) + _chip;
    });
  }

  void _repeat() {
    if (_phase != _Phase.betting || _lastBets.isEmpty) return;
    final cost = BountyFootballEngine.totalBet(_lastBets);
    if (_balance < cost) {
      _tips('Insufficient balance, please top up');
      return;
    }
    setState(() {
      _balance -= cost;
      _lastBets.forEach((k, v) => _bets[k] = (_bets[k] ?? 0) + v);
    });
  }

  Future<void> _draw() async {
    final winner = BountyFootballEngine.pickWinner(_random);
    setState(() {
      _phase = _Phase.drawing;
      _seconds = 0;
    });
    for (var i = 0; i < 28; i++) {
      await Future<void>.delayed(Duration(milliseconds: 60 + i * 7));
      if (!mounted) return;
      setState(() => _highlight = i % BountyFootballEngine.teams.length);
    }
    if (!mounted) return;
    final win = BountyFootballEngine.payout(_bets, winner);
    setState(() {
      _winner = winner;
      _highlight = winner;
      _lastWin = win;
      _balance += win;
      _phase = _Phase.result;
      _history.insert(0, winner);
      if (_history.length > 14) _history.removeLast();
    });
    if (win > 0) HapticFeedback.heavyImpact();
    await Future<void>.delayed(const Duration(seconds: 4));
    if (!mounted) return;
    setState(() {
      _lastBets = Map.of(_bets);
      _bets = {};
      _winner = null;
      _highlight = -1;
      _lastWin = 0;
      _seconds = 15;
      _round++;
      _phase = _Phase.betting;
    });
  }

  String _fmt(int v) => v >= 1000
      ? '${(v / 1000).toStringAsFixed(v % 1000 == 0 ? 0 : 1)}K'
      : '$v';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const CustomPaint(painter: _StadiumPainter()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, c) {
                final s = c.maxWidth / 360;
                final board = min(c.maxWidth - 6, c.maxHeight * 0.53);
                return Column(
                  children: [
                    _title(s),
                    _toolbar(s),
                    SizedBox(height: 2 * s),
                    SizedBox(width: board, height: board, child: _board(board)),
                    _infoRow(s),
                    _historyStrip(s),
                    SizedBox(height: 7 * s),
                    _chips(s),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'Test coins only — no real money is deducted',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AppTheme.body(
                          10,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                    SizedBox(height: 6 * s),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ---- Title logo: BOUNTY over FOOTBALL on a blue ribbon, trophy + ball ----
  Widget _title(double s) {
    return SizedBox(
      height: 80 * s,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            bottom: 2 * s,
            child: CustomPaint(
              size: Size(300 * s, 44 * s),
              painter: const _RibbonPainter(Color(0xFF2456E6)),
            ),
          ),
          Positioned(
            top: 0,
            child: ShaderMask(
              shaderCallback: (r) => const LinearGradient(
                colors: [
                  Color(0xFFFFD54F),
                  Color(0xFFFF6D00),
                  Color(0xFFD32F2F),
                ],
              ).createShader(r),
              child: Text(
                'BOUNTY',
                style: TextStyle(
                  fontFamily: AppTheme.display(1).fontFamily,
                  fontSize: 30 * s,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  color: Colors.white,
                  height: 1,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 8 * s,
            child: Stack(
              children: [
                Text(
                  'FOOTBALL',
                  style: TextStyle(
                    fontFamily: AppTheme.display(1).fontFamily,
                    fontSize: 50 * s,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    color: const Color(0xFF0D2B6B),
                    height: 1,
                  ),
                ),
                Transform.translate(
                  offset: Offset(-1.5 * s, -1.5 * s),
                  child: Text(
                    'FOOTBALL',
                    style: TextStyle(
                      fontFamily: AppTheme.display(1).fontFamily,
                      fontSize: 50 * s,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      color: Colors.white,
                      height: 1,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 52 * s,
            top: 2 * s,
            child: Icon(
              Icons.emoji_events,
              color: const Color(0xFFFFC107),
              size: 38 * s,
              shadows: const [Shadow(color: Colors.black45, blurRadius: 4)],
            ),
          ),
          Positioned(
            right: 46 * s,
            top: -2 * s,
            child: CustomPaint(
              size: Size(52 * s, 52 * s),
              painter: const _BallPainter(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _greenBtn(IconData icon, VoidCallback onTap, double s) => Material(
    color: Colors.transparent,
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Container(
        width: 38 * s,
        height: 38 * s,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF7ED957), Color(0xFF1E9E3A)],
          ),
          border: Border.all(color: Colors.white70, width: 1.5),
          boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 4)],
        ),
        child: Icon(icon, color: Colors.white, size: 21 * s),
      ),
    ),
  );

  Widget _toolbar(double s) => Padding(
    padding: EdgeInsets.symmetric(horizontal: 10 * s),
    child: Row(
      children: [
        _greenBtn(Icons.reply, _leave, s),
        SizedBox(width: 8 * s),
        _greenBtn(Icons.people, _players, s),
        SizedBox(width: 10 * s),
        Expanded(
          child: Container(
            height: 38 * s,
            padding: EdgeInsets.symmetric(horizontal: 14 * s),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF8FE388), Color(0xFF2FB84F)],
              ),
              borderRadius: BorderRadius.circular(24 * s),
              border: Border.all(color: Colors.white54),
              boxShadow: const [
                BoxShadow(color: Colors.black38, blurRadius: 4),
              ],
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Balance',
                    style: AppTheme.body(
                      14 * s,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                  SizedBox(width: 16 * s),
                  Icon(
                    Icons.monetization_on,
                    color: const Color(0xFFFFD54F),
                    size: 20 * s,
                  ),
                  SizedBox(width: 3 * s),
                  Text(
                    '$_balance',
                    style: AppTheme.body(
                      15 * s,
                      weight: FontWeight.w800,
                      color: const Color(0xFFFFF59D),
                    ),
                  ),
                  Text(
                    ' >>',
                    style: AppTheme.body(
                      14 * s,
                      weight: FontWeight.w800,
                      color: const Color(0xFFFFF59D),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(width: 10 * s),
        _greenBtn(Icons.help, _rules, s),
        SizedBox(width: 8 * s),
        _greenBtn(
          _sound ? Icons.volume_up : Icons.volume_off,
          () => setState(() => _sound = !_sound),
          s,
        ),
      ],
    ),
  );

  // ---- Circular board: gold bulb ring, dark ring of shields, 2x5 grid ----
  Widget _board(double size) {
    final inner = size * 0.90;
    // Rounded-rectangle pitch panel sized to sit fully inside the circle,
    // so no team box or multiplier is clipped by the round edge.
    final gridW = size * 0.76;
    final gridH = size * 0.62;
    final cellW = gridW / 2;
    final cellH = gridH / 5;
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(
              colors: [Color(0xFF1B6B2A), Color(0xFF0E4D1E)],
            ),
            border: Border.all(
              color: const Color(0xFFFF8F00),
              width: size * 0.018,
            ),
            boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 14)],
          ),
        ),
        Container(
          width: size * 0.965,
          height: size * 0.965,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFFFFD54F),
              width: size * 0.012,
            ),
          ),
        ),
        // Light bulbs around the gold ring.
        for (var i = 0; i < 36; i++)
          Positioned(
            left:
                size / 2 +
                cos(i * pi / 18) * (size / 2 - size * 0.016) -
                size * 0.013,
            top:
                size / 2 +
                sin(i * pi / 18) * (size / 2 - size * 0.016) -
                size * 0.013,
            child: Container(
              width: size * 0.026,
              height: size * 0.026,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i.isEven
                    ? const Color(0xFFFFF9C4)
                    : const Color(0xFFFFB300),
                boxShadow: const [
                  BoxShadow(color: Color(0xFFFFD54F), blurRadius: 5),
                ],
              ),
            ),
          ),
        // Inner light-green pitch circle.
        Container(
          width: inner,
          height: inner,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [Color(0xFF4C9A3F), Color(0xFF357A2B)],
            ),
          ),
        ),
        // Mini shields around the dark outer ring.
        for (var i = 0; i < 14; i++)
          Positioned(
            left:
                size / 2 +
                cos(i * pi / 7 - pi / 2) * size * 0.468 -
                size * 0.027,
            top:
                size / 2 +
                sin(i * pi / 7 - pi / 2) * size * 0.468 -
                size * 0.027,
            child: _shield(
              BountyFootballEngine.teams[i % 10],
              size * 0.054,
              mini: true,
            ),
          ),
        // Team grid panel: fully inside the circle, nothing clipped.
        Container(
          width: gridW,
          height: gridH,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.10),
            gradient: const RadialGradient(
              colors: [Color(0xFF55A845), Color(0xFF3C8531)],
            ),
            border: Border.all(
              color: const Color(0xFF1B4D24).withValues(alpha: 0.7),
              width: 1.6,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(size * 0.10),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: const _GridPainter()),
                ),
                for (var i = 0; i < 10; i++)
                  Positioned(
                    left: (i % 2) * cellW,
                    top: (i ~/ 2) * cellH,
                    width: cellW,
                    height: cellH,
                    child: _cell(i, cellW, cellH),
                  ),
              ],
            ),
          ),
        ),
        // Alarm-clock timer overlapping the top-right edge.
        Positioned(
          right: -size * 0.01,
          top: size * 0.045,
          child: _timerBadge(size),
        ),
        if (_phase == _Phase.result && _winner != null)
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: size * 0.06,
              vertical: size * 0.035,
            ),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFFD54F), width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _shield(BountyFootballEngine.teams[_winner!], size * 0.13),
                Text(
                  '${BountyFootballEngine.teams[_winner!].name} WIN',
                  style: AppTheme.display(
                    size * 0.055,
                  ).copyWith(color: const Color(0xFFFFD54F)),
                ),
                Text(
                  _lastWin > 0
                      ? '+$_lastWin test coins'
                      : 'No win in this round',
                  style: AppTheme.body(size * 0.038, color: Colors.white),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _timerBadge(double size) {
    final d = size * 0.145;
    return SizedBox(
      width: d,
      height: d * 1.12,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: d * 0.05,
            top: 0,
            child: Container(
              width: d * 0.34,
              height: d * 0.3,
              decoration: const BoxDecoration(
                color: Color(0xFFFF8F00),
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
            ),
          ),
          Positioned(
            right: d * 0.05,
            top: 0,
            child: Container(
              width: d * 0.34,
              height: d * 0.3,
              decoration: const BoxDecoration(
                color: Color(0xFFFF8F00),
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
            ),
          ),
          Container(
            width: d,
            height: d,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                colors: [Color(0xFF66BB6A), Color(0xFF1E7A34)],
              ),
              border: Border.all(color: const Color(0xFFFF6D00), width: 3),
              boxShadow: const [
                BoxShadow(color: Colors.black45, blurRadius: 5),
              ],
            ),
            child: Text(
              _phase == _Phase.betting ? '${_seconds}s' : 'GO',
              style: AppTheme.body(
                d * 0.34,
                weight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _shield(BountyTeam team, double size, {bool mini = false}) {
    return SizedBox(
      width: size,
      height: size * 1.12,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size * 1.12),
            painter: _ShieldPainter(team.color),
          ),
          if (!mini)
            Padding(
              padding: EdgeInsets.only(bottom: size * 0.14),
              child: Text(
                team.short,
                style: AppTheme.body(
                  size * 0.3,
                  weight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _cell(int i, double w, double h) {
    final team = BountyFootballEngine.teams[i];
    final bet = _bets[i] ?? 0;
    final active = _highlight == i;
    final leftSide = i % 2 == 0;
    final shield = _shield(team, h * 0.76);
    // Fixed-width slot so every multiplier sits in the same place and
    // always fits inside its box, from X2 to X100.
    final mult = SizedBox(
      width: w * 0.42,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          'X${team.multiplier}',
          maxLines: 1,
          style: AppTheme.display(
            h * 0.46,
          ).copyWith(color: Colors.white.withValues(alpha: active ? 1 : 0.55)),
        ),
      ),
    );
    return InkWell(
      onTap: () => _place(i),
      child: Container(
        color: active
            ? const Color(0xFFFFD54F).withValues(alpha: 0.5)
            : Colors.transparent,
        child: Stack(
          children: [
            Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: w * 0.04),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: leftSide
                      ? [shield, SizedBox(width: w * 0.045), mult]
                      : [mult, SizedBox(width: w * 0.045), shield],
                ),
              ),
            ),
            if (bet > 0)
              Positioned(
                left: leftSide ? w * 0.3 : null,
                right: leftSide ? null : w * 0.3,
                bottom: h * 0.04,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _miniChip(_chipColor(bet), h * 0.34, _fmt(bet)),
                    Transform.translate(
                      offset: Offset(-h * 0.12, -h * 0.06),
                      child: _miniChip(const Color(0xFF2ECC71), h * 0.3, ''),
                    ),
                  ],
                ),
              ),
            Positioned(
              left: leftSide ? w * 0.10 : null,
              right: leftSide ? null : w * 0.10,
              bottom: h * 0.05,
              child: Text(
                bet > 0 ? _fmt(bet) : '0',
                style: AppTheme.body(
                  h * 0.2,
                  weight: FontWeight.w700,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _chipColor(int v) {
    if (v >= 5000) return const Color(0xFFE53935);
    if (v >= 1000) return const Color(0xFFFFB300);
    if (v >= 500) return const Color(0xFF9C27B0);
    if (v >= 100) return const Color(0xFF2196F3);
    return const Color(0xFF2ECC71);
  }

  Widget _miniChip(Color color, double d, String label) => Container(
    width: d,
    height: d,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color,
      border: Border.all(color: Colors.white, width: 2),
      boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 3)],
    ),
    child: label.isEmpty
        ? null
        : Text(
            label,
            style: AppTheme.body(
              d * 0.36,
              weight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
  );

  Widget _infoRow(double s) => Padding(
    padding: EdgeInsets.fromLTRB(14 * s, 4 * s, 10 * s, 2 * s),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'NO.$_round',
                style: AppTheme.body(
                  13 * s,
                  weight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Text(
                'Total invest: ${BountyFootballEngine.totalBet(_bets)}',
                style: AppTheme.body(
                  12 * s,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ),
        Text(
          'My invest: ${BountyFootballEngine.totalBet(_bets)}',
          style: AppTheme.body(
            12 * s,
            color: Colors.white.withValues(alpha: 0.9),
          ),
        ),
        SizedBox(width: 8 * s),
        _repeatButton(s),
      ],
    ),
  );

  Widget _repeatButton(double s) {
    final enabled = _phase == _Phase.betting && _lastBets.isNotEmpty;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: enabled ? _repeat : null,
        child: Container(
          width: 56 * s,
          height: 56 * s,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: enabled
                  ? const [Color(0xFFFFF59D), Color(0xFFFFB300)]
                  : const [Color(0xFFEEEEEE), Color(0xFFBDBDBD)],
            ),
            border: Border.all(
              color: enabled ? const Color(0xFFEF6C00) : Colors.white54,
              width: 2,
            ),
            boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 5)],
          ),
          child: Text(
            'REPEAT',
            style: AppTheme.body(
              10 * s,
              weight: FontWeight.w900,
              color: enabled ? const Color(0xFF8D5A00) : Colors.black54,
            ),
          ),
        ),
      ),
    );
  }

  Widget _historyStrip(double s) => Padding(
    padding: EdgeInsets.symmetric(horizontal: 8 * s),
    child: Row(
      children: [
        Icon(Icons.play_arrow, color: const Color(0xFFFFD54F), size: 18 * s),
        Expanded(
          child: Container(
            height: 36 * s,
            padding: EdgeInsets.symmetric(horizontal: 8 * s),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2E8B3A), Color(0xFF1B6B2A)],
              ),
              borderRadius: BorderRadius.circular(9 * s),
              border: Border.all(color: const Color(0xFFFFB300), width: 2),
            ),
            child: _history.isEmpty
                ? Center(
                    child: Text(
                      'History will appear here',
                      style: AppTheme.body(12 * s, color: Colors.white70),
                    ),
                  )
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _history.length,
                    separatorBuilder: (_, _) => SizedBox(width: 5 * s),
                    itemBuilder: (_, i) => Center(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          _shield(
                            BountyFootballEngine.teams[_history[i]],
                            24 * s,
                            mini: true,
                          ),
                          if (i == 0)
                            Positioned(
                              left: -2,
                              bottom: -3,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                color: const Color(0xFF1565C0),
                                child: Text(
                                  'new',
                                  style: AppTheme.body(
                                    8 * s,
                                    weight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
          ),
        ),
        Icon(
          Icons.play_arrow,
          color: const Color(0xFFFFD54F),
          size: 18 * s,
          textDirection: TextDirection.rtl,
        ),
      ],
    ),
  );

  Widget _chips(double s) {
    const colors = [
      Color(0xFF2ECC71),
      Color(0xFF2196F3),
      Color(0xFF9C27B0),
      Color(0xFFFFB300),
      Color(0xFFE53935),
    ];
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8 * s),
      child: Row(
        children: [
          for (var i = 0; i < BountyFootballEngine.chips.length; i++)
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 3 * s),
                child: InkWell(
                  onTap: () =>
                      setState(() => _chip = BountyFootballEngine.chips[i]),
                  child: Container(
                    height: 68 * s,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF1B2A4A), Color(0xFF0A1428)],
                      ),
                      borderRadius: BorderRadius.circular(10 * s),
                      border: Border.all(
                        color: _chip == BountyFootballEngine.chips[i]
                            ? const Color(0xFFFFEB3B)
                            : Colors.white24,
                        width: _chip == BountyFootballEngine.chips[i] ? 3 : 1,
                      ),
                      boxShadow: _chip == BountyFootballEngine.chips[i]
                          ? const [
                              BoxShadow(
                                color: Color(0xFFFFEB3B),
                                blurRadius: 10,
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CustomPaint(
                          size: Size(46 * s, 46 * s),
                          painter: _ChipPainter(colors[i]),
                          child: SizedBox(
                            width: 46 * s,
                            height: 46 * s,
                            child: Center(
                              child: Text(
                                _fmt(BountyFootballEngine.chips[i]),
                                style: AppTheme.body(
                                  15 * s,
                                  weight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                        CustomPaint(
                          size: Size(44 * s, 10 * s),
                          painter: const _StandPainter(),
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

  // ---- Dialogs in video style: red ribbon header, green panel ----
  Future<void> _tips(String text) => showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: const Color(0xFF212121),
      title: const Text(
        'Tips',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.white),
      ),
      content: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white),
      ),
      actionsAlignment: MainAxisAlignment.spaceEvenly,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel', style: TextStyle(color: Colors.white)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Confirm', style: TextStyle(color: Colors.white)),
        ),
      ],
    ),
  );

  Future<void> _leave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF212121),
        title: const Text(
          'Tips',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Are you sure to leave the game?',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white),
        ),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.pop(context);
  }

  Widget _ribbonDialog(String title, Widget child) {
    final w = min(MediaQuery.of(context).size.width * 0.88, 380.0);
    return Dialog(
      backgroundColor: Colors.transparent,
      child: SizedBox(
        width: w,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 24),
              padding: const EdgeInsets.fromLTRB(12, 34, 12, 44),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF1FA33C), Color(0xFF0E7A28)],
                ),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFFFB300), width: 2),
              ),
              child: child,
            ),
            Positioned(
              left: -8,
              right: -8,
              top: 0,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: Size(w + 16, 52),
                    painter: const _RibbonPainter(Color(0xFFC62828)),
                  ),
                  Text(
                    title,
                    style: AppTheme.display(24).copyWith(
                      color: const Color(0xFFFFD54F),
                      shadows: const [
                        Shadow(color: Colors.black54, blurRadius: 3),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 6,
              left: 0,
              right: 0,
              child: Center(
                child: Material(
                  color: const Color(0xFF0B5A20),
                  shape: const CircleBorder(
                    side: BorderSide(color: Colors.white54),
                  ),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.pop(context),
                    child: const Padding(
                      padding: EdgeInsets.all(5),
                      child: Icon(Icons.close, color: Colors.white, size: 20),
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

  void _players() => showDialog<void>(
    context: context,
    builder: (_) => _ribbonDialog(
      'PLAYER LIST',
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.emoji_events, color: Color(0xFFFFD54F), size: 34),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF0E7A28),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Text(
                  '1',
                  style: AppTheme.display(20).copyWith(color: Colors.white),
                ),
                const SizedBox(width: 12),
                const CircleAvatar(child: Icon(Icons.person)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'You',
                    style: AppTheme.body(16, color: Colors.white),
                  ),
                ),
                const Icon(
                  Icons.monetization_on,
                  color: Color(0xFFFFD54F),
                  size: 18,
                ),
                const SizedBox(width: 4),
                Text(
                  '$_balance',
                  style: AppTheme.body(
                    15,
                    weight: FontWeight.w800,
                    color: const Color(0xFFFFF59D),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  void _rules() {
    var tab = 2;
    showDialog<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setLocal) => _ribbonDialog(
          'Settings',
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  for (var i = 0; i < 3; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: InkWell(
                          onTap: () => setLocal(() => tab = i),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: tab == i
                                  ? Colors.white
                                  : const Color(0xFF0E7A28),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              ['Settings', 'My Invest', 'Game Rules'][i],
                              textAlign: TextAlign.center,
                              style: AppTheme.body(
                                13,
                                weight: FontWeight.w800,
                                color: tab == i
                                    ? const Color(0xFF0E7A28)
                                    : Colors.white70,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 340),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: SingleChildScrollView(
                  child: tab == 0
                      ? Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Sound',
                                style: AppTheme.body(
                                  15,
                                  color: const Color(0xFF0E7A28),
                                ),
                              ),
                            ),
                            Switch(
                              value: _sound,
                              onChanged: (v) {
                                setState(() => _sound = v);
                                setLocal(() {});
                              },
                            ),
                          ],
                        )
                      : tab == 1
                      ? Text(
                          'My invest: ${BountyFootballEngine.totalBet(_bets)}\n'
                          'Balance: $_balance test coins',
                          style: AppTheme.body(
                            15,
                            color: const Color(0xFF0E7A28),
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '1. There are ten sports teams in front of you. '
                              'Choose one of the teams that you expect to win to compete\n'
                              '2. After the lottery is over, the highlight will eventually '
                              'stay at a certain sports team. If you guess the team, you '
                              'will receive a multiple bonus corresponding to the team.\n'
                              '3. Odds description',
                              style: AppTheme.body(
                                14,
                                color: const Color(0xFF0E7A28),
                              ),
                            ),
                            const SizedBox(height: 10),
                            for (var r = 0; r < 5; r++)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Row(
                                  children: [
                                    for (final i in [r * 2, r * 2 + 1])
                                      Expanded(
                                        child: Row(
                                          children: [
                                            _shield(
                                              BountyFootballEngine.teams[i],
                                              30,
                                            ),
                                            const SizedBox(width: 10),
                                            Text(
                                              'X${BountyFootballEngine.teams[i].multiplier}',
                                              style: AppTheme.display(20)
                                                  .copyWith(
                                                    color: const Color(
                                                      0xFF0E7A28,
                                                    ),
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            Text(
                              'These are test coins only.',
                              style: AppTheme.body(
                                12,
                                color: const Color(0xFF0E7A28),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---- Painters: stadium, ribbon, ball, shield, chip, stand, grid ----

class _StadiumPainter extends CustomPainter {
  const _StadiumPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Night sky / stadium roof.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0A1E5E), Color(0xFF123A8F), Color(0xFF1B6B2A)],
          stops: [0, 0.34, 0.55],
        ).createShader(Offset.zero & size),
    );
    // Roof geometry facets.
    final facet = Paint()..color = Colors.white.withValues(alpha: 0.06);
    for (var i = 0; i < 5; i++) {
      final path = Path()
        ..moveTo(w * i / 5, 0)
        ..lineTo(w * (i + 1) / 5, 0)
        ..lineTo(w / 2, h * 0.16)
        ..close();
      canvas.drawPath(path, facet);
    }
    // Crowd band with speckles.
    final crowdTop = h * 0.20;
    final crowdBottom = h * 0.36;
    canvas.drawRect(
      Rect.fromLTRB(0, crowdTop, w, crowdBottom),
      Paint()..color = const Color(0xFF2A3F7A),
    );
    final random = Random(42);
    final dot = Paint();
    for (var i = 0; i < 900; i++) {
      dot.color = Colors.white.withValues(
        alpha: 0.25 + random.nextDouble() * 0.6,
      );
      canvas.drawCircle(
        Offset(
          random.nextDouble() * w,
          crowdTop + random.nextDouble() * (crowdBottom - crowdTop),
        ),
        1.1,
        dot,
      );
    }
    // Floodlights and beams.
    for (final fx in [0.06, 0.28, 0.5, 0.72, 0.94]) {
      final origin = Offset(w * fx, h * 0.17);
      final beam = Path()
        ..moveTo(origin.dx, origin.dy)
        ..lineTo(origin.dx - w * 0.09, h * 0.40)
        ..lineTo(origin.dx + w * 0.09, h * 0.40)
        ..close();
      canvas.drawPath(
        beam,
        Paint()..color = Colors.white.withValues(alpha: 0.13),
      );
      canvas.drawCircle(
        origin,
        7,
        Paint()
          ..color = Colors.white
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawCircle(origin, 3.5, Paint()..color = Colors.white);
    }
    // Pitch with mowing stripes.
    final pitchTop = h * 0.36;
    for (var i = 0; i < 8; i++) {
      canvas.drawRect(
        Rect.fromLTRB(
          0,
          pitchTop + (h - pitchTop) * i / 8,
          w,
          pitchTop + (h - pitchTop) * (i + 1) / 8,
        ),
        Paint()
          ..color = i.isEven
              ? const Color(0xFF2E8B3A)
              : const Color(0xFF27802F),
      );
    }
    // Grass speckle.
    for (var i = 0; i < 1400; i++) {
      dot.color = (random.nextBool() ? Colors.white : Colors.black).withValues(
        alpha: 0.08,
      );
      canvas.drawCircle(
        Offset(
          random.nextDouble() * w,
          pitchTop + random.nextDouble() * (h - pitchTop),
        ),
        1,
        dot,
      );
    }
    // Pitch white lines.
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, h * 0.52), Offset(w, h * 0.52), line);
    canvas.drawLine(Offset(0, h * 0.86), Offset(w, h * 0.86), line);
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w / 2, h * 0.86),
        width: w * 0.72,
        height: h * 0.16,
      ),
      pi,
      pi,
      false,
      line,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final dark = Color.lerp(color, Colors.black, 0.35)!;
    // Folded ends.
    for (final left in [true, false]) {
      final path = Path();
      if (left) {
        path
          ..moveTo(0, h * 0.35)
          ..lineTo(w * 0.09, h * 0.22)
          ..lineTo(w * 0.09, h * 0.95)
          ..lineTo(0, h * 0.8)
          ..lineTo(w * 0.035, h * 0.57)
          ..close();
      } else {
        path
          ..moveTo(w, h * 0.35)
          ..lineTo(w * 0.91, h * 0.22)
          ..lineTo(w * 0.91, h * 0.95)
          ..lineTo(w, h * 0.8)
          ..lineTo(w * 0.965, h * 0.57)
          ..close();
      }
      canvas.drawPath(path, Paint()..color = dark);
    }
    // Main band.
    final band = RRect.fromRectAndRadius(
      Rect.fromLTRB(w * 0.06, h * 0.08, w * 0.94, h * 0.82),
      Radius.circular(h * 0.12),
    );
    canvas.drawRRect(
      band,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(color, Colors.white, 0.25)!, color, dark],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant _RibbonPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _BallPainter extends CustomPainter {
  const _BallPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.4, -0.4),
          colors: [Colors.white, Color(0xFFCFD8DC)],
        ).createShader(Offset.zero & size),
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(Offset.zero & size));
    final black = Paint()..color = const Color(0xFF212121);
    void pentagon(Offset c, double pr) {
      final path = Path();
      for (var i = 0; i < 5; i++) {
        final a = -pi / 2 + i * 2 * pi / 5;
        final p = c + Offset(cos(a) * pr, sin(a) * pr);
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      path.close();
      canvas.drawPath(path, black);
    }

    pentagon(center, r * 0.34);
    for (var i = 0; i < 5; i++) {
      final a = -pi / 2 + i * 2 * pi / 5 + 0.3;
      pentagon(center + Offset(cos(a) * r * 0.95, sin(a) * r * 0.95), r * 0.3);
    }
    canvas.restore();
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.black26,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ShieldPainter extends CustomPainter {
  const _ShieldPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Path shield(double inset) => Path()
      ..moveTo(inset, h * 0.06)
      ..lineTo(w - inset, h * 0.06)
      ..lineTo(w - inset, h * 0.5)
      ..quadraticBezierTo(w - inset, h * 0.82, w / 2, h - inset)
      ..quadraticBezierTo(inset, h * 0.82, inset, h * 0.5)
      ..close();
    canvas.drawPath(shield(0), Paint()..color = const Color(0xFFFFD54F));
    canvas.drawPath(
      shield(w * 0.07),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(color, Colors.white, 0.3)!, color],
        ).createShader(Offset.zero & size),
    );
    // Top stripe and star.
    canvas.save();
    canvas.clipPath(shield(w * 0.07));
    canvas.drawRect(
      Rect.fromLTRB(0, h * 0.06, w, h * 0.24),
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
    canvas.restore();
    final star = Path();
    final c = Offset(w / 2, h * 0.18);
    for (var i = 0; i < 10; i++) {
      final a = -pi / 2 + i * pi / 5;
      final rr = i.isEven ? w * 0.11 : w * 0.045;
      final p = c + Offset(cos(a) * rr, sin(a) * rr);
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    star.close();
    canvas.drawPath(star, Paint()..color = const Color(0xFFFFB300));
  }

  @override
  bool shouldRepaint(covariant _ShieldPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _ChipPainter extends CustomPainter {
  const _ChipPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    canvas.drawCircle(center, r, Paint()..color = color);
    // White edge dashes.
    final dash = Paint()..color = Colors.white;
    for (var i = 0; i < 8; i++) {
      final a = i * pi / 4;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(a);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(r * 0.72, -r * 0.13, r * 0.98, r * 0.13),
          Radius.circular(r * 0.06),
        ),
        dash,
      );
      canvas.restore();
    }
    canvas.drawCircle(
      center,
      r * 0.68,
      Paint()..color = Color.lerp(color, Colors.black, 0.18)!,
    );
    canvas.drawCircle(
      center,
      r * 0.68,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white54,
    );
  }

  @override
  bool shouldRepaint(covariant _ChipPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _StandPainter extends CustomPainter {
  const _StandPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.12, 0)
      ..lineTo(size.width * 0.88, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD7A86E), Color(0xFF8D5A2B)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GridPainter extends CustomPainter {
  const _GridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = const Color(0xFF1B4D24).withValues(alpha: 0.65)
      ..strokeWidth = 1.6;
    canvas.drawLine(
      Offset(size.width / 2, 0),
      Offset(size.width / 2, size.height),
      line,
    );
    for (var i = 1; i < 5; i++) {
      canvas.drawLine(
        Offset(0, size.height * i / 5),
        Offset(size.width, size.height * i / 5),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
