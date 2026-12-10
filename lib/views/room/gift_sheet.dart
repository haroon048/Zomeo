import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';
import '../wallet/recharge_screen.dart';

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
  String _target = 'Host';
  String? _error;
  bool _sending = false;

  IconData _iconFor(String icon) {
    switch (icon) {
      case 'heart':
        return Icons.favorite;
      case 'star':
        return Icons.star;
      case 'bolt':
        return Icons.bolt;
      case 'mic':
        return Icons.mic;
      case 'crown':
        return Icons.emoji_events;
      case 'gem':
        return Icons.diamond;
      case 'trophy':
        return Icons.emoji_events;
      case 'gift':
        return Icons.card_giftcard;
      case 'coin':
        return Icons.monetization_on;
      default:
        return Icons.card_giftcard;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final gifts = state.gifts.where((g) => g.category == _category).toList();
    final selected = state.selectedGiftIndex != null
        ? state.gifts[state.selectedGiftIndex!]
        : null;
    final total = selected == null ? 0 : selected.price * state.giftQuantity;
    final targetUid = _target == 'Whole room'
        ? (state.currentRoom?.hostUid ?? widget.targetUid)
        : widget.targetUid;
    final targetName = _target == 'Whole room'
        ? (state.currentRoom?.hostName ?? widget.targetName)
        : widget.targetName;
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
            Text('Send a gift to $targetName', style: AppTheme.display(18)),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.monetization_on,
                  size: 18,
                  color: AppTheme.gold,
                ),
                const SizedBox(width: 6),
                Text(
                  state.formatNumber(state.coins),
                  style: AppTheme.body(14, weight: FontWeight.w800),
                ),
                Text(' coins', style: AppTheme.body(13, color: AppTheme.muted)),
                const Spacer(),
                GoldButton(
                  label: 'Recharge',
                  small: true,
                  ghost: true,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RechargeScreen()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Send to',
              style: AppTheme.body(
                12,
                weight: FontWeight.w700,
                color: AppTheme.muted,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: ['Host', 'Whole room'].map((t) {
                final selectedTarget = _target == t;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                      t,
                      style: AppTheme.body(
                        13,
                        color: selectedTarget
                            ? AppTheme.darkText
                            : AppTheme.muted,
                      ),
                    ),
                    selected: selectedTarget,
                    selectedColor: AppTheme.gold2,
                    backgroundColor: AppTheme.card2,
                    side: BorderSide(
                      color: selectedTarget ? AppTheme.gold : AppTheme.line,
                    ),
                    onSelected: (_) => setState(() => _target = t),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Row(
              children: ['Popular', 'Luxury', 'Lucky'].map((c) {
                final selectedCat = _category == c;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                      c,
                      style: AppTheme.body(
                        13,
                        color: selectedCat ? AppTheme.darkText : AppTheme.muted,
                      ),
                    ),
                    selected: selectedCat,
                    selectedColor: AppTheme.gold2,
                    backgroundColor: AppTheme.card2,
                    side: BorderSide(
                      color: selectedCat ? AppTheme.gold : AppTheme.line,
                    ),
                    onSelected: (_) => setState(() {
                      _category = c;
                      state.selectedGiftIndex = null;
                    }),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.85,
              ),
              itemCount: gifts.length,
              itemBuilder: (_, i) {
                final g = gifts[i];
                final idx = state.gifts.indexOf(g);
                final on = state.selectedGiftIndex == idx;
                return InkWell(
                  onTap: () => setState(() => state.selectedGiftIndex = idx),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    decoration: BoxDecoration(
                      color: on ? AppTheme.champagne : AppTheme.card2,
                      border: Border.all(
                        color: on ? AppTheme.gold : AppTheme.line,
                        width: on ? 1.5 : 1,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 4,
                    ),
                    child: Column(
                      children: [
                        Icon(_iconFor(g.icon), size: 26, color: AppTheme.gold),
                        const SizedBox(height: 3),
                        Text(
                          g.name,
                          style: AppTheme.body(11, weight: FontWeight.w600),
                          textAlign: TextAlign.center,
                        ),
                        Text(
                          state.formatNumber(g.price),
                          style: AppTheme.body(
                            11,
                            weight: FontWeight.w800,
                            color: AppTheme.darkGold,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  'Quantity',
                  style: AppTheme.body(
                    12,
                    weight: FontWeight.w700,
                    color: AppTheme.muted,
                  ),
                ),
                const SizedBox(width: 8),
                ...[1, 7, 10, 99].map((q) {
                  final selectedQty = state.giftQuantity == q;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(
                        'x$q',
                        style: AppTheme.body(
                          12,
                          color: selectedQty
                              ? AppTheme.darkText
                              : AppTheme.muted,
                        ),
                      ),
                      selected: selectedQty,
                      selectedColor: AppTheme.gold2,
                      backgroundColor: AppTheme.card2,
                      side: BorderSide(
                        color: selectedQty ? AppTheme.gold : AppTheme.line,
                      ),
                      onSelected: (_) => setState(() => state.giftQuantity = q),
                    ),
                  );
                }),
              ],
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _error!,
                  style: AppTheme.body(12, color: AppTheme.err),
                ),
              ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: GoldButton(
                label: selected == null
                    ? 'Choose a gift'
                    : 'Send for ${state.formatNumber(total)} coins',
                onPressed: _sending
                    ? null
                    : () async {
                        if (selected == null) {
                          setState(() => _error = 'Choose a gift first.');
                          return;
                        }
                        if (targetUid.isEmpty || targetUid == state.authUid) {
                          setState(
                            () =>
                                _error = 'You cannot send a gift to yourself.',
                          );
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
                            recipientUid: targetUid,
                            recipientName: targetName,
                          );
                          if (!context.mounted) return;
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Sent ${selected.name} x${state.giftQuantity}',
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
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
