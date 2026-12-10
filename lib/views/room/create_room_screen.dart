import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/app_catalog.dart';
import '../../providers/app_state.dart';
import '../../services/room_service.dart';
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
  String _category = 'Chat';
  bool _locked = false;
  bool _isVideo = false;
  bool _busy = false;
  int _bg = 0;
  String? _error;

  static const List<String> _bgNames = ['Lavender', 'Peach', 'Mint', 'Rose'];

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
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
                decoration: BoxDecoration(
                  color: AppTheme.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text('Create a room', style: AppTheme.display(18)),
            const SizedBox(height: 14),
            Text(
              'Room name',
              style: AppTheme.body(
                12,
                weight: FontWeight.w700,
                color: AppTheme.muted,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _nameCtrl,
              maxLength: 30,
              decoration: InputDecoration(
                hintText: 'Friday night talk',
                errorText: _error,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Category',
              style: AppTheme.body(
                12,
                weight: FontWeight.w700,
                color: AppTheme.muted,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AppCatalog.createRoomCategories.map((c) {
                final selected = _category == c;
                return ChoiceChip(
                  label: Text(
                    c,
                    style: AppTheme.body(
                      13,
                      color: selected ? AppTheme.darkText : AppTheme.muted,
                    ),
                  ),
                  selected: selected,
                  selectedColor: AppTheme.gold2,
                  backgroundColor: AppTheme.card2,
                  side: BorderSide(
                    color: selected ? AppTheme.gold : AppTheme.line,
                  ),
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
                      Text(
                        'Lock room',
                        style: AppTheme.body(14, weight: FontWeight.w700),
                      ),
                      Text(
                        'Only you can enter until invites are added',
                        style: AppTheme.body(12, color: AppTheme.muted),
                      ),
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
            Row(
              children: [
                const Icon(Icons.videocam, size: 18, color: AppTheme.gold),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Video room',
                    style: AppTheme.body(14, weight: FontWeight.w700),
                  ),
                ),
                Switch(
                  value: _isVideo,
                  activeThumbColor: AppTheme.gold,
                  onChanged: (v) => setState(() => _isVideo = v),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Background',
              style: AppTheme.body(
                12,
                weight: FontWeight.w700,
                color: AppTheme.muted,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: _bgNames.asMap().entries.map((e) {
                final selected = _bg == e.key;
                return ChoiceChip(
                  label: Text(
                    e.value,
                    style: AppTheme.body(
                      13,
                      color: selected ? AppTheme.darkText : AppTheme.muted,
                    ),
                  ),
                  selected: selected,
                  selectedColor: AppTheme.gold2,
                  backgroundColor: AppTheme.card2,
                  side: BorderSide(
                    color: selected ? AppTheme.gold : AppTheme.line,
                  ),
                  onSelected: (_) => setState(() => _bg = e.key),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: GoldButton(
                label: _busy ? 'Creating...' : 'Create room',
                onPressed: _busy ? null : _create,
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _create() async {
    final name = _nameCtrl.text.trim();
    if (name.length < 3) {
      setState(() => _error = 'Room name needs at least 3 characters.');
      return;
    }
    final state = context.read<AppState>();
    final profile = state.myProfile;
    if (profile == null) {
      setState(() => _error = 'Please log in again to create a room.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final room = await RoomService().createRoom(
        host: profile,
        title: name,
        category: _category,
        isLocked: _locked,
        isVideo: _isVideo,
        themeIndex: _bg,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      state.enterRoomModel(room);
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const RoomScreen()));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error =
            'Room could not be created. Check internet and Firestore rules.';
      });
    }
  }
}
