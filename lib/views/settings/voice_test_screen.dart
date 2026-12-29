import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../../services/livekit_voice_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_popup.dart';
import '../../widgets/pro_widgets.dart';

/// Two-phone voice check. Join the same room on both phones with
/// different accounts, both take a mic seat and unmute, then read
/// the stage here: it names the first voice step that has not
/// completed yet.
class VoiceTestScreen extends StatelessWidget {
  const VoiceTestScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final inRoom = state.currentRoom != null;
    final seated = state.micIndex >= 0;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        foregroundColor: AppTheme.text,
        title: Text('Voice test', style: AppTheme.display(19)),
      ),
      body: ProBackground(
        child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.card,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      state.voiceStatus == VoiceStatus.connected
                          ? Icons.mic_rounded
                          : Icons.mic_off_rounded,
                      color: AppTheme.violet,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        LiveKitVoiceService.statusLabel(state.voiceStatus),
                        style: AppTheme.body(16, weight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  inRoom
                      ? 'Room: ${state.currentRoom!.title}'
                      : 'Join a room first, then open this screen again.',
                  style: AppTheme.body(14),
                ),
                const SizedBox(height: 4),
                Text(
                  seated
                      ? 'Mic seat: ${state.micIndex + 1}, '
                            '${state.muted || state.mutedByHost ? 'muted' : 'unmuted'}'
                      : 'Mic seat: not seated. Take a mic seat to speak.',
                  style: AppTheme.body(14),
                ),
                if (state.voiceError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    state.voiceError!,
                    style: AppTheme.body(13, color: AppTheme.err),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: inRoom ? () => state.retryVoice() : null,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Retry voice'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => state.toggleSpeaker(),
                        icon: Icon(
                          state.voiceSpeakerOn
                              ? Icons.volume_up_rounded
                              : Icons.hearing_rounded,
                        ),
                        label: Text(
                          state.voiceSpeakerOn ? 'Speaker on' : 'Earpiece on',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.card,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Diagnostic',
                        style: AppTheme.body(15, weight: FontWeight.w800),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: state.voiceDiagnostic.trim().isEmpty
                          ? null
                          : () async {
                              await Clipboard.setData(
                                ClipboardData(text: state.voiceDiagnostic),
                              );
                              if (!context.mounted) return;
                              AppPopup.success(
                                context,
                                'Voice diagnostic copied.',
                              );
                            },
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Copy'),
                    ),
                  ],
                ),
                SelectableText(
                  state.voiceDiagnostic.trim().isEmpty
                      ? 'Join a room and take a mic seat to see the '
                            'voice diagnostic here.'
                      : state.voiceDiagnostic,
                  style: AppTheme.body(12, color: AppTheme.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'How to test with two phones\n'
            '1. Install the same latest build on both phones.\n'
            '2. Sign in with two different accounts.\n'
            '3. Join the same room on both phones.\n'
            '4. Both phones take a mic seat and unmute.\n'
            '5. Speak on one phone and listen on the other, then '
            'swap. The stage above should read '
            '"voice path ready" on both phones.',
            style: AppTheme.body(13, color: AppTheme.muted),
          ),
        ],
        ),
      ),
    );
  }
}
