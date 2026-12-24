import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/support_message.dart';
import '../../providers/app_state.dart';
import '../../services/error_text.dart';
import '../../services/cloudinary_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  static const _categories = [
    'Recharge',
    'Diamond',
    'Withdraw',
    'Account',
    'Room',
    'Other',
  ];
  String _category = 'Recharge';
  final _controller = TextEditingController();
  String? _imageUrl;
  bool _uploading = false;
  bool _sending = false;
  bool _showHistory = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickImage(AppState state) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1280,
        imageQuality: 82,
      );
      if (picked == null || !mounted) return;
      setState(() => _uploading = true);
      final url = await CloudinaryService().uploadImage(
        picked,
        'zomeo/feedback/${state.authUid}',
      );
      if (!mounted) return;
      setState(() {
        _imageUrl = url;
        _uploading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _uploading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyErrorText('Photo could not upload', error)),
        ),
      );
    }
  }

  Future<void> _submit(AppState state) async {
    final text = _controller.text.trim();
    if (text.isEmpty || state.myProfile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please write your feedback first.')),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      var message = text;
      if (_imageUrl != null) {
        message = '$text\nPhoto: $_imageUrl';
        if (message.length > 500) message = message.substring(0, 500);
      }
      await state.phase2Service.sendSupportMessage(
        sender: state.myProfile!,
        team: 'Feedback',
        category: _category,
        message: message,
      );
      if (!mounted) return;
      _controller.clear();
      setState(() {
        _imageUrl = null;
        _sending = false;
        _showHistory = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Feedback sent. Thank you!')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyErrorText('Feedback could not send', error)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.card,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          _showHistory ? 'Inbox Feedback' : 'Feedback',
          style: AppTheme.display(18),
        ),
      ),
      body: ProBackground(child: _showHistory ? _history(state) : _form(state)),
    );
  }

  Widget _form(AppState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: () => setState(() => _showHistory = true),
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 15,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.inbox_outlined, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Inbox Feedback',
                        style: AppTheme.body(15, weight: FontWeight.w700),
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppTheme.muted),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text('Category', style: AppTheme.body(14, weight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in _categories)
                ChoiceChip(
                  label: Text(c),
                  selected: _category == c,
                  selectedColor: AppTheme.selection,
                  labelStyle: AppTheme.body(
                    13,
                    weight: FontWeight.w700,
                    color: _category == c ? AppTheme.darkText : AppTheme.text,
                  ),
                  onSelected: (_) => setState(() => _category = c),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Description',
            style: AppTheme.body(14, weight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _controller,
            maxLength: 400,
            maxLines: 6,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Tell us your problem or suggestion...',
              filled: true,
              fillColor: AppTheme.card2,
              counterText: '${_controller.text.length}/400',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppTheme.line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppTheme.line),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _uploading ? null : () => _pickImage(state),
                icon: _uploading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_photo_alternate_outlined),
                label: Text(
                  _imageUrl == null ? 'Upload photo' : 'Change photo',
                ),
              ),
              if (_imageUrl != null) ...[
                const SizedBox(width: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    _imageUrl!,
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.image, size: 36),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => setState(() => _imageUrl = null),
                ),
              ],
            ],
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: _sending ? null : () => _submit(state),
            child: Container(
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF7A45), Color(0xFFFFB03A)],
                ),
                borderRadius: BorderRadius.circular(999),
              ),
              child: _sending
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      'Submit',
                      style: AppTheme.body(
                        17,
                        weight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'If you have any dissatisfaction, please tell us as soon as '
            'possible, we will try our best to serve you.',
            textAlign: TextAlign.center,
            style: AppTheme.body(12, color: AppTheme.muted),
          ),
        ],
      ),
    );
  }

  Widget _history(AppState state) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: () => setState(() => _showHistory = false),
                child: Text(
                  'Feedback',
                  style: AppTheme.body(15, color: AppTheme.muted),
                ),
              ),
            ),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppTheme.gold, width: 2.4),
                  ),
                ),
                child: Text(
                  'History',
                  textAlign: TextAlign.center,
                  style: AppTheme.body(15, weight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
        Expanded(
          child: StreamBuilder<List<SupportMessage>>(
            stream: state.phase2Service.supportMessagesStream(
              state.authUid ?? '',
            ),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Messages could not load. Check internet and try again.',
                    textAlign: TextAlign.center,
                    style: AppTheme.body(13, color: AppTheme.muted),
                  ),
                );
              }
              final items = snapshot.data ?? const <SupportMessage>[];
              if (items.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.inbox_outlined,
                        size: 72,
                        color: AppTheme.muted.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'There is nothing here',
                        style: AppTheme.body(13, color: AppTheme.muted),
                      ),
                    ],
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final m = items[i];
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppTheme.gold.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.card2,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                m.category,
                                style: AppTheme.body(
                                  11,
                                  weight: FontWeight.w800,
                                  color: AppTheme.gold2,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              m.status,
                              style: AppTheme.body(
                                11.5,
                                weight: FontWeight.w700,
                                color: AppTheme.muted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(m.message, style: AppTheme.body(14)),
                        if (m.reply.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.card2,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Mini Voice Party Team: ${m.reply}',
                              style: AppTheme.body(13),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
