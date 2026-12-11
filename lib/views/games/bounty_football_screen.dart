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
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_phase == _Phase.betting) {
        if (_seconds > 1) {
          setState(() => _seconds--);
        } else {
          _draw();
        }
      }
    });
  }

  void _place(int team) {
    if (_phase != _Phase.betting) return;
    if (_balance < _chip) {
      _snack('Test coins khatam hain');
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
      _snack('Repeat ke liye test coins kam hain');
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

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  String _fmt(int v) => v >= 1000
      ? '${(v / 1000).toStringAsFixed(v % 1000 == 0 ? 0 : 1)}K'
      : '$v';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0D2B6B), Color(0xFF14532D), Color(0xFF1B7A2E)],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, c) {
              final board = min(c.maxWidth - 16, c.maxHeight * 0.52);
              return SingleChildScrollView(
                child: Column(
                  children: [
                    _header(),
                    _toolbar(),
                    const SizedBox(height: 6),
                    SizedBox(width: board, height: board, child: _board(board)),
                    _statusRow(),
                    _historyStrip(),
                    const SizedBox(height: 8),
                    _chips(),
                    const SizedBox(height: 10),
                    Text(
                      'Test coins only — real wallet se paisa nahi katega',
                      style: AppTheme.body(11, color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _header() => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.emoji_events, color: Color(0xFFFFD54F), size: 30),
        const SizedBox(width: 6),
        Flexible(
          child: FittedBox(
            child: Text(
              'BOUNTY FOOTBALL',
              style: AppTheme.display(34)
                  .copyWith(color: Colors.white)
                  .copyWith(
                    shadows: const [
                      Shadow(color: Colors.black54, blurRadius: 6),
                    ],
                  ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        const Icon(Icons.sports_soccer, color: Colors.white, size: 32),
      ],
    ),
  );

  Widget _iconBtn(IconData icon, VoidCallback onTap) => Material(
    color: const Color(0xFF43A047),
    shape: const CircleBorder(side: BorderSide(color: Colors.white54)),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    ),
  );

  Widget _toolbar() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    child: Row(
      children: [
        _iconBtn(Icons.arrow_back, _leave),
        const SizedBox(width: 8),
        _iconBtn(Icons.people, _players),
        const SizedBox(width: 6),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF66BB6A), Color(0xFF2E7D32)],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    'Balance',
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(13, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.monetization_on,
                  color: Color(0xFFFFD54F),
                  size: 18,
                ),
                const SizedBox(width: 4),
                Text(
                  '$_balance',
                  style: AppTheme.body(
                    14,
                    weight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        _iconBtn(Icons.help_outline, _rules),
        const SizedBox(width: 8),
        _iconBtn(
          _sound ? Icons.volume_up : Icons.volume_off,
          () => setState(() => _sound = !_sound),
        ),
      ],
    ),
  );

  Widget _board(double size) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(
              colors: [Color(0xFF2E8B3A), Color(0xFF14532D)],
            ),
            border: Border.all(color: const Color(0xFFFFB300), width: 7),
            boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 18)],
          ),
        ),
        for (var i = 0; i < 24; i++)
          Positioned(
            left: size / 2 + cos(i * pi / 12) * (size / 2 - 4) - 4,
            top: size / 2 + sin(i * pi / 12) * (size / 2 - 4) - 4,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i.isEven
                    ? const Color(0xFFFFECB3)
                    : const Color(0xFFFF8F00),
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.all(size * 0.075),
          child: ClipOval(
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              itemCount: BountyFootballEngine.teams.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 1.55,
              ),
              itemBuilder: (_, i) => _cell(i),
            ),
          ),
        ),
        Positioned(
          top: 2,
          right: 6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: _phase == _Phase.betting
                  ? const Color(0xFF2E7D32)
                  : const Color(0xFFEF6C00),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFFFD54F), width: 2),
            ),
            child: Text(
              _phase == _Phase.betting ? '${_seconds}s' : 'GO',
              style: AppTheme.body(
                14,
                weight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ),
        if (_phase == _Phase.result && _winner != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFFFD54F), width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${BountyFootballEngine.teams[_winner!].name} WIN',
                  style: AppTheme.display(
                    20,
                  ).copyWith(color: const Color(0xFFFFD54F)),
                ),
                Text(
                  _lastWin > 0
                      ? '+$_lastWin test coins'
                      : 'Is round mein win nahi',
                  style: AppTheme.body(13, color: Colors.white),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _cell(int i) {
    final team = BountyFootballEngine.teams[i];
    final bet = _bets[i] ?? 0;
    final active = _highlight == i;
    return InkWell(
      onTap: () => _place(i),
      child: Container(
        decoration: BoxDecoration(
          color: active
              ? const Color(0xFFFFD54F).withValues(alpha: 0.55)
              : Colors.white.withValues(alpha: 0.05),
          border: Border.all(color: Colors.white24),
        ),
        child: Stack(
          children: [
            Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: team.color,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Text(
                        team.short,
                        style: AppTheme.body(
                          11,
                          weight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'X${team.multiplier}',
                      style: AppTheme.display(
                        20,
                      ).copyWith(color: Colors.white.withValues(alpha: 0.75)),
                    ),
                  ],
                ),
              ),
            ),
            if (bet > 0)
              Positioned(
                right: 4,
                bottom: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1565C0),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Text(
                    _fmt(bet),
                    style: AppTheme.body(
                      11,
                      weight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _statusRow() => Padding(
    padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('NO.$_round', style: AppTheme.body(12, color: Colors.white)),
              Text(
                'My invest: ${BountyFootballEngine.totalBet(_bets)}',
                style: AppTheme.body(12, color: Colors.white70),
              ),
            ],
          ),
        ),
        ElevatedButton(
          onPressed: _phase == _Phase.betting && _lastBets.isNotEmpty
              ? _repeat
              : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFFD54F),
            foregroundColor: Colors.black87,
            shape: const CircleBorder(),
            padding: const EdgeInsets.all(18),
          ),
          child: Text(
            'REPEAT',
            style: AppTheme.body(10, weight: FontWeight.w900),
          ),
        ),
      ],
    ),
  );

  Widget _historyStrip() => Container(
    height: 38,
    margin: const EdgeInsets.symmetric(horizontal: 14),
    padding: const EdgeInsets.symmetric(horizontal: 8),
    decoration: BoxDecoration(
      color: const Color(0xFF14532D),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(0xFFFFB300), width: 2),
    ),
    child: _history.isEmpty
        ? Center(
            child: Text(
              'History yahan ayegi',
              style: AppTheme.body(12, color: Colors.white70),
            ),
          )
        : ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _history.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, i) {
              final t = BountyFootballEngine.teams[_history[i]];
              return Center(
                child: CircleAvatar(
                  radius: 13,
                  backgroundColor: t.color,
                  child: Text(
                    t.short,
                    style: AppTheme.body(
                      9,
                      weight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              );
            },
          ),
  );

  Widget _chips() {
    const colors = [
      Color(0xFF2ECC71),
      Color(0xFF2196F3),
      Color(0xFF9C27B0),
      Color(0xFFFFB300),
      Color(0xFFE53935),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          for (var i = 0; i < BountyFootballEngine.chips.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: InkWell(
                  onTap: () =>
                      setState(() => _chip = BountyFootballEngine.chips[i]),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10243E),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _chip == BountyFootballEngine.chips[i]
                            ? const Color(0xFFFFD54F)
                            : Colors.white24,
                        width: _chip == BountyFootballEngine.chips[i] ? 3 : 1,
                      ),
                    ),
                    child: Center(
                      child: Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colors[i],
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                        child: Text(
                          _fmt(BountyFootballEngine.chips[i]),
                          style: AppTheme.body(
                            14,
                            weight: FontWeight.w900,
                            color: Colors.white,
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
    );
  }

  Future<void> _leave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Leave game?'),
        content: const Text('Are you sure to leave the game?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.pop(context);
  }

  void _players() => showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('PLAYER LIST'),
      content: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.person)),
        title: const Text('You'),
        trailing: Text('$_balance'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  void _rules() => showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Game Rules'),
      content: const Text(
        'Chip choose karo, 15 seconds ke andar kisi team par tap karke lagao. '
        'Phir light ghoom kar winning team choose karegi. Jeet = lagaye coins x team multiplier. '
        'Zyada multiplier wali team ke jeetne ke chance kam hote hain. Ye sirf test coins hain.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Samajh gaya'),
        ),
      ],
    ),
  );
}
