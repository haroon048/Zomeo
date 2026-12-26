import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/app_catalog.dart';
import '../../models/room_model.dart';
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
  String _roomMode = RoomModel.modeChat;
  bool _locked = false;
  bool _busy = false;
  int _bg = AppCatalog.defaultRoomThemeIndex;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final availableHeight =
        media.size.height - media.viewInsets.bottom - media.padding.top - 24;
    return Container(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: AppTheme.cardShadow,
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: availableHeight.clamp(240.0, media.size.height),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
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
                Flexible(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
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
                                  color: selected
                                      ? AppTheme.darkText
                                      : AppTheme.muted,
                                ),
                              ),
                              selected: selected,
                              selectedColor: AppTheme.selection,
                              backgroundColor: AppTheme.card2,
                              side: BorderSide(
                                color: selected
                                    ? AppTheme.selection
                                    : AppTheme.line,
                              ),
                              onSelected: (_) => setState(() => _category = c),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Room mode',
                          style: AppTheme.body(
                            12,
                            weight: FontWeight.w700,
                            color: AppTheme.muted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: _modeCard(
                                mode: RoomModel.modeChat,
                                icon: Icons.forum,
                                title: 'Chat',
                                subtitle: '15 mic seats + live chat',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _modeCard(
                                mode: RoomModel.modeBirthday,
                                icon: Icons.cake,
                                title: 'Birthday',
                                subtitle: '15 celebration seats',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Voice only. Video rooms are not available.',
                          style: AppTheme.body(12, color: AppTheme.muted),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            const Icon(
                              Icons.lock,
                              size: 18,
                              color: AppTheme.gold,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Lock room',
                                    style: AppTheme.body(
                                      14,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'Only you can enter until invites are added',
                                    style: AppTheme.body(
                                      12,
                                      color: AppTheme.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: _locked,
                              activeThumbColor: AppTheme.selection,
                              onChanged: (v) => setState(() => _locked = v),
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
                          runSpacing: 8,
                          children: AppCatalog.roomThemes.asMap().entries.map((
                            e,
                          ) {
                            final selected = _bg == e.key;
                            return ChoiceChip(
                              label: Text(
                                e.value.name,
                                style: AppTheme.body(
                                  13,
                                  color: selected
                                      ? AppTheme.darkText
                                      : AppTheme.muted,
                                ),
                              ),
                              selected: selected,
                              selectedColor: AppTheme.selection,
                              backgroundColor: AppTheme.card2,
                              side: BorderSide(
                                color: selected
                                    ? AppTheme.selection
                                    : AppTheme.line,
                              ),
                              onSelected: (_) => setState(() => _bg = e.key),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: GoldButton(
                    label: _busy ? 'Creating...' : 'Create room',
                    onPressed: _busy ? null : _create,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeCard({
    required String mode,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final selected = _roomMode == mode;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => setState(() => _roomMode = mode),
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? AppTheme.selection.withValues(alpha: 0.18)
                : AppTheme.card2,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppTheme.selection : AppTheme.line,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    size: 22,
                    color: selected ? AppTheme.selection : AppTheme.muted,
                  ),
                  const Spacer(),
                  if (selected)
                    const Icon(
                      Icons.check_circle,
                      size: 18,
                      color: AppTheme.gold,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(title, style: AppTheme.body(15, weight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(subtitle, style: AppTheme.body(11.5, color: AppTheme.muted)),
            ],
          ),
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
        category: _roomMode == RoomModel.modeBirthday ? 'Birthday' : _category,
        isLocked: _locked,
        roomMode: _roomMode,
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
            'Room could not be created. Please check your internet connection and try again.';
      });
    }
  }
}
