import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/room_model.dart';
import '../../models/wallet_model.dart';
import '../../providers/app_state.dart';
import '../../services/cloudinary_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';

class RoomInformationScreen extends StatelessWidget {
  final RoomModel room;
  const RoomInformationScreen({super.key, required this.room});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final members = state.roomMembers.where((m) => m.online).toList();
    Widget row(String label, String value, {Widget? trailing}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFF3B2166))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: AppTheme.body(15, color: Colors.white70)),
          ),
          if (trailing != null) trailing,
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTheme.body(15, color: Colors.white),
            ),
          ),
        ],
      ),
    );
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Room information'),
        actions: [
          const Icon(Icons.star, color: Color(0xFFFF9F2E)),
          const SizedBox(width: 6),
          Center(
            child: Text(
              'Collection',
              style: AppTheme.body(14, color: Colors.white70),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: ProBackground(
        child: ListView(
          children: [
            row(
              'Room cover',
              '',
              trailing: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CloudinaryService.isValidAvatarUrl(room.coverUrl)
                    ? Image.network(
                        room.coverUrl,
                        width: 58,
                        height: 58,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 58,
                          height: 58,
                          color: const Color(0xFF4C1D95),
                          alignment: Alignment.center,
                          child: Text(
                            room.title.isEmpty ? 'Z' : room.title[0],
                            style: AppTheme.display(24, color: Colors.white),
                          ),
                        ),
                      )
                    : Container(
                        width: 58,
                        height: 58,
                        color: const Color(0xFF4C1D95),
                        alignment: Alignment.center,
                        child: Text(
                          room.title.isEmpty ? 'Z' : room.title[0],
                          style: AppTheme.display(24, color: Colors.white),
                        ),
                      ),
              ),
            ),
            row('Room ID', room.displayRoomId),
            row('Room name', room.title),
            StreamBuilder<WalletModel?>(
              stream: room.hostUid.isEmpty || room.hostUid == state.authUid
                  ? null
                  : state.economyService.walletStream(room.hostUid),
              builder: (_, snapshot) => row(
                'Room level',
                'Lv${room.hostUid == state.authUid ? state.senderLevel : state.senderLevelForWallet(snapshot.data)}',
              ),
            ),
            row('Room country', room.country),
            const SizedBox(height: 14),
            row(
              'Room announcement',
              room.announcement.isEmpty ? '—' : room.announcement,
            ),
            row('Room mode', '${room.modeLabel} • ${room.seatLabel}'),
            row('Room topic', room.category),
            row('Host', room.hostName),
            const SizedBox(height: 14),
            row(
              'Member List',
              '${members.isEmpty ? room.online : members.length} people',
            ),
            ...members.map(
              (m) => ListTile(
                leading: CircleAvatar(
                  backgroundImage:
                      CloudinaryService.isValidAvatarUrl(m.avatarUrl)
                      ? NetworkImage(m.avatarUrl)
                      : null,
                  onBackgroundImageError:
                      CloudinaryService.isValidAvatarUrl(m.avatarUrl)
                      ? (_, _) {}
                      : null,
                  child: CloudinaryService.isValidAvatarUrl(m.avatarUrl)
                      ? null
                      : Text(m.nickname.isEmpty ? 'Z' : m.nickname[0]),
                ),
                title: Text(
                  m.nickname,
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: StreamBuilder<WalletModel?>(
                  stream: m.uid.isEmpty || m.uid == state.authUid
                      ? null
                      : state.economyService.walletStream(m.uid),
                  builder: (_, snapshot) => Text(
                    '${m.country} • Lv${m.uid == state.authUid ? state.senderLevel : state.senderLevelForWallet(snapshot.data)}${m.seatIndex >= 0 ? ' • Seat ${m.seatIndex + 1}' : ''}',
                    style: const TextStyle(color: Colors.white60),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
