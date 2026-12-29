import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/media_storage.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/chat/presentation/widgets/voice_recorder_bar.dart';
import 'package:namma_chat/features/puzzles/domain/entities/puzzle_entities.dart';
import 'package:namma_chat/features/puzzles/domain/usecases/puzzle_usecases.dart';
import 'package:namma_chat/features/puzzles/presentation/widgets/locked_puzzle_bubble.dart';
import 'package:namma_chat/features/settings/presentation/cubit/app_lock_cubit.dart';
import 'package:namma_chat/injection_container.dart';

class CreatePuzzlePage extends StatefulWidget {
  const CreatePuzzlePage({
    super.key,
    required this.chatId,
    this.isGroup = false,
  });

  final String chatId;
  final bool isGroup;

  @override
  State<CreatePuzzlePage> createState() => _CreatePuzzlePageState();
}

class _CreatePuzzlePageState extends State<CreatePuzzlePage> {
  int _step = 0; // 0, 1, 2
  PuzzleType _type = PuzzleType.word;
  PuzzleOccasion _occasion = PuzzleOccasion.none;
  PuzzleDifficulty _difficulty = PuzzleDifficulty.easy;
  bool _useTimer = false;
  bool _allowRetry = true;

  final _hintCtrl = TextEditingController();
  final _wordCtrl = TextEditingController(text: 'NAMMA');
  final _emojiAnsCtrl = TextEditingController(text: 'party');
  final _numberCtrl = TextEditingController(text: '2026');
  final _msgCtrl = TextEditingController();

  final List<String> _pickedEmojis = ['🎉', '🎂', '🎁'];
  String? _jigsawImagePath;
  String? _msgPhotoPath;
  String? _msgVoicePath;
  int? _msgVoiceDuration;
  bool _recordingVoice = false;
  bool _sending = false;

  static const _emojiGrid = [
    '🎉', '🎂', '🎁', '❤️', '🔥', '🌟', '☕', '🍕',
    '🎧', '🚗', '🏖️', '💎', '🦋', '🍀', '🎬', '🔑',
  ];

  @override
  void dispose() {
    _hintCtrl.dispose();
    _wordCtrl.dispose();
    _emojiAnsCtrl.dispose();
    _numberCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  void _applyOccasion(PuzzleOccasion occ) {
    setState(() {
      _occasion = occ;
      switch (occ) {
        case PuzzleOccasion.none:
          break;
        case PuzzleOccasion.birthday:
          if (_msgCtrl.text.isEmpty) _msgCtrl.text = 'Happy Birthday! 🎂';
        case PuzzleOccasion.anniversary:
          if (_msgCtrl.text.isEmpty) _msgCtrl.text = 'Happy Anniversary! ❤️';
        case PuzzleOccasion.invite:
          if (_msgCtrl.text.isEmpty) {
            _msgCtrl.text = 'You are invited to a secret hangout!';
          }
        case PuzzleOccasion.treasure:
          if (_msgCtrl.text.isEmpty) {
            _msgCtrl.text = 'You found the hidden clue! 🗺️';
          }
      }
    });
  }

  Future<void> _pickImage(bool forJigsaw) async {
    sl<AppLockCubit>().ignoreNextResume();
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    final saved = await MediaStorage.saveCopy(picked.path);
    if (!mounted) return;
    setState(() {
      if (forJigsaw) {
        _jigsawImagePath = saved;
      } else {
        _msgPhotoPath = saved;
      }
    });
  }

  PuzzleConfig _buildConfig() {
    String? answer;
    List<String> pairs = const [];
    switch (_type) {
      case PuzzleType.word:
        answer = _wordCtrl.text.trim().toUpperCase();
      case PuzzleType.emoji:
        answer = _emojiAnsCtrl.text.trim().toLowerCase();
        pairs = List.of(_pickedEmojis);
      case PuzzleType.number:
        answer = _numberCtrl.text.trim();
      case PuzzleType.memory:
        break;
      case PuzzleType.jigsaw:
        break;
    }
    return PuzzleConfig.defaults(
      type: _type,
      difficulty: _difficulty,
      hint: _hintCtrl.text.trim().isEmpty ? null : _hintCtrl.text.trim(),
      answer: answer,
      imagePath: _jigsawImagePath,
      pairs: pairs,
      useTimer: _useTimer,
      allowRetry: _allowRetry,
    );
  }

  PuzzlePayload _buildPayload() => PuzzlePayload(
        config: _buildConfig(),
        content: LockedContent(
          text: _msgCtrl.text.trim().isEmpty
              ? 'Secret message!'
              : _msgCtrl.text.trim(),
          photoPath: _msgPhotoPath,
          voicePath: _msgVoicePath,
          voiceDurationMs: _msgVoiceDuration,
        ),
        occasion: _occasion,
        isGroup: widget.isGroup,
      );

  bool _validateStep2() {
    switch (_type) {
      case PuzzleType.word:
        final w = _wordCtrl.text.trim();
        if (w.length < 3 || w.length > 12 || !RegExp(r'^[a-zA-Z]+$').hasMatch(w)) {
          AppSnackBar.show(context, 'Enter 3-12 letters for the word', isError: true);
          return false;
        }
      case PuzzleType.emoji:
        if (_pickedEmojis.isEmpty || _emojiAnsCtrl.text.trim().isEmpty) {
          AppSnackBar.show(context, 'Pick emojis and enter the answer', isError: true);
          return false;
        }
      case PuzzleType.number:
        final n = _numberCtrl.text.trim();
        if (n.length < 2 || !RegExp(r'^\d+$').hasMatch(n)) {
          AppSnackBar.show(context, 'Enter at least 2 digits', isError: true);
          return false;
        }
      case PuzzleType.memory:
        break;
      case PuzzleType.jigsaw:
        if (_jigsawImagePath == null) {
          AppSnackBar.show(context, 'Pick a photo for the jigsaw', isError: true);
          return false;
        }
    }
    return true;
  }

  Future<void> _send() async {
    if (_sending) return;
    if (_msgCtrl.text.trim().isEmpty &&
        _msgPhotoPath == null &&
        _msgVoicePath == null) {
      AppSnackBar.show(context, 'Add a message, photo or voice note', isError: true);
      return;
    }
    setState(() => _sending = true);
    final res = await sl<CreatePuzzleMessage>()(
      CreatePuzzleParams(widget.chatId, _buildPayload()),
    );
    if (!mounted) return;
    setState(() => _sending = false);
    res.fold(
      (f) => AppSnackBar.show(context, f.message, isError: true),
      (_) => context.pop(true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DarkHeaderScaffold(
      title: 'Create puzzle',
      subtitle: 'Step ${_step + 1} of 3',
      showBack: true,
      body: ResponsiveCenter(
        maxWidth: 640,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: LinearProgressIndicator(
                value: (_step + 1) / 3,
                minHeight: 6,
                borderRadius: BorderRadius.circular(4),
                backgroundColor: p.surfaceAlt,
                color: AppColors.lavenderDark,
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: switch (_step) {
                  0 => _buildStep1(context),
                  1 => _buildStep2(context),
                  _ => _buildStep3(context),
                },
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Row(
                  children: [
                    if (_step > 0)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() => _step--),
                          child: const Text('Back'),
                        ),
                      ),
                    if (_step > 0) const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: AppButton(
                        label: _step < 2 ? 'Next' : 'Send locked message',
                        isLoading: _sending,
                        onPressed: () {
                          if (_step == 0) {
                            setState(() => _step = 1);
                          } else if (_step == 1) {
                            if (_validateStep2()) setState(() => _step = 2);
                          } else {
                            _send();
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep1(BuildContext context) {
    final p = context.palette;
    const occasions = [
      (PuzzleOccasion.none, 'None'),
      (PuzzleOccasion.birthday, '🎂 Birthday'),
      (PuzzleOccasion.anniversary, '❤️ Anniversary'),
      (PuzzleOccasion.invite, '✉️ Secret invitation'),
      (PuzzleOccasion.treasure, '🗺️ Treasure hunt'),
    ];
    const types = [
      (PuzzleType.word, Icons.spellcheck_rounded, 'Word puzzle', 'Guess the secret word'),
      (PuzzleType.emoji, Icons.emoji_emotions_outlined, 'Emoji decode', 'Decode an emoji clue'),
      (PuzzleType.number, Icons.pin_outlined, 'Number lock', 'Crack the digit code'),
      (PuzzleType.memory, Icons.grid_view_rounded, 'Memory match', 'Match all card pairs'),
      (PuzzleType.jigsaw, Icons.extension_outlined, 'Photo jigsaw', 'Unscramble a photo'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Occasion',
          style: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(color: p.textSecondary, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final o in occasions)
              ChoiceChip(
                label: Text(o.$2),
                selected: _occasion == o.$1,
                onSelected: (_) => _applyOccasion(o.$1),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          'Choose puzzle type',
          style: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(color: p.textSecondary, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        for (final t in types)
          Card(
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 10),
            color: _type == t.$1 ? AppColors.lavenderLight : p.surfaceAlt,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: _type == t.$1 ? AppColors.lavenderDark : p.border,
                width: _type == t.$1 ? 2 : 1,
              ),
            ),
            child: ListTile(
              leading: Icon(t.$2, color: AppColors.lavenderDark),
              title: Text(t.$3, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(t.$4),
              trailing: _type == t.$1
                  ? const Icon(Icons.check_circle_rounded,
                      color: AppColors.lavenderDark)
                  : null,
              onTap: () => setState(() => _type = t.$1),
            ),
          ),
      ],
    );
  }

  Widget _buildStep2(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Difficulty',
          style: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(color: p.textSecondary, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final d in PuzzleDifficulty.values)
              ChoiceChip(
                label: Text(d.name[0].toUpperCase() + d.name.substring(1)),
                selected: _difficulty == d,
                onSelected: (_) => setState(() {
                  _difficulty = d;
                  _useTimer = d != PuzzleDifficulty.easy;
                }),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (_type == PuzzleType.word) ...[
          TextField(
            controller: _wordCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'Secret word (3-12 letters)',
            ),
          ),
        ] else if (_type == PuzzleType.emoji) ...[
          Text(
            'Tap emojis to build clue (${_pickedEmojis.join(' ')})',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in _emojiGrid)
                GestureDetector(
                  onTap: () => setState(() {
                    if (_pickedEmojis.contains(e)) {
                      _pickedEmojis.remove(e);
                    } else if (_pickedEmojis.length < 6) {
                      _pickedEmojis.add(e);
                    }
                  }),
                  child: Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _pickedEmojis.contains(e)
                          ? AppColors.lavenderLight
                          : p.surfaceAlt,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(e, style: const TextStyle(fontSize: 22)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emojiAnsCtrl,
            decoration: const InputDecoration(labelText: 'Decoded answer'),
          ),
        ] else if (_type == PuzzleType.number) ...[
          TextField(
            controller: _numberCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Number code / sequence answer',
            ),
          ),
        ] else if (_type == PuzzleType.memory) ...[
          Text(
            'Cards are automatically shuffled (${PuzzleConfig.defaults(type: _type, difficulty: _difficulty).pairs.length} pairs).',
            style: TextStyle(color: p.textSecondary),
          ),
        ] else if (_type == PuzzleType.jigsaw) ...[
          OutlinedButton.icon(
            onPressed: () => _pickImage(true),
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(
              _jigsawImagePath == null ? 'Pick jigsaw photo' : 'Change photo',
            ),
          ),
          if (_jigsawImagePath != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.file(
                File(_jigsawImagePath!),
                height: 140,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ],
        ],
        const SizedBox(height: 14),
        TextField(
          controller: _hintCtrl,
          decoration: const InputDecoration(
            labelText: 'Hint (optional)',
            hintText: 'Help your friend if they get stuck',
          ),
        ),
        const SizedBox(height: 10),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Time limit'),
          value: _useTimer,
          onChanged: (v) => setState(() => _useTimer = v),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Allow retry if failed'),
          value: _allowRetry,
          onChanged: (v) => setState(() => _allowRetry = v),
        ),
      ],
    );
  }

  Widget _buildStep3(BuildContext context) {
    final previewMsg = MessageEntity(
      id: 'preview',
      conversationId: widget.chatId,
      text: '',
      time: DateTime.now(),
      isMe: false,
      type: MessageType.puzzle,
      puzzle: _buildPayload(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _msgCtrl,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Secret message',
            hintText: 'What unlocks when they solve it?',
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => _pickImage(false),
              icon: const Icon(Icons.photo_outlined, size: 18),
              label: Text(_msgPhotoPath == null ? 'Add photo' : 'Photo added'),
            ),
            OutlinedButton.icon(
              onPressed: () => setState(() => _recordingVoice = !_recordingVoice),
              icon: const Icon(Icons.mic_none_rounded, size: 18),
              label: Text(_msgVoicePath == null ? 'Add voice' : 'Voice added'),
            ),
          ],
        ),
        if (_recordingVoice) ...[
          const SizedBox(height: 8),
          VoiceRecorderBar(
            onCancel: () => setState(() => _recordingVoice = false),
            onSend: (path, ms) => setState(() {
              _recordingVoice = false;
              _msgVoicePath = path;
              _msgVoiceDuration = ms;
            }),
          ),
        ],
        const SizedBox(height: 18),
        Text(
          'Locked preview',
          style: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Center(
          child: LockedPuzzleBubble(
            message: previewMsg,
            senderLabel: 'You',
            isPreview: true,
          ),
        ),
      ],
    );
  }
}
