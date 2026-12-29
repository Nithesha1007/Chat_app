import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/config/feature_flags.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/core/utils/media_storage.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/reaction_burst.dart';
import 'package:namma_chat/features/canvas/domain/entities/canvas_entities.dart';
import 'package:namma_chat/features/canvas/domain/repositories/canvas_repository.dart';
import 'package:namma_chat/features/chat/presentation/widgets/create_poll_sheet.dart';
import 'package:namma_chat/features/chat/presentation/widgets/poll_bubble_view.dart';
import 'package:namma_chat/features/rooms/domain/entities/room_entities.dart';
import 'package:namma_chat/features/rooms/domain/repositories/room_repository.dart';
import 'package:namma_chat/features/rooms/domain/usecases/room_usecases.dart';
import 'package:namma_chat/features/rooms/engine/bfs_pathfinder.dart';
import 'package:namma_chat/features/rooms/engine/room_engine_controller.dart';
import 'package:namma_chat/features/rooms/engine/room_iso_painter.dart';
import 'package:namma_chat/features/rooms/engine/room_palette.dart';
import 'package:namma_chat/features/rooms/presentation/widgets/room_sheets.dart';
import 'package:namma_chat/features/settings/presentation/cubit/app_lock_cubit.dart';
import 'package:namma_chat/injection_container.dart';

class RoomPage extends StatefulWidget {
  const RoomPage({super.key, required this.roomId});
  final String roomId;

  @override
  State<RoomPage> createState() => _RoomPageState();
}

class _RoomPageState extends State<RoomPage> with TickerProviderStateMixin {
  final _repo = sl<RoomRepository>();
  final _engine = RoomEngineController();
  final _chatCtrl = TextEditingController();
  final _musicPlayer = AudioPlayer();

  RoomEntity? _room;
  RoomPresence _presence = const RoomPresence(roomId: '');
  StreamSubscription<RoomPresence>? _sub;
  Timer? _fadeTimer;
  bool _loading = true;
  bool _editMode = false;
  String? _selectedFurnitureId;
  int _rotationTurns = 0;
  bool _micMuted = true;
  bool _deafened = false;
  final Map<String, double> _volumes = {};
  String? _burstEmoji;
  int _burstKey = 0;
  int _lastHeartTick = 0;

  @override
  void initState() {
    super.initState();
    _engine.attachTicker(this);
    _fadeTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (mounted) setState(() {});
    });
    _load();
  }

  Future<void> _load() async {
    final res = await _repo.getRoom(widget.roomId);
    if (!mounted) return;
    res.fold(
      (_) => setState(() => _loading = false),
      (room) {
        setState(() {
          _room = room;
          _loading = false;
        });
        _sub?.cancel();
        _sub = _repo.watchPresence(widget.roomId).listen((p) {
          if (!mounted) return;
          _engine.syncResidents(p.residents);
          if (p.heartTick != _lastHeartTick && p.heartTargetUserId != null) {
            _lastHeartTick = p.heartTick;
            _engine.triggerHeart('me', p.heartTargetUserId!);
          }
          setState(() => _presence = p);
        });
      },
    );
  }

  @override
  void dispose() {
    _fadeTimer?.cancel();
    _sub?.cancel();
    _engine.dispose();
    _chatCtrl.dispose();
    _musicPlayer.dispose();
    super.dispose();
  }

  void _walkTo(int gx, int gy, {String? sitOn}) {
    final room = _room;
    final me = _engine.states['me'];
    if (room == null || me == null) return;
    final path = BfsPathfinder.findPath(
      rows: room.gridRows,
      cols: room.gridCols,
      start: GridPoint(me.renderX.round(), me.renderY.round()),
      goal: GridPoint(gx, gy),
      furniture: room.furniture,
    );
    _engine.setMyPath(path);
    _repo.moveMyAvatar(room.id, gx.toDouble(), gy.toDouble(), sittingOnId: sitOn);
  }

  void _showResidentProfile(RoomResident r) {
    final room = _room;
    if (room == null) return;
    final canManage = room.canManage('me') && r.userId != 'me';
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
              AppAvatar(name: r.name, size: 54),
              const SizedBox(height: 8),
              Text(r.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 17)),
              Text(room.roleOf(r.userId).name,
                  style: TextStyle(color: ctx.palette.textSecondary)),
              const SizedBox(height: 14),
              if (r.userId != 'me')
                ListTile(
                  leading: const Icon(Icons.favorite_rounded,
                      color: AppColors.lavenderDark),
                  title: const Text('Send heart'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _repo.sendHeart(room.id, r.userId, r.name);
                  },
                ),
              if (canManage) ...[
                ListTile(
                  leading: const Icon(Icons.volume_off_outlined),
                  title: const Text('Mute'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final res = await _repo.muteMember(room.id, r.userId, true);
                    res.fold((_) {}, (next) => setState(() => _room = next));
                  },
                ),
                ListTile(
                  leading: Icon(Icons.person_remove_outlined,
                      color: ctx.palette.danger),
                  title: Text('Kick',
                      style: TextStyle(color: ctx.palette.danger)),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final res = await _repo.kickMember(room.id, r.userId);
                    res.fold((_) {}, (next) => setState(() => _room = next));
                  },
                ),
              ],
              if (r.userId != 'me')
                ListTile(
                  leading: const Icon(Icons.flag_outlined),
                  title: const Text('Report'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _repo.reportMember(room.id, r.userId, 'Room report');
                    AppSnackBar.show(context, 'Reported ${r.name}');
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEmoteWheel() {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.palette.surface,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Emotes',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final e in const ['👋', '❤️', '😂', '🎉', '🔥', '✨'])
                    ActionChip(
                      label: Text(e, style: const TextStyle(fontSize: 20)),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _repo.sendEmote(widget.roomId, e);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              const Text('Expression',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final ex in AvatarExpression.values)
                    ActionChip(
                      label:
                          Text(ex.name[0].toUpperCase() + ex.name.substring(1)),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _repo.setMyExpression(widget.roomId, ex);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openChatInputSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.palette.surface,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 240,
                child: _presence.chatLines.isEmpty
                    ? const Center(child: Text('Say hi to everyone inside!'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(14),
                        itemCount: _presence.chatLines.length,
                        itemBuilder: (_, i) {
                          final l = _presence.chatLines[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                AppAvatar(name: l.name, size: 26),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text('${l.name}: ${l.text}'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: ctx.palette.surfaceAlt,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Row(
                    children: [
                      for (final e in const ['👋', '❤️', '😂'])
                        GestureDetector(
                          onTap: () => _repo.sendRoomChat(widget.roomId, e),
                          child: Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Text(e, style: const TextStyle(fontSize: 18)),
                          ),
                        ),
                      Expanded(
                        child: TextField(
                          controller: _chatCtrl,
                          decoration: const InputDecoration(
                            hintText: 'Say something in room...',
                            border: InputBorder.none,
                            isDense: true,
                          ),
                          onSubmitted: (v) {
                            if (v.trim().isEmpty) return;
                            _repo.sendRoomChat(widget.roomId, v.trim());
                            _chatCtrl.clear();
                          },
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.send_rounded,
                            color: AppColors.lavenderDark),
                        onPressed: () {
                          final t = _chatCtrl.text.trim();
                          if (t.isEmpty) return;
                          _repo.sendRoomChat(widget.roomId, t);
                          _chatCtrl.clear();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openActivities() async {
    final room = _room;
    if (room == null) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.palette.surface,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (FeatureFlags.canvas)
              ListTile(
                leading: const Icon(Icons.draw_outlined),
                title: const Text('Whiteboard'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final canvasRepo = sl<CanvasRepository>();
                  final boardId = 'room_${room.id}';
                  final existing = await canvasRepo.getBoard(boardId);
                  await existing.fold(
                    (_) async {
                      final created = await canvasRepo.createBoard(
                        title: '${room.name} Whiteboard',
                        templateId: 'blank',
                        members: const [
                          CanvasMember(
                            id: 'me',
                            name: 'You',
                            role: CanvasRole.owner,
                          ),
                        ],
                      );
                      created.fold((_) {}, (b) {
                        if (mounted) context.push('/canvas/${b.id}');
                      });
                    },
                    (_) async {
                      if (mounted) context.push('/canvas/$boardId');
                    },
                  );
                },
              ),
            if (FeatureFlags.polls)
              ListTile(
                leading: const Icon(Icons.poll_outlined),
                title: const Text('Poll'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final poll = await showCreatePollSheet(context);
                  if (poll != null) {
                    _repo.setActivePoll(room.id, poll);
                  }
                },
              ),
            ListTile(
              leading: const Icon(Icons.grid_3x3_rounded),
              title: const Text('Mini game (Tic-Tac-Toe)'),
              onTap: () async {
                Navigator.pop(ctx);
                _repo.setGameOn(room.id, true);
                await showTicTacToeDialog(context);
                _repo.setGameOn(room.id, false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Photos'),
              onTap: () {
                Navigator.pop(ctx);
                showRoomPhotosSheet(
                  context,
                  room: room,
                  onAddPhoto: (path) async {
                    final next = room.copyWith(photos: [...room.photos, path]);
                    final res = await _repo.updateRoom(next);
                    res.fold((_) {}, (s) => setState(() => _room = s));
                  },
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.music_note_rounded),
              title: const Text('Music'),
              onTap: () async {
                Navigator.pop(ctx);
                sl<AppLockCubit>().ignoreNextResume();
                final res = await FilePicker.pickFiles(type: FileType.audio);
                final file = res.firstOrNull;
                if (file?.path == null) return;
                final saved = await MediaStorage.saveCopy(file!.path!);
                await _musicPlayer.play(DeviceFileSource(saved));
                _engine.musicPlaying = true;
                final next = room.copyWith(
                  nowPlayingTitle: file.name,
                  nowPlayingPath: saved,
                );
                final upd = await _repo.updateRoom(next);
                upd.fold((_) {}, (s) => setState(() => _room = s));
              },
            ),
            ListTile(
              leading: const Icon(Icons.movie_outlined),
              title: const Text('Movie / Watch party'),
              onTap: () async {
                Navigator.pop(ctx);
                final ctrl = TextEditingController(text: room.nowWatching ?? '');
                final title = await showAdaptiveDialog<String>(
                  context: context,
                  builder: (dCtx) => AlertDialog.adaptive(
                    title: const Text('Now watching'),
                    content: TextField(
                      controller: ctrl,
                      decoration:
                          const InputDecoration(hintText: 'Movie or show title'),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dCtx),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () =>
                            Navigator.pop(dCtx, ctrl.text.trim()),
                        child: const Text('Set'),
                      ),
                    ],
                  ),
                );
                if (title != null) {
                  final next = title.isEmpty
                      ? room.copyWith(clearWatching: true)
                      : room.copyWith(nowWatching: title);
                  final upd = await _repo.updateRoom(next);
                  upd.fold((_) {}, (s) => setState(() => _room = s));
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addFurnitureDialog() async {
    final room = _room;
    if (room == null) return;
    final type = await showModalBottomSheet<FurnitureType>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.palette.surface,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in FurnitureType.values)
                ActionChip(
                  label: Text(FurnitureSpec.of(t).label),
                  onPressed: () => Navigator.pop(ctx, t),
                ),
            ],
          ),
        ),
      ),
    );
    if (type == null) return;
    final item = FurnitureItem(
      id: 'fn_${DateTime.now().microsecondsSinceEpoch}',
      type: type,
      x: 4,
      y: 4,
    );
    final next = room.copyWith(furniture: [...room.furniture, item]);
    final res = await _repo.updateRoom(next);
    res.fold((_) {}, (s) {
      setState(() {
        _room = s;
        _selectedFurnitureId = item.id;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final room = _room;
    if (_loading || room == null) {
      return const Scaffold(
        backgroundColor: AppColors.lavenderLight,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final p = context.palette;
    final canManage = room.canManage('me');
    final now = DateTime.now();
    final recentChats = _presence.chatLines
        .where((l) => now.difference(l.time).inSeconds <= 8)
        .toList();
    final last3 = recentChats.length > 3
        ? recentChats.sublist(recentChats.length - 3)
        : recentChats;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: RoomPalette.skyBottom,
        body: Stack(
          children: [
            // Full-screen isometric 2.5D room
            Positioned.fill(
              child: RoomIsoCanvas(
                room: room,
                controller: _engine,
                editMode: _editMode,
                rotationQuarterTurns: _rotationTurns,
                selectedFurnitureId: _selectedFurnitureId,
                onTapFloor: (gx, gy) => _walkTo(gx, gy),
                onTapFurniture: (f) {
                  if (_editMode) {
                    setState(() => _selectedFurnitureId = f.id);
                  } else if (FurnitureSpec.of(f.type).isSeat) {
                    _walkTo(f.x, f.y, sitOn: f.id);
                  }
                },
                onMoveFurniture: (id, gx, gy) async {
                  final target =
                      room.furniture.where((f) => f.id == id).firstOrNull;
                  if (target == null) return;
                  if (isFurnitureBlocked(room, target, gx, gy)) {
                    AppSnackBar.show(context, 'Space blocked', isError: true);
                    return;
                  }
                  final next = room.copyWith(
                    furniture: room.furniture
                        .map((f) => f.id == id ? f.copyWith(x: gx, y: gy) : f)
                        .toList(),
                  );
                  final res = await _repo.updateRoom(next);
                  res.fold((_) {}, (s) => setState(() => _room = s));
                },
                onTapResident: _showResidentProfile,
                onLongPressMe: _showEmoteWheel,
              ),
            ),

            // Top translucent row: back, member circles with speaking glow, kebab
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                  child: Row(
                    children: [
                      _CircleOverlayBtn(
                        icon: Icons.arrow_back_rounded,
                        onTap: () => context.pop(),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _presence.residents.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (_, i) {
                              final r = _presence.residents[i];
                              return GestureDetector(
                                onTap: () => _showResidentProfile(r),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: r.isSpeaking
                                          ? AppColors.online
                                          : AppColors.surface,
                                      width: r.isSpeaking ? 2.5 : 1.5,
                                    ),
                                    boxShadow: r.isSpeaking
                                        ? [
                                            BoxShadow(
                                              color: AppColors.online
                                                  .withValues(alpha: 0.45),
                                              blurRadius: 8,
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: AppAvatar(name: r.name, size: 38),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      PopupMenuButton<String>(
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.ink.withValues(alpha: 0.45),
                          ),
                          child: const Icon(Icons.more_horiz_rounded,
                              color: AppColors.cream),
                        ),
                        onSelected: (v) async {
                          switch (v) {
                            case 'settings':
                              final res = await context
                                  .push<Object?>('/rooms/${room.id}/settings');
                              if (res == 'deleted' && context.mounted) {
                                context.pop();
                              } else if (res is RoomEntity && mounted) {
                                setState(() => _room = res);
                              }
                            case 'members':
                              showRoomMembersSheet(
                                context,
                                room: room,
                                repo: _repo,
                                onRoomUpdated: (s) => setState(() => _room = s),
                              );
                            case 'voice':
                              showRoomVoiceSheet(
                                context,
                                residents: _presence.residents,
                                nearbyVoice: _engine.nearbyVoice,
                                volumes: _volumes,
                                onNearbyChanged: (val) =>
                                    setState(() => _engine.nearbyVoice = val),
                                onVolumeChanged: (id, vol) =>
                                    _volumes[id] = vol,
                              );
                            case 'invite':
                              Clipboard.setData(
                                  ClipboardData(text: room.inviteCode));
                              AppSnackBar.show(context,
                                  'Invite code ${room.inviteCode} copied');
                            case 'edit':
                              setState(() {
                                _editMode = !_editMode;
                                _selectedFurnitureId = null;
                              });
                            case 'leave':
                              await sl<LeaveRoom>()(IdParams(room.id));
                              if (context.mounted) context.pop();
                          }
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                              value: 'settings', child: Text('Room settings')),
                          const PopupMenuItem(
                              value: 'members', child: Text('Members')),
                          const PopupMenuItem(
                              value: 'voice', child: Text('Voice settings')),
                          const PopupMenuItem(
                              value: 'invite', child: Text('Copy invite')),
                          if (canManage)
                            PopupMenuItem(
                              value: 'edit',
                              child: Text(_editMode ? 'Done editing' : 'Edit room'),
                            ),
                          const PopupMenuItem(
                              value: 'leave', child: Text('Leave room')),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Top banners (Now watching / Active poll / Activity chips)
            Positioned(
              top: 66,
              left: 14,
              right: 64,
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (room.nowPlayingTitle != null ||
                        _presence.gameOn ||
                        _presence.activePoll != null)
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (room.nowPlayingTitle != null)
                            _StatusPill('🎵 ${room.nowPlayingTitle}'),
                          if (_presence.gameOn) const _StatusPill('🎮 Game on'),
                          if (_presence.activePoll != null)
                            const _StatusPill('📊 Poll open'),
                        ],
                      ),
                    if (room.nowWatching != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.ink.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.movie_outlined,
                                color: AppColors.lavender, size: 16),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                room.nowWatching!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: AppColors.cream, fontSize: 12),
                              ),
                            ),
                            const SizedBox(width: 8),
                            for (final e in const ['❤️', '😂', '🔥'])
                              GestureDetector(
                                onTap: () => setState(() {
                                  _burstEmoji = e;
                                  _burstKey++;
                                }),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 3),
                                  child: Text(e,
                                      style: const TextStyle(fontSize: 14)),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                    if (_presence.activePoll != null) ...[
                      const SizedBox(height: 6),
                      Material(
                        color: p.surface.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: PollBubbleView(
                            poll: _presence.activePoll!,
                            onVote: (opt) => _repo.voteRoomPoll(room.id, opt),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Right-edge 90-degree rotate arrows
            Positioned(
              right: 12,
              top: MediaQuery.sizeOf(context).height * 0.42,
              child: Column(
                children: [
                  _CircleOverlayBtn(
                    icon: Icons.keyboard_arrow_up_rounded,
                    size: 36,
                    onTap: () =>
                        setState(() => _rotationTurns = (_rotationTurns + 1) % 4),
                  ),
                  const SizedBox(height: 8),
                  _CircleOverlayBtn(
                    icon: Icons.keyboard_arrow_down_rounded,
                    size: 36,
                    onTap: () =>
                        setState(() => _rotationTurns = (_rotationTurns + 3) % 4),
                  ),
                ],
              ),
            ),

            // Left-bottom last 3 fading chat cards + bottom controls
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: SafeArea(
                top: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!_editMode && last3.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final line in last3)
                              Container(
                                margin: const EdgeInsets.only(top: 5),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                constraints:
                                    const BoxConstraints(maxWidth: 250),
                                decoration: BoxDecoration(
                                  color: AppColors.surface.withValues(alpha: 0.90),
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          AppColors.ink.withValues(alpha: 0.08),
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AppAvatar(name: line.name, size: 22),
                                    const SizedBox(width: 7),
                                    Flexible(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            line.name,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.lavenderDark,
                                            ),
                                          ),
                                          Text(
                                            line.text,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.ink,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    if (_editMode)
                      _buildEditBar(room)
                    else
                      Row(
                        children: [
                          _CircleOverlayBtn(
                            icon: Icons.chat_bubble_outline_rounded,
                            onTap: _openChatInputSheet,
                          ),
                          const SizedBox(width: 10),
                          GestureDetector(
                            onTap: () {
                              setState(() => _micMuted = !_micMuted);
                              _repo.setMySpeaking(room.id, !_micMuted);
                            },
                            onLongPressStart: (_) {
                              HapticFeedback.lightImpact();
                              setState(() => _micMuted = false);
                              _repo.setMySpeaking(room.id, true);
                            },
                            onLongPressEnd: (_) {
                              setState(() => _micMuted = true);
                              _repo.setMySpeaking(room.id, false);
                            },
                            child: Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _micMuted
                                    ? AppColors.error
                                    : AppColors.lavenderDark,
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        AppColors.ink.withValues(alpha: 0.2),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                              child: Icon(
                                _micMuted
                                    ? Icons.mic_off_rounded
                                    : Icons.mic_rounded,
                                color: AppColors.cream,
                                size: 24,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          _CircleOverlayBtn(
                            icon: Icons.emoji_emotions_outlined,
                            onTap: _showEmoteWheel,
                          ),
                          const SizedBox(width: 10),
                          _CircleOverlayBtn(
                            icon: _deafened
                                ? Icons.headset_off_rounded
                                : Icons.headphones_rounded,
                            onTap: () => setState(() => _deafened = !_deafened),
                          ),
                          const Spacer(),
                          _CircleOverlayBtn(
                            icon: Icons.add_rounded,
                            bg: AppColors.lavenderDark,
                            onTap: _openActivities,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),

            if (_burstEmoji != null)
              Positioned.fill(
                child: ReactionBurstOverlay(
                  key: ValueKey(_burstKey),
                  glyph: _burstEmoji!,
                  onDone: () {
                    if (mounted) setState(() => _burstEmoji = null);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditBar(RoomEntity room) {
    final sel = room.furniture
        .where((f) => f.id == _selectedFurnitureId)
        .firstOrNull;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          FilledButton.icon(
            onPressed: _addFurnitureDialog,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add furniture'),
          ),
          const SizedBox(width: 8),
          if (sel != null) ...[
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(backgroundColor: AppColors.surface),
              onPressed: () async {
                final next = room.copyWith(
                  furniture: room.furniture
                      .map((f) => f.id == sel.id
                          ? f.copyWith(rotation: (f.rotation + 90) % 360)
                          : f)
                      .toList(),
                );
                final res = await _repo.updateRoom(next);
                res.fold((_) {}, (s) => setState(() => _room = s));
              },
              icon: const Icon(Icons.rotate_right_rounded, size: 18),
              label: const Text('Rotate'),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(backgroundColor: AppColors.surface),
              onPressed: () async {
                final next = room.copyWith(
                  furniture:
                      room.furniture.where((f) => f.id != sel.id).toList(),
                );
                final res = await _repo.updateRoom(next);
                res.fold((_) {}, (s) {
                  setState(() {
                    _room = s;
                    _selectedFurnitureId = null;
                  });
                });
              },
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Delete'),
            ),
            const SizedBox(width: 8),
          ],
          FilledButton(
            onPressed: () => setState(() {
              _editMode = false;
              _selectedFurnitureId = null;
            }),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}

class _CircleOverlayBtn extends StatelessWidget {
  const _CircleOverlayBtn({
    required this.icon,
    required this.onTap,
    this.size = 44,
    this.bg,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final Color? bg;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: bg ?? AppColors.ink.withValues(alpha: 0.45),
        ),
        child: Icon(icon, color: AppColors.cream, size: size * 0.48),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.cream,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
