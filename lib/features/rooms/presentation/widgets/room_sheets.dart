import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/date_formatter.dart';
import 'package:namma_chat/core/utils/media_storage.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/features/rooms/domain/entities/room_entities.dart';
import 'package:namma_chat/features/rooms/domain/repositories/room_repository.dart';
import 'package:namma_chat/features/settings/presentation/cubit/app_lock_cubit.dart';
import 'package:namma_chat/injection_container.dart';

// ─── VOICE SETTINGS SHEET ────────────────────────────────────────────────────

void showRoomVoiceSheet(
  BuildContext context, {
  required List<RoomResident> residents,
  required bool nearbyVoice,
  required Map<String, double> volumes,
  required ValueChanged<bool> onNearbyChanged,
  required void Function(String userId, double vol) onVolumeChanged,
}) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) {
        final p = ctx.palette;
        bool nearby = nearbyVoice;
        final others = residents.where((r) => r.userId != 'me').toList();
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Voice settings',
                  style: Theme.of(ctx)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  'Real voice arrives with WebRTC.',
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Nearby voice'),
                  subtitle: const Text('Volume fades with distance'),
                  value: nearby,
                  onChanged: (v) {
                    setSheet(() => nearby = v);
                    onNearbyChanged(v);
                  },
                ),
                const Divider(),
                for (final r in others)
                  Row(
                    children: [
                      AppAvatar(name: r.name, size: 30),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 72,
                        child: Text(r.name, overflow: TextOverflow.ellipsis),
                      ),
                      Expanded(
                        child: Slider(
                          value: volumes[r.userId] ?? 0.8,
                          onChanged: (v) {
                            setSheet(() => volumes[r.userId] = v);
                            onVolumeChanged(r.userId, v);
                          },
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

// ─── ROOM CHAT SHEET ─────────────────────────────────────────────────────────

void showRoomChatSheet(
  BuildContext context,
  List<RoomChatLine> lines,
) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Room chat',
                style: Theme.of(ctx)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const Divider(height: 1),
          SizedBox(
            height: 280,
            child: lines.isEmpty
                ? const EmptyState(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'No chat yet',
                    message: 'Say hi to everyone inside!',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: lines.length,
                    itemBuilder: (_, i) {
                      final l = lines[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppAvatar(name: l.name, size: 28),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${l.name} • ${DateFormatter.clock(l.time)}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: ctx.palette.textSecondary,
                                    ),
                                  ),
                                  Text(l.text),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    ),
  );
}

// ─── MEMBERS SHEET ───────────────────────────────────────────────────────────

void showRoomMembersSheet(
  BuildContext context, {
  required RoomEntity room,
  required RoomRepository repo,
  required ValueChanged<RoomEntity> onRoomUpdated,
}) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: context.palette.surface,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) {
        final canManage = room.canManage('me');
        final isOwner = room.roleOf('me') == RoomRole.owner;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.65,
            ),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Text(
                  'Members (${room.members.length})',
                  style: Theme.of(ctx)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                for (final m in room.members)
                  ListTile(
                    leading: AppAvatar(name: m.name, size: 38),
                    title: Text(m.name,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      '${m.role.name}${m.muted ? ' • muted' : ''}${m.banned ? ' • banned' : ''}',
                    ),
                    trailing: m.userId == 'me'
                        ? null
                        : PopupMenuButton<String>(
                            onSelected: (v) async {
                              if (v == 'mute') {
                                final r = await repo.muteMember(
                                    room.id, m.userId, !m.muted);
                                r.fold((_) {}, (next) {
                                  setSheet(() => room = next);
                                  onRoomUpdated(next);
                                });
                              } else if (v == 'kick') {
                                final r =
                                    await repo.kickMember(room.id, m.userId);
                                r.fold((_) {}, (next) {
                                  setSheet(() => room = next);
                                  onRoomUpdated(next);
                                });
                              } else if (v == 'ban') {
                                final r =
                                    await repo.banMember(room.id, m.userId);
                                r.fold((_) {}, (next) {
                                  setSheet(() => room = next);
                                  onRoomUpdated(next);
                                });
                              } else if (v == 'mod') {
                                final nextRole = m.role == RoomRole.moderator
                                    ? RoomRole.member
                                    : RoomRole.moderator;
                                final r = await repo.setMemberRole(
                                    room.id, m.userId, nextRole);
                                r.fold((_) {}, (next) {
                                  setSheet(() => room = next);
                                  onRoomUpdated(next);
                                });
                              } else if (v == 'report') {
                                await repo.reportMember(
                                    room.id, m.userId, 'Inappropriate');
                                if (context.mounted) {
                                  AppSnackBar.show(
                                      context, 'Reported ${m.name}');
                                }
                              }
                            },
                            itemBuilder: (_) => [
                              if (canManage) ...[
                                PopupMenuItem(
                                  value: 'mute',
                                  child: Text(m.muted ? 'Unmute' : 'Mute'),
                                ),
                                const PopupMenuItem(
                                    value: 'kick', child: Text('Kick')),
                                const PopupMenuItem(
                                    value: 'ban', child: Text('Ban')),
                              ],
                              if (isOwner)
                                PopupMenuItem(
                                  value: 'mod',
                                  child: Text(m.role == RoomRole.moderator
                                      ? 'Remove moderator'
                                      : 'Make moderator'),
                                ),
                              const PopupMenuItem(
                                  value: 'report', child: Text('Report')),
                            ],
                          ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

// ─── ROOM SETTINGS SHEET ─────────────────────────────────────────────────────

void showRoomSettingsSheet(
  BuildContext context, {
  required RoomEntity room,
  required RoomRepository repo,
  required ValueChanged<RoomEntity> onRoomUpdated,
  required VoidCallback onDeleted,
}) {
  final nameCtrl = TextEditingController(text: room.name);
  final descCtrl = TextEditingController(text: room.description);
  RoomPrivacy privacy = room.privacy;
  int theme = room.themeIndex;
  RoomLighting lighting = room.lighting;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) {
        final isOwner = room.roleOf('me') == RoomRole.owner;
        final canManage = room.canManage('me');
        return Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Room settings',
                    style: Theme.of(ctx)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameCtrl,
                    enabled: canManage,
                    decoration: const InputDecoration(labelText: 'Room name'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: descCtrl,
                    enabled: canManage,
                    decoration:
                        const InputDecoration(labelText: 'Description'),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Invite code: ${room.inviteCode}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.copy_rounded),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: room.inviteCode));
                        AppSnackBar.show(ctx, 'Invite code copied');
                      },
                    ),
                  ),
                  if (canManage) ...[
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final pr in RoomPrivacy.values)
                          ChoiceChip(
                            label: Text(pr.name),
                            selected: privacy == pr,
                            onSelected: (_) => setSheet(() => privacy = pr),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final l in RoomLighting.values)
                          ChoiceChip(
                            label: Text(l.name),
                            selected: lighting == l,
                            onSelected: (_) => setSheet(() => lighting = l),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: List.generate(
                        4,
                        (i) => ChoiceChip(
                          label: Text('Theme ${i + 1}'),
                          selected: theme == i,
                          onSelected: (_) => setSheet(() => theme = i),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppButton(
                      label: 'Save settings',
                      onPressed: () async {
                        final next = room.copyWith(
                          name: nameCtrl.text.trim().isEmpty
                              ? room.name
                              : nameCtrl.text.trim(),
                          description: descCtrl.text.trim(),
                          privacy: privacy,
                          themeIndex: theme,
                          lighting: lighting,
                        );
                        final res = await repo.updateRoom(next);
                        res.fold((_) {}, (saved) {
                          onRoomUpdated(saved);
                          Navigator.pop(ctx);
                        });
                      },
                    ),
                  ],
                  if (isOwner) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () async {
                        await repo.deleteRoom(room.id);
                        if (ctx.mounted) Navigator.pop(ctx);
                        onDeleted();
                      },
                      icon: Icon(Icons.delete_outline,
                          color: ctx.palette.danger),
                      label: Text('Delete room',
                          style: TextStyle(color: ctx.palette.danger)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

// ─── TIC TAC TOE MINI GAME ───────────────────────────────────────────────────

Future<void> showTicTacToeDialog(BuildContext context) {
  return showAdaptiveDialog<void>(
    context: context,
    builder: (ctx) => const _TicTacToeDialog(),
  );
}

class _TicTacToeDialog extends StatefulWidget {
  const _TicTacToeDialog();

  @override
  State<_TicTacToeDialog> createState() => _TicTacToeDialogState();
}

class _TicTacToeDialogState extends State<_TicTacToeDialog> {
  final List<String> _board = List.filled(9, '');
  String _status = 'Your turn (X)';
  bool _done = false;

  String? _winner() {
    const lines = [
      [0, 1, 2],
      [3, 4, 5],
      [6, 7, 8],
      [0, 3, 6],
      [1, 4, 7],
      [2, 5, 8],
      [0, 4, 8],
      [2, 4, 6],
    ];
    for (final l in lines) {
      if (_board[l[0]].isNotEmpty &&
          _board[l[0]] == _board[l[1]] &&
          _board[l[1]] == _board[l[2]]) {
        return _board[l[0]];
      }
    }
    if (!_board.contains('')) return 'Draw';
    return null;
  }

  void _tap(int i) {
    if (_done || _board[i].isNotEmpty) return;
    setState(() => _board[i] = 'X');
    final w = _winner();
    if (w != null) {
      setState(() {
        _done = true;
        _status = w == 'Draw' ? 'Draw!' : 'You win!';
      });
      return;
    }
    // Resident plays O
    final empty = [
      for (int k = 0; k < 9; k++)
        if (_board[k].isEmpty) k,
    ];
    if (empty.isNotEmpty) {
      setState(() => _board[empty.first] = 'O');
      final w2 = _winner();
      if (w2 != null) {
        setState(() {
          _done = true;
          _status = w2 == 'Draw' ? 'Draw!' : 'Priya wins!';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog.adaptive(
      title: Text('Tic-Tac-Toe • $_status'),
      content: SizedBox(
        width: 220,
        height: 220,
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
          ),
          itemCount: 9,
          itemBuilder: (_, i) => InkWell(
            onTap: () => _tap(i),
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.lavenderLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _board[i],
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => setState(() {
            _board.fillRange(0, 9, '');
            _done = false;
            _status = 'Your turn (X)';
          }),
          child: const Text('Reset'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

// ─── PHOTOS GALLERY SHEET ────────────────────────────────────────────────────

void showRoomPhotosSheet(
  BuildContext context, {
  required RoomEntity room,
  required ValueChanged<String> onAddPhoto,
}) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(
                  'Wall photos',
                  style: Theme.of(ctx)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () async {
                    sl<AppLockCubit>().ignoreNextResume();
                    final picked = await ImagePicker().pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 1200,
                    );
                    if (picked != null) {
                      final saved = await MediaStorage.saveCopy(picked.path);
                      onAddPhoto(saved);
                      if (ctx.mounted) Navigator.pop(ctx);
                    }
                  },
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('Add'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (room.photos.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('No photos on the wall yet.'),
              )
            else
              SizedBox(
                height: 140,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: room.photos.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final path = room.photos[i];
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: File(path).existsSync()
                          ? Image.file(
                              File(path),
                              width: 140,
                              height: 140,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              width: 140,
                              color: AppColors.creamDark,
                              child: const Icon(Icons.broken_image_outlined),
                            ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
