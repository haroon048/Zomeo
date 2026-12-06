import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/mock_data.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';
import 'room_screen.dart';

class CreateRoomSheet extends StatefulWidget {
  const CreateRoomSheet({super.key});
  @override
  State<CreateRoomSheet> createState() => _CreateRoomSheetState();
}

class _CreateRoomSheetState extends State<CreateRoomSheet> {
  final _nameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  String _category = 'Chat';
  bool _locked = false;
  int _bg = 0;
  String? _error;

  static const List<String> _bgNames = ['Lavender', 'Peach', 'Mint', 'Rose'];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(color: AppTheme.line, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 12),
            Text('Create a room', style: AppTheme.display(18)),
            const SizedBox(height: 14),
            Text('Room name', style: AppTheme.body(12, weight: FontWeight.w700, color: AppTheme.muted)),
            const SizedBox(height: 6),
            TextField(
              controller: _nameCtrl,
              maxLength: 30,
              decoration: InputDecoration(hintText: 'Friday night talk', errorText: _error),
            ),
            const SizedBox(height: 12),
            Text('Category', style: AppTheme.body(12, weight: FontWeight.w700, color: AppTheme.muted)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: MockData.categories.skip(1).map((c) {
                final selected = _category == c;
                return ChoiceChip(
                  label: Text(c, style: AppTheme.body(13, color: selected ? AppTheme.darkText : AppTheme.muted)),
                  selected: selected,
                  selectedColor: AppTheme.gold2,
                  backgroundColor: AppTheme.card2,
                  side: BorderSide(color: selected ? AppTheme.gold : AppTheme.line),
                  onSelected: (_) => setState(() => _category = c),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.lock, size: 18, color: AppTheme.gold),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Lock room', style: AppTheme.body(14, weight: FontWeight.w700)),
                      Text('Guests need a password to join', style: AppTheme.body(12, color: AppTheme.muted)),
                    ],
                  ),
                ),
                Switch(
                  value: _locked,
                  activeThumbColor: AppTheme.gold,
                  onChanged: (v) => setState(() => _locked = v),
                ),
              ],
            ),
            if (_locked) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _passwordCtrl,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(hintText: '4-digit password'),
              ),
            ],
            const SizedBox(height: 14),
            Text('Background', style: AppTheme.body(12, weight: FontWeight.w700, color: AppTheme.muted)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: _bgNames.asMap().entries.map((e) {
                final selected = _bg == e.key;
                return ChoiceChip(
                  label: Text(e.value, style: AppTheme.body(13, color: selected ? AppTheme.darkText : AppTheme.muted)),
                  selected: selected,
                  selectedColor: AppTheme.gold2,
                  backgroundColor: AppTheme.card2,
                  side: BorderSide(color: selected ? AppTheme.gold : AppTheme.line),
                  onSelected: (_) => setState(() => _bg = e.key),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: GoldButton(label: 'Create room', onPressed: _create),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _create() {
    final name = _nameCtrl.text.trim();
    if (name.length < 3) {
      setState(() => _error = 'Room name needs at least 3 characters.');
      return;
    }
    if (_locked && _passwordCtrl.text.trim().length != 4) {
      setState(() => _error = 'Enter a 4-digit password for a locked room.');
      return;
    }
    final state = context.read<AppState>();
    Navigator.of(context).pop();
    state.createRoom(name, _category);
    state.roomLocked = _locked;
    state.roomBg = _bg;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RoomScreen()));
  }
}
