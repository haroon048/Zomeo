import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../profile/user_profile_screen.dart';

class ChatScreen extends StatefulWidget {
  final int userId;
  const ChatScreen({super.key, required this.userId});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.userById(widget.userId);
    final messages = state.threads[widget.userId] ?? [];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
    return Scaffold(
      backgroundColor: AppTheme.card,
      appBar: AppBar(
        backgroundColor: AppTheme.card,
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).pop()),
        title: Text(user.name),
        actions: [IconButton(icon: const Icon(Icons.person), onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => UserProfileScreen(userId: user.id))))],
      ),
      body: Column(
        children: [
          Expanded(
            child: messages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.chat_bubble, size: 56, color: AppTheme.gold),
                        const SizedBox(height: 12),
                        Text('Say hello', style: AppTheme.display(16)),
                        Text('Start the conversation with ${user.name}.', style: AppTheme.body(13, color: AppTheme.muted)),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: messages.length,
                    itemBuilder: (_, i) {
                      final m = messages[i];
                      final me = m.isMe;
                      return Align(
                        alignment: me ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          decoration: BoxDecoration(
                            gradient: me ? AppTheme.goldGradient : null,
                            color: me ? null : Colors.white,
                            boxShadow: me ? null : AppTheme.cardShadow,
                            border: me ? null : Border.all(color: AppTheme.line),
                            borderRadius: BorderRadius.only(topLeft: const Radius.circular(16), topRight: const Radius.circular(16), bottomLeft: Radius.circular(me ? 16 : 4), bottomRight: Radius.circular(me ? 4 : 16)),
                          ),
                          child: Text(m.text, style: AppTheme.body(14, color: me ? AppTheme.darkText : AppTheme.text)),
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppTheme.line))),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    decoration: InputDecoration(hintText: 'Message', border: OutlineInputBorder(borderRadius: BorderRadius.circular(21), borderSide: const BorderSide(color: AppTheme.line))),
                    onSubmitted: (_) => _send(state),
                  ),
                ),
                const SizedBox(width: 8),
                Container(decoration: const BoxDecoration(gradient: AppTheme.goldGradient, shape: BoxShape.circle), child: IconButton(icon: const Icon(Icons.send, size: 18, color: AppTheme.darkText), onPressed: () => _send(state))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _send(AppState state) {
    state.sendThreadMessage(widget.userId, _ctrl.text);
    _ctrl.clear();
  }
}
