import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import 'ludo_engine.dart';

class _LudoPlayer {
  const _LudoPlayer({
    required this.color,
    required this.name,
    required this.isAi,
    this.user,
  });

  final int color;
  final String name;
  final bool isAi;
  final AppUser? user;
}

class LudoScreen extends StatefulWidget {
  const LudoScreen({super.key, this.humanUser});

  final AppUser? humanUser;

  @override
  State<LudoScreen> createState() => _LudoScreenState();
}

class _LudoScreenState extends State<LudoScreen>
    with SingleTickerProviderStateMixin {
  static const List<List<Color>> _colors = [
    [Color(0xFFFF6B81), Color(0xFFE84118)],
    [Color(0xFF2ED573), Color(0xFF009432)],
    [Color(0xFFFFC312), Color(0xFFF79F1F)],
    [Color(0xFF54A0FF), Color(0xFF2E4BFF)],
  ];
  static const List<String> _colorNames = ['Red', 'Green', 'Yellow', 'Blue'];
  static const List<String> _aiNames = ['Zara', 'Ali', 'Mahnoor'];

  bool _vsAi = true;
  int _passPlayers = 4;
  bool _started = false;
  bool _busy = false;
  bool _rolling = false;
  int _diceFace = 6;
  double _diceTurns = 0;
  String _message = '';
  int _generation = 0;

  late LudoEngine _engine;
  List<_LudoPlayer> _players = const [];
  List<List<int>> _visual = List.generate(4, (_) => List.filled(4, -1));

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  )..repeat(reverse: true);

  final Random _random = Random();

  @override
  void dispose() {
    _generation++;
    _pulse.dispose();
    super.dispose();
  }

  _LudoPlayer get _currentPlayer =>
      _players.firstWhere((p) => p.color == _engine.current);

  bool get _humanTurn => _started && !_currentPlayer.isAi && !_engine.gameOver;

  void _startGame() {
    _generation++;
    final humanName = widget.humanUser?.name.trim().isNotEmpty == true
        ? widget.humanUser!.name.trim()
        : 'You';
    if (_vsAi) {
      _players = [
        _LudoPlayer(
          color: 0,
          name: humanName,
          isAi: false,
          user: widget.humanUser,
        ),
        for (var i = 0; i < 3; i++)
          _LudoPlayer(color: i + 1, name: _aiNames[i], isAi: true),
      ];
    } else {
      final colors = switch (_passPlayers) {
        2 => const [0, 2],
        3 => const [0, 1, 2],
        _ => const [0, 1, 2, 3],
      };
      _players = [
        for (var i = 0; i < colors.length; i++)
          _LudoPlayer(
            color: colors[i],
            name: i == 0 ? humanName : 'Player ${i + 1}',
            isAi: false,
            user: i == 0 ? widget.humanUser : null,
          ),
      ];
    }
    _engine = LudoEngine(activeColors: _players.map((p) => p.color).toList());
    _visual = List.generate(4, (_) => List.filled(4, -1));
    setState(() {
      _started = true;
      _busy = false;
      _rolling = false;
      _diceFace = 6;
      _message = '${_currentPlayer.name} ki baari hai — dice roll karo!';
    });
  }

  Future<void> _rollDice() async {
    if (_busy || _engine.dice != null || _engine.gameOver) return;
    final gen = _generation;
    setState(() {
      _busy = true;
      _rolling = true;
    });
    HapticFeedback.lightImpact();
    for (var i = 0; i < 9; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 65));
      if (!mounted || gen != _generation) return;
      setState(() {
        _diceFace = _random.nextInt(6) + 1;
        _diceTurns += 0.25;
      });
    }
    final value = _engine.roll();
    setState(() {
      _rolling = false;
      _diceFace = value;
    });
    HapticFeedback.selectionClick();

    if (_engine.forfeited) {
      setState(
        () => _message =
            'Teen 6 lagataar! ${_currentPlayer.name} ki baari khatam.',
      );
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      if (!mounted || gen != _generation) return;
      _engine.endTurn();
      setState(() {
        _busy = false;
        _message = '${_currentPlayer.name} ki baari hai — dice roll karo!';
      });
      _maybeAiTurn();
      return;
    }

    final legal = _engine.legalMoves;
    if (legal.isEmpty) {
      setState(
        () =>
            _message = '${_currentPlayer.name} ko $value mila, koi move nahi.',
      );
      await Future<void>.delayed(const Duration(milliseconds: 1000));
      if (!mounted || gen != _generation) return;
      _engine.endTurn();
      setState(() {
        _busy = false;
        _message = '${_currentPlayer.name} ki baari hai — dice roll karo!';
      });
      _maybeAiTurn();
      return;
    }

    setState(() {
      _busy = false;
      _message = _currentPlayer.isAi
          ? '${_currentPlayer.name} ko $value mila…'
          : '$value mila! Chamakta hua token tap karo.';
    });

    if (_currentPlayer.isAi) {
      await Future<void>.delayed(const Duration(milliseconds: 650));
      if (!mounted || gen != _generation) return;
      final choice = _engine.chooseAiMove(_engine.current, value);
      if (choice != null) await _moveToken(choice);
    }
  }

  Future<void> _moveToken(int tokenIndex) async {
    if (_busy || _engine.dice == null) return;
    final gen = _generation;
    final color = _engine.current;
    final from = _engine.tokens[color][tokenIndex];
    final to = from == -1 ? 0 : from + _engine.dice!;
    setState(() => _busy = true);
    HapticFeedback.lightImpact();

    if (from == -1) {
      setState(() => _visual[color][tokenIndex] = 0);
      await Future<void>.delayed(const Duration(milliseconds: 320));
    } else {
      for (var step = from + 1; step <= to; step++) {
        if (!mounted || gen != _generation) return;
        setState(() => _visual[color][tokenIndex] = step);
        HapticFeedback.selectionClick();
        await Future<void>.delayed(const Duration(milliseconds: 170));
      }
    }
    if (!mounted || gen != _generation) return;

    final result = _engine.move(tokenIndex);
    // Sync visuals (captured tokens fly back to base).
    setState(() {
      _visual = _engine.tokens.map((row) => List<int>.from(row)).toList();
    });
    if (result.captured > 0) HapticFeedback.mediumImpact();
    await Future<void>.delayed(const Duration(milliseconds: 380));
    if (!mounted || gen != _generation) return;

    setState(() {
      _busy = false;
      if (_engine.gameOver) {
        _message = 'Game khatam!';
      } else if (result.playerFinished) {
        _message =
            '${_playerName(result.color)} finish! Rank ${_engine.rankings.length} 🎉';
      } else if (result.captured > 0) {
        _message =
            '${_playerName(result.color)} ne token kaat diya! Ek aur baari.';
      } else if (result.finishedToken) {
        _message = 'Token ghar pohanch gaya! Ek aur baari.';
      } else if (result.extraTurn) {
        _message = '${_currentPlayer.name} ko 6 mila — ek aur baari!';
      } else {
        _message = '${_currentPlayer.name} ki baari hai — dice roll karo!';
      }
    });

    if (_engine.gameOver) {
      _showCelebration();
    } else {
      _maybeAiTurn();
    }
  }

  String _playerName(int color) =>
      _players.firstWhere((p) => p.color == color).name;

  void _maybeAiTurn() {
    if (!_started || _engine.gameOver || !_currentPlayer.isAi) return;
    final gen = _generation;
    Future<void>.delayed(const Duration(milliseconds: 750), () {
      if (!mounted || gen != _generation || _busy) return;
      if (_currentPlayer.isAi && _engine.dice == null) _rollDice();
    });
  }

  void _showCelebration() {
    HapticFeedback.heavyImpact();
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.emoji_events, color: Color(0xFFF7B731), size: 30),
            SizedBox(width: 8),
            Expanded(child: Text('Ludo Results')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < _engine.rankings.length; i++)
              ListTile(
                dense: true,
                leading: CircleAvatar(
                  backgroundColor: _colors[_engine.rankings[i]].last,
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                title: Text(
                  _playerName(_engine.rankings[i]),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(_colorNames[_engine.rankings[i]]),
                trailing: i == 0
                    ? const Icon(Icons.emoji_events, color: Color(0xFFF7B731))
                    : null,
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              setState(() => _started = false);
            },
            child: const Text('Menu'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _startGame();
            },
            child: const Text('Play again'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF141433), Color(0xFF2B1055), Color(0xFF0F3460)],
          ),
        ),
        child: SafeArea(child: _started ? _gameView() : _setupView()),
      ),
    );
  }

  // ---------------------------------------------------------------- setup
  Widget _setupView() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back, color: Colors.white),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'FREE PLAY',
                style: AppTheme.body(
                  11,
                  weight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Center(
          child: RichText(
            text: TextSpan(
              style: AppTheme.display(56).copyWith(
                letterSpacing: 2,
                shadows: const [Shadow(color: Colors.black45, blurRadius: 18)],
              ),
              children: [
                TextSpan(
                  text: 'L',
                  style: TextStyle(color: _colors[0].first),
                ),
                TextSpan(
                  text: 'U',
                  style: TextStyle(color: _colors[3].first),
                ),
                TextSpan(
                  text: 'D',
                  style: TextStyle(color: _colors[1].first),
                ),
                TextSpan(
                  text: 'O',
                  style: TextStyle(color: _colors[2].first),
                ),
              ],
            ),
          ),
        ),
        Center(
          child: Text(
            'Zomeo Ludo — doston ke sath khelo',
            style: AppTheme.body(14, color: Colors.white70),
          ),
        ),
        const SizedBox(height: 28),
        _modeCard(
          selected: _vsAi,
          icon: Icons.smart_toy,
          title: 'Vs AI',
          subtitle: 'Tum + 3 smart computer players',
          onTap: () => setState(() => _vsAi = true),
        ),
        const SizedBox(height: 12),
        _modeCard(
          selected: !_vsAi,
          icon: Icons.groups,
          title: 'Pass & Play',
          subtitle: 'Ek hi mobile par 2–4 dost',
          onTap: () => setState(() => _vsAi = false),
        ),
        if (!_vsAi) ...[
          const SizedBox(height: 18),
          Text(
            'Kitne players?',
            style: AppTheme.body(
              15,
              weight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final n in [2, 3, 4]) ...[
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _passPlayers = n),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: _passPlayers == n
                            ? const LinearGradient(
                                colors: [Color(0xFFFFC312), Color(0xFFFF7A2F)],
                              )
                            : null,
                        color: _passPlayers == n
                            ? null
                            : Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        '$n',
                        style: AppTheme.display(20).copyWith(
                          color: _passPlayers == n
                              ? const Color(0xFF1A1405)
                              : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
                if (n != 4) const SizedBox(width: 10),
              ],
            ],
          ),
        ],
        const SizedBox(height: 28),
        SizedBox(
          height: 58,
          child: FilledButton.icon(
            onPressed: _startGame,
            icon: const Icon(Icons.play_arrow, size: 28),
            label: Text(
              'Game Shuru Karo',
              style: AppTheme.body(17, weight: FontWeight.w900),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFFC312),
              foregroundColor: const Color(0xFF1A1405),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Rules: 6 par token bahar • dusre ka token kaato to extra baari • '
          'star wali jagah safe hai • ghar ke liye exact number chahiye.',
          textAlign: TextAlign.center,
          style: AppTheme.body(12, color: Colors.white60),
        ),
      ],
    );
  }

  Widget _modeCard({
    required bool selected,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: selected ? 0.20 : 0.10),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? const Color(0xFFFFC312)
                : Colors.white.withValues(alpha: 0.22),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF7B5CFF), Color(0xFF54A0FF)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTheme.display(19).copyWith(color: Colors.white),
                  ),
                  Text(
                    subtitle,
                    style: AppTheme.body(13, color: Colors.white70),
                  ),
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle : Icons.circle_outlined,
              color: selected ? const Color(0xFFFFC312) : Colors.white38,
            ),
          ],
        ),
      ),
    );
  }

  // ----------------------------------------------------------------- game
  Widget _gameView() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boardSize = min(
          constraints.maxWidth - 20,
          constraints.maxHeight - 268,
        ).clamp(240.0, 560.0);
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 2, 12, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                  Text(
                    'LUDO',
                    style: AppTheme.display(
                      22,
                    ).copyWith(color: Colors.white, letterSpacing: 2),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Restart',
                    onPressed: _startGame,
                    icon: const Icon(Icons.restart_alt, color: Colors.white),
                  ),
                  IconButton(
                    tooltip: 'Menu',
                    onPressed: () => setState(() => _started = false),
                    icon: const Icon(Icons.home, color: Colors.white),
                  ),
                ],
              ),
            ),
            const Spacer(),
            _playerRow(top: true),
            const SizedBox(height: 8),
            Center(child: _board(boardSize)),
            const SizedBox(height: 8),
            _playerRow(top: false),
            const Spacer(),
            _controls(),
            const SizedBox(height: 12),
          ],
        );
      },
    );
  }

  Widget _playerRow({required bool top}) {
    // Top row: red/green corners, bottom row: blue/yellow corners.
    final wanted = top ? const [0, 1] : const [3, 2];
    final rowPlayers = [
      for (final c in wanted) ..._players.where((p) => p.color == c),
    ];
    if (rowPlayers.isEmpty) return const SizedBox(height: 52);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          for (var i = 0; i < rowPlayers.length; i++) ...[
            Expanded(child: _playerCard(rowPlayers[i])),
            if (i != rowPlayers.length - 1) const SizedBox(width: 10),
          ],
          if (rowPlayers.length == 1) const Spacer(),
        ],
      ),
    );
  }

  Widget _playerCard(_LudoPlayer player) {
    final isTurn = _engine.current == player.color && !_engine.gameOver;
    final rankIndex = _engine.rankings.indexOf(player.color);
    final finished = _engine.finishedCount(player.color);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: isTurn ? 0.24 : 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isTurn
              ? _colors[player.color].first
              : Colors.white.withValues(alpha: 0.18),
          width: isTurn ? 2.4 : 1,
        ),
        boxShadow: isTurn
            ? [
                BoxShadow(
                  color: _colors[player.color].first.withValues(alpha: 0.55),
                  blurRadius: 16,
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          if (player.user != null)
            AvatarWidget(user: player.user!, size: 34, framed: true)
          else
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: _colors[player.color]),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Text(
                player.name.characters.first.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  player.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    13,
                    weight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                Text(
                  rankIndex >= 0 && _engine.isFinishedColor(player.color)
                      ? 'Rank ${rankIndex + 1} 🏆'
                      : isTurn
                      ? (player.isAi ? 'AI ki baari…' : 'Tumhari baari')
                      : _colorNames[player.color],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(11, color: Colors.white70),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 4; i++)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(left: 3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < finished
                        ? const Color(0xFFFFC312)
                        : Colors.white.withValues(alpha: 0.25),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _controls() {
    final canRoll = !_busy && _humanTurn && _engine.dice == null && !_rolling;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
              ),
              child: Text(
                _message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(
                  13,
                  weight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          InkWell(
            onTap: canRoll ? _rollDice : null,
            borderRadius: BorderRadius.circular(18),
            child: AnimatedRotation(
              turns: _diceTurns,
              duration: const Duration(milliseconds: 180),
              child: _dice(_diceFace, active: canRoll),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            height: 58,
            child: FilledButton(
              onPressed: canRoll ? _rollDice : null,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFFC312),
                foregroundColor: const Color(0xFF1A1405),
                disabledBackgroundColor: Colors.white24,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                'ROLL',
                style: AppTheme.body(15, weight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dice(int face, {required bool active}) {
    const pips = <int, List<Alignment>>{
      1: [Alignment.center],
      2: [Alignment.topLeft, Alignment.bottomRight],
      3: [Alignment.topLeft, Alignment.center, Alignment.bottomRight],
      4: [
        Alignment.topLeft,
        Alignment.topRight,
        Alignment.bottomLeft,
        Alignment.bottomRight,
      ],
      5: [
        Alignment.topLeft,
        Alignment.topRight,
        Alignment.center,
        Alignment.bottomLeft,
        Alignment.bottomRight,
      ],
      6: [
        Alignment.topLeft,
        Alignment.centerLeft,
        Alignment.bottomLeft,
        Alignment.topRight,
        Alignment.centerRight,
        Alignment.bottomRight,
      ],
    };
    return Container(
      width: 58,
      height: 58,
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFE4E7F5)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: active ? const Color(0xFFFFC312) : Colors.white38,
          width: active ? 3 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: active
                ? const Color(0xFFFFC312).withValues(alpha: 0.6)
                : Colors.black38,
            blurRadius: active ? 18 : 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          for (final alignment in pips[face]!)
            Align(
              alignment: alignment,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: face == 1
                      ? const Color(0xFFE84118)
                      : const Color(0xFF23234A),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- board
  static const List<List<int>> _track = [
    [6, 1],
    [6, 2],
    [6, 3],
    [6, 4],
    [6, 5],
    [5, 6],
    [4, 6],
    [3, 6],
    [2, 6],
    [1, 6],
    [0, 6],
    [0, 7],
    [0, 8],
    [1, 8],
    [2, 8],
    [3, 8],
    [4, 8],
    [5, 8],
    [6, 9],
    [6, 10],
    [6, 11],
    [6, 12],
    [6, 13],
    [6, 14],
    [7, 14],
    [8, 14],
    [8, 13],
    [8, 12],
    [8, 11],
    [8, 10],
    [8, 9],
    [9, 8],
    [10, 8],
    [11, 8],
    [12, 8],
    [13, 8],
    [14, 8],
    [14, 7],
    [14, 6],
    [13, 6],
    [12, 6],
    [11, 6],
    [10, 6],
    [9, 6],
    [8, 5],
    [8, 4],
    [8, 3],
    [8, 2],
    [8, 1],
    [8, 0],
    [7, 0],
    [6, 0],
  ];

  static const List<List<List<int>>> _homeColumns = [
    [
      [7, 1],
      [7, 2],
      [7, 3],
      [7, 4],
      [7, 5],
    ],
    [
      [1, 7],
      [2, 7],
      [3, 7],
      [4, 7],
      [5, 7],
    ],
    [
      [7, 13],
      [7, 12],
      [7, 11],
      [7, 10],
      [7, 9],
    ],
    [
      [13, 7],
      [12, 7],
      [11, 7],
      [10, 7],
      [9, 7],
    ],
  ];

  /// Base slot centers in cell units (row, col).
  static List<List<double>> _baseSlots(int color) {
    final rowBase = (color == 2 || color == 3) ? 9.0 : 0.0;
    final colBase = (color == 1 || color == 2) ? 9.0 : 0.0;
    return [
      [rowBase + 1.7, colBase + 1.7],
      [rowBase + 1.7, colBase + 4.3],
      [rowBase + 4.3, colBase + 1.7],
      [rowBase + 4.3, colBase + 4.3],
    ];
  }

  List<double> _tokenCell(int color, int index, int progress) {
    if (progress == -1) return _baseSlots(color)[index];
    if (progress == 56) {
      const centers = [
        [7.0, 6.55],
        [6.55, 7.0],
        [7.0, 7.45],
        [7.45, 7.0],
      ];
      final c = centers[color];
      final dx = (index % 2 - 0.5) * 0.42;
      final dy = (index ~/ 2 - 0.5) * 0.42;
      return [c[0] + dy, c[1] + dx];
    }
    if (progress > 50) {
      final cell = _homeColumns[color][progress - 51];
      return [cell[0] + 0.5, cell[1] + 0.5];
    }
    final cell = _track[LudoEngine.globalCell(color, progress)];
    return [cell[0] + 0.5, cell[1] + 0.5];
  }

  Widget _board(double size) {
    final cell = size / 15;
    // Group tokens sharing a cell so they offset instead of hiding.
    final groups = <String, List<(int, int)>>{};
    for (final player in _players) {
      for (var i = 0; i < 4; i++) {
        final pos = _tokenCell(player.color, i, _visual[player.color][i]);
        final key = '${pos[0].toStringAsFixed(2)},${pos[1].toStringAsFixed(2)}';
        groups.putIfAbsent(key, () => []).add((player.color, i));
      }
    }
    final legal = _humanTurn && !_busy ? _engine.legalMoves : const <int>[];

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _BoardPainter(
                  colors: _colors,
                  track: _track,
                  homeColumns: _homeColumns,
                  activeColors: _players.map((p) => p.color).toSet(),
                ),
              ),
            ),
            for (final player in _players)
              for (var i = 0; i < 4; i++)
                _tokenWidget(
                  player.color,
                  i,
                  cell,
                  groups,
                  legal.contains(i) && player.color == _engine.current,
                ),
          ],
        ),
      ),
    );
  }

  Widget _tokenWidget(
    int color,
    int index,
    double cell,
    Map<String, List<(int, int)>> groups,
    bool isLegal,
  ) {
    final pos = _tokenCell(color, index, _visual[color][index]);
    final key = '${pos[0].toStringAsFixed(2)},${pos[1].toStringAsFixed(2)}';
    final group = groups[key] ?? [(color, index)];
    final slot = group.indexOf((color, index));
    final crowded = group.length > 1 && _visual[color][index] != -1;
    final tokenSize = cell * (crowded ? 0.62 : 0.86);
    var dx = 0.0;
    var dy = 0.0;
    if (crowded) {
      dx = (slot % 2 - 0.5) * cell * 0.44;
      dy = (slot ~/ 2 - 0.5) * cell * 0.44;
    }
    return AnimatedPositioned(
      key: ValueKey('token-$color-$index'),
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      left: pos[1] * cell - tokenSize / 2 + dx,
      top: pos[0] * cell - tokenSize / 2 + dy,
      width: tokenSize,
      height: tokenSize,
      child: GestureDetector(
        onTap: isLegal ? () => _moveToken(index) : null,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) {
            final scale = isLegal ? 1 + _pulse.value * 0.16 : 1.0;
            return Transform.scale(scale: scale, child: child);
          },
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(-0.35, -0.4),
                colors: [
                  Colors.white.withValues(alpha: 0.95),
                  _colors[color].first,
                  _colors[color].last,
                ],
                stops: const [0.0, 0.35, 1.0],
              ),
              border: Border.all(
                color: isLegal ? const Color(0xFFFFC312) : Colors.white,
                width: isLegal ? 3 : 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: _colors[color].last.withValues(
                    alpha: isLegal ? 0.85 : 0.45,
                  ),
                  blurRadius: isLegal ? 14 : 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Center(
              child: Container(
                width: tokenSize * 0.42,
                height: tokenSize * 0.42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.92),
                  border: Border.all(color: _colors[color].last, width: 1.6),
                ),
                child: Icon(
                  Icons.star,
                  size: tokenSize * 0.28,
                  color: _colors[color].last,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BoardPainter extends CustomPainter {
  const _BoardPainter({
    required this.colors,
    required this.track,
    required this.homeColumns,
    required this.activeColors,
  });

  final List<List<Color>> colors;
  final List<List<int>> track;
  final List<List<List<int>>> homeColumns;
  final Set<int> activeColors;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 15;
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFDFBFF), Color(0xFFE9E4FF)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bg);

    // Base quadrants.
    const origins = [
      [0, 0],
      [0, 9],
      [9, 9],
      [9, 0],
    ];
    for (var color = 0; color < 4; color++) {
      final rect = Rect.fromLTWH(
        origins[color][1] * cell,
        origins[color][0] * cell,
        cell * 6,
        cell * 6,
      );
      final active = activeColors.contains(color);
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: active
              ? colors[color]
              : [const Color(0xFFB9BDCB), const Color(0xFF8E93A6)],
        ).createShader(rect);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.deflate(3), const Radius.circular(18)),
        paint,
      );
      final inner = rect.deflate(cell * 0.85);
      canvas.drawRRect(
        RRect.fromRectAndRadius(inner, const Radius.circular(16)),
        Paint()..color = Colors.white.withValues(alpha: 0.94),
      );
      // Token slots.
      final slots = _LudoScreenState._baseSlots(color);
      for (final slot in slots) {
        final center = Offset(slot[1] * cell, slot[0] * cell);
        canvas.drawCircle(
          center,
          cell * 0.52,
          Paint()
            ..color = (active ? colors[color].first : const Color(0xFFB9BDCB))
                .withValues(alpha: 0.20),
        );
        canvas.drawCircle(
          center,
          cell * 0.52,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = active ? colors[color].last : const Color(0xFF8E93A6),
        );
      }
    }

    // Track cells.
    for (var i = 0; i < track.length; i++) {
      final row = track[i][0];
      final col = track[i][1];
      final rect = Rect.fromLTWH(
        col * cell,
        row * cell,
        cell,
        cell,
      ).deflate(1.2);
      final startColor = LudoEngine.startCell.indexOf(i);
      final isStart = startColor >= 0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(5)),
        Paint()
          ..color = isStart
              ? colors[startColor].first.withValues(alpha: 0.9)
              : Colors.white.withValues(alpha: 0.96),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(5)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0xFFD8D2EC),
      );
      if (LudoEngine.safeCells.contains(i) && !isStart) {
        _drawStar(canvas, rect.center, cell * 0.30, const Color(0xFFF7B731));
      }
      if (isStart) {
        _drawStar(canvas, rect.center, cell * 0.26, Colors.white);
      }
    }

    // Home columns.
    for (var color = 0; color < 4; color++) {
      for (final c in homeColumns[color]) {
        final rect = Rect.fromLTWH(
          c[1] * cell,
          c[0] * cell,
          cell,
          cell,
        ).deflate(1.2);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(5)),
          Paint()
            ..shader = LinearGradient(colors: colors[color]).createShader(rect),
        );
      }
    }

    // Center home triangles.
    final center = Rect.fromLTWH(cell * 6, cell * 6, cell * 3, cell * 3);
    final mid = center.center;
    final triangles = <int, List<Offset>>{
      0: [center.topLeft, center.bottomLeft, mid],
      1: [center.topLeft, center.topRight, mid],
      2: [center.topRight, center.bottomRight, mid],
      3: [center.bottomLeft, center.bottomRight, mid],
    };
    triangles.forEach((color, points) {
      final path = Path()
        ..moveTo(points[0].dx, points[0].dy)
        ..lineTo(points[1].dx, points[1].dy)
        ..lineTo(points[2].dx, points[2].dy)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(colors: colors[color]).createShader(center),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.white,
      );
    });
    canvas.drawCircle(mid, cell * 0.34, Paint()..color = Colors.white);
    _drawStar(canvas, mid, cell * 0.24, const Color(0xFFF7B731));
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Color color) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? radius : radius * 0.45;
      final angle = -pi / 2 + i * pi / 5;
      final point = center + Offset(cos(angle) * r, sin(angle) * r);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_BoardPainter oldDelegate) =>
      oldDelegate.activeColors != activeColors;
}
