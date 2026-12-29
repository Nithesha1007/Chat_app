import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';

/// Create poll bottom sheet: question, 2-5 options (optional emoji), multiple answers.
Future<PollData?> showCreatePollSheet(BuildContext context) {
  return showModalBottomSheet<PollData>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: const _CreatePollBody(),
    ),
  );
}

class _CreatePollBody extends StatefulWidget {
  const _CreatePollBody();

  @override
  State<_CreatePollBody> createState() => _CreatePollBodyState();
}

class _CreatePollBodyState extends State<_CreatePollBody> {
  final _questionCtrl = TextEditingController();
  final List<TextEditingController> _optCtrls = [
    TextEditingController(),
    TextEditingController(),
  ];
  final List<String?> _emojis = [null, null];
  bool _multiple = false;

  static const _quickEmojis = ['👍', '🎉', '🍕', '☕', '🎬', '🚗', '✅', '❤️'];

  @override
  void dispose() {
    _questionCtrl.dispose();
    for (final c in _optCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  void _addOption() {
    if (_optCtrls.length >= 5) return;
    setState(() {
      _optCtrls.add(TextEditingController());
      _emojis.add(null);
    });
  }

  void _removeOption(int i) {
    if (_optCtrls.length <= 2) return;
    setState(() {
      _optCtrls.removeAt(i).dispose();
      _emojis.removeAt(i);
    });
  }

  void _pickEmoji(int index) {
    showModalBottomSheet<String>(
      context: context,
      backgroundColor: context.palette.surface,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 12,
            children: [
              ActionChip(
                label: const Text('None'),
                onPressed: () => Navigator.pop(ctx, ''),
              ),
              for (final e in _quickEmojis)
                ActionChip(
                  label: Text(e, style: const TextStyle(fontSize: 20)),
                  onPressed: () => Navigator.pop(ctx, e),
                ),
            ],
          ),
        ),
      ),
    ).then((v) {
      if (v != null && mounted) {
        setState(() => _emojis[index] = v.isEmpty ? null : v);
      }
    });
  }

  void _submit() {
    final q = _questionCtrl.text.trim();
    if (q.isEmpty) {
      AppSnackBar.show(context, 'Enter a poll question', isError: true);
      return;
    }
    final opts = <PollOption>[];
    for (int i = 0; i < _optCtrls.length; i++) {
      final t = _optCtrls[i].text.trim();
      if (t.isNotEmpty) {
        opts.add(PollOption(id: 'o$i', text: t, emoji: _emojis[i]));
      }
    }
    if (opts.length < 2) {
      AppSnackBar.show(context, 'Add at least 2 options', isError: true);
      return;
    }
    Navigator.pop(
      context,
      PollData(
        question: q,
        options: opts,
        multipleAnswers: _multiple,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Create poll',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _questionCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Question',
                hintText: 'Ask something...',
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Options',
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(color: p.textSecondary),
            ),
            const SizedBox(height: 8),
            for (int i = 0; i < _optCtrls.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => _pickEmoji(i),
                      child: Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p.surfaceAlt,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _emojis[i] ?? '➕',
                          style: const TextStyle(fontSize: 18),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _optCtrls[i],
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: 'Option ${i + 1}',
                          isDense: true,
                        ),
                      ),
                    ),
                    if (_optCtrls.length > 2)
                      IconButton(
                        icon: Icon(Icons.close_rounded,
                            size: 18, color: p.textSecondary),
                        onPressed: () => _removeOption(i),
                      ),
                  ],
                ),
              ),
            if (_optCtrls.length < 5)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _addOption,
                  icon: const Icon(Icons.add_rounded,
                      color: AppColors.lavenderDark),
                  label: const Text('Add option'),
                ),
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Allow multiple answers'),
              value: _multiple,
              onChanged: (v) => setState(() => _multiple = v),
            ),
            const SizedBox(height: 8),
            AppButton(label: 'Send poll', onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
