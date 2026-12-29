import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/features/rooms/data/datasources/room_local_data_source.dart';
import 'package:namma_chat/features/rooms/domain/entities/room_entities.dart';
import 'package:namma_chat/features/rooms/domain/entities/room_templates.dart';
import 'package:namma_chat/features/rooms/domain/repositories/room_repository.dart';
import 'package:namma_chat/features/rooms/domain/usecases/room_usecases.dart';
import 'package:namma_chat/features/rooms/engine/room_thumbnail.dart';
import 'package:namma_chat/features/rooms/presentation/rooms_palette.dart';
import 'package:namma_chat/features/spaces/presentation/widgets/spaces_widgets.dart';
import 'package:namma_chat/injection_container.dart';

class RoomsHomeView extends StatefulWidget {
  const RoomsHomeView({super.key});

  @override
  State<RoomsHomeView> createState() => _RoomsHomeViewState();
}

class _RoomsHomeViewState extends State<RoomsHomeView> {
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  String? _error;
  List<RoomEntity> _rooms = const [];
  String _query = '';
  int _filterIdx = 0; // 0 = All, 1..6 = RoomType

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await sl<GetRooms>()(NoParams());
    if (!mounted) return;
    res.fold(
      (f) => setState(() {
        _loading = false;
        _error = f.message;
      }),
      (list) => setState(() {
        _rooms = list;
        _loading = false;
        _error = null;
      }),
    );
  }

  Future<void> _openRoom(RoomEntity room) async {
    final avatarRes = await sl<GetAvatar>()(NoParams());
    if (!mounted) return;
    final hasAvatar = avatarRes.fold((_) => false, (a) => a != null);
    if (!hasAvatar) {
      final saved = await context.push<bool>('/rooms/avatar');
      if (saved != true || !mounted) return;
    }

    String? inviteCode;
    final isMember = room.members.any((m) => m.userId == 'me');
    if (room.privacy == RoomPrivacy.private && !isMember) {
      inviteCode = await _askInviteCode();
      if (inviteCode == null || !mounted) return;
    }

    final joinRes = await sl<JoinRoom>()(
      JoinRoomParams(room.id, inviteCode: inviteCode),
    );
    if (!mounted) return;
    await joinRes.fold(
      (f) async => AppSnackBar.show(context, f.message, isError: true),
      (_) async {
        await context.push('/rooms/${room.id}');
        _load();
      },
    );
  }

  Future<void> _useTemplate(RoomTemplate tpl) async {
    final nameCtrl = TextEditingController(text: tpl.title);
    RoomPrivacy privacy = RoomPrivacy.public;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.palette.surface,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tpl.title,
                  style: Theme.of(ctx)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Room name'),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final pr in const [
                      (RoomPrivacy.public, 'Public'),
                      (RoomPrivacy.private, 'Private'),
                      (RoomPrivacy.inviteOnly, 'Invite only'),
                    ])
                      ChoiceChip(
                        label: Text(pr.$2),
                        selected: privacy == pr.$1,
                        onSelected: (_) => setSheet(() => privacy = pr.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                AppButton(
                  label: 'Create & enter',
                  onPressed: () => Navigator.pop(ctx, true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final chosenName = nameCtrl.text.trim();
    nameCtrl.dispose();
    if (confirmed != true || !mounted) return;

    final res = await sl<CreateRoom>()(
      CreateRoomParams(
        name: chosenName.isEmpty ? tpl.title : chosenName,
        description: tpl.subtitle,
        type: tpl.type,
        privacy: privacy,
        themeIndex: tpl.themeIndex,
        lighting: tpl.lighting,
        pinnedWhiteboard: tpl.pinnedWhiteboard,
      ),
    );
    if (!mounted) return;
    res.fold(
      (f) => AppSnackBar.show(context, f.message, isError: true),
      (room) async {
        await _load();
        if (mounted) _openRoom(room);
      },
    );
  }

  Future<void> _joinByCodeDialog() async {
    final code = await _askInviteCode(title: 'Join with invite code');
    if (code == null || code.isEmpty || !mounted) return;
    final res = await sl<RoomRepository>().joinByInviteCode(code);
    if (!mounted) return;
    await res.fold(
      (f) async => AppSnackBar.show(context, f.message, isError: true),
      (room) async {
        await context.push('/rooms/${room.id}');
        _load();
      },
    );
  }

  Future<String?> _askInviteCode({String title = 'Private room'}) async {
    final ctrl = TextEditingController();
    final val = await showAdaptiveDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(hintText: 'Enter invite code'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Join'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    return val;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const _RoomsLoadingSkeleton();
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              EmptyState(
                icon: Icons.error_outline_rounded,
                title: 'Could not load rooms',
                message: _error!,
              ),
              const SizedBox(height: 12),
              AppButton(label: 'Retry', onPressed: _load),
            ],
          ),
        ),
      );
    }

    final p = context.palette;
    final selectedType =
        _filterIdx == 0 ? null : RoomType.values[_filterIdx - 1];
    final matches = _rooms.where((r) {
      if (selectedType != null && r.type != selectedType) return false;
      if (_query.isNotEmpty &&
          !r.name.toLowerCase().contains(_query.toLowerCase()) &&
          !r.description.toLowerCase().contains(_query.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    final mine = matches
        .where((r) => r.members.any((m) => m.userId == 'me'))
        .toList();
    final explore = matches
        .where((r) => r.privacy == RoomPrivacy.public)
        .toList();

    final friendsHere = <({RoomMember member, RoomEntity room})>[];
    for (final r in _rooms.where((r) => r.privacy == RoomPrivacy.public)) {
      for (final m in r.members) {
        if (m.userId != 'me' && !m.banned) {
          friendsHere.add((member: m, room: r));
        }
      }
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          context.isCompact ? 186 : 104,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: SpacesSearchBar(
                  controller: _searchCtrl,
                  hint: 'Search rooms...',
                  onChanged: (v) => setState(() => _query = v.trim()),
                  onClear: () {
                    _searchCtrl.clear();
                    setState(() => _query = '');
                  },
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: 'Join with invite code',
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _joinByCodeDialog,
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.lavenderLight.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.border),
                    ),
                    child: const Icon(
                      Icons.person_add_alt_1_rounded,
                      color: AppColors.lavenderDark,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FilterChipsRow(
            labels: const [
              'All',
              'Personal',
              'Hangout',
              'Study',
              'Gaming',
              'Music',
              'Movie',
            ],
            selectedIndex: _filterIdx,
            onSelected: (i) => setState(() => _filterIdx = i),
          ),

          // Quick start templates carousel
          const SizedBox(height: 16),
          const SectionHeader(title: 'Quick start'),
          const SizedBox(height: 8),
          SizedBox(
            height: 174,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: RoomTemplates.all.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final tpl = RoomTemplates.all[i];
                final previewRoom = RoomEntity(
                  id: 'tpl_${tpl.id}',
                  name: tpl.title,
                  type: tpl.type,
                  themeIndex: tpl.themeIndex,
                  lighting: tpl.lighting,
                  furniture:
                      RoomLocalDataSourceImpl.defaultFurnitureFor(tpl.type),
                  inviteCode: 'TPL',
                  createdAt: DateTime(2026),
                );
                return SizedBox(
                  width: 168,
                  child: _DarkImmersiveCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: 84,
                          child: RoomThumbnail(
                            room: previewRoom,
                            width: 168,
                            height: 84,
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tpl.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.cream,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  tpl.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppColors.cream
                                        .withValues(alpha: 0.65),
                                    fontSize: 10.5,
                                  ),
                                ),
                                const Spacer(),
                                SizedBox(
                                  height: 28,
                                  width: double.infinity,
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.lavenderDark,
                                      foregroundColor: AppColors.cream,
                                      padding: EdgeInsets.zero,
                                    ),
                                    onPressed: () => _useTemplate(tpl),
                                    child: const Text(
                                      'Use',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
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
              },
            ),
          ),

          // Friends are here row
          if (friendsHere.isNotEmpty) ...[
            const SizedBox(height: 16),
            const SectionHeader(title: 'Friends are here'),
            const SizedBox(height: 8),
            SizedBox(
              height: 68,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: friendsHere.take(8).length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final entry = friendsHere[i];
                  return InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => _openRoom(entry.room),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            RoomsPalette.cardDarkTop,
                            RoomsPalette.cardDarkBottom,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: RoomsPalette.cardBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppAvatar(
                            name: entry.member.name,
                            size: 36,
                            isOnline: true,
                          ),
                          const SizedBox(width: 8),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.member.name,
                                style: const TextStyle(
                                  color: AppColors.cream,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                              Text(
                                entry.room.name,
                                style: TextStyle(
                                  color: AppColors.cream.withValues(alpha: 0.65),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 12,
                            color: AppColors.lavender,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],

          // Your rooms
          const SizedBox(height: 16),
          SectionHeader(
            title: 'Your rooms',
            actionLabel: mine.isEmpty ? null : 'See All →',
            onAction: mine.isEmpty ? null : () => context.push('/rooms/mine'),
          ),
          const SizedBox(height: 8),
          if (mine.isEmpty)
            InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () => context.push('/rooms/create'),
              child: _DarkImmersiveCard(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: AppColors.lavenderDark,
                        child: Icon(Icons.add_rounded, color: AppColors.cream),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Create your first room',
                              style: TextStyle(
                                color: AppColors.cream,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Design an isometric hangout for friends',
                              style: TextStyle(
                                color: AppColors.cream.withValues(alpha: 0.68),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SizedBox(
              height: 222,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: mine.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) => SizedBox(
                  width: 296,
                  child: _YourRoomCard(
                    room: mine[i],
                    onTap: () => _openRoom(mine[i]),
                  ),
                ),
              ),
            ),

          // Explore
          const SizedBox(height: 18),
          const SectionHeader(title: 'Explore'),
          const SizedBox(height: 8),
          if (explore.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: EmptyState(
                icon: Icons.meeting_room_outlined,
                title: 'No rooms found',
                message: 'Try a different filter or create your own room.',
              ),
            )
          else
            for (final r in explore)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ExploreRoomCard(
                  room: r,
                  isMember: r.members.any((m) => m.userId == 'me'),
                  onTap: () => _openRoom(r),
                ),
              ),
        ],
      ),
    );
  }
}

class _DarkImmersiveCard extends StatelessWidget {
  const _DarkImmersiveCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [RoomsPalette.cardDarkTop, RoomsPalette.cardDarkBottom],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: RoomsPalette.cardBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: RoomsPalette.lavenderGlow,
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _RoomsLoadingSkeleton extends StatelessWidget {
  const _RoomsLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          height: 46,
          decoration: BoxDecoration(
            color: RoomsPalette.skeletonBase.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(24),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          height: 170,
          decoration: BoxDecoration(
            color: RoomsPalette.skeletonBase.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(24),
          ),
        ),
        const SizedBox(height: 16),
        for (int i = 0; i < 3; i++)
          Container(
            height: 110,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: RoomsPalette.skeletonBase.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(24),
            ),
          ),
      ],
    );
  }
}

IconData _typeIcon(RoomType t) => switch (t) {
      RoomType.hangout => Icons.coffee_outlined,
      RoomType.study => Icons.school_outlined,
      RoomType.music => Icons.music_note_rounded,
      RoomType.gaming => Icons.sports_esports_outlined,
      RoomType.movie => Icons.movie_outlined,
      RoomType.personal => Icons.home_outlined,
    };

String _typeLabel(RoomType t) =>
    t.name[0].toUpperCase() + t.name.substring(1);

String _formatMembers(int count) {
  if (count >= 1000) {
    return '${(count / 1000).toStringAsFixed(1)}K Members';
  }
  return '$count Members';
}

class _YourRoomCard extends StatelessWidget {
  const _YourRoomCard({required this.room, required this.onTap});
  final RoomEntity room;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeMembers = room.members.where((m) => !m.banned).toList();

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: _DarkImmersiveCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 126,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RoomThumbnail(
                      room: room,
                      width: 296,
                      height: 126,
                    ),
                  ),
                  Positioned(
                    right: 10,
                    top: 10,
                    child: OnlineBadge(count: room.effectiveOnlineCount),
                  ),
                  if (room.privacy != RoomPrivacy.public)
                    const Positioned(
                      left: 10,
                      top: 10,
                      child: CircleAvatar(
                        radius: 13,
                        backgroundColor: AppColors.ink,
                        child: Icon(
                          Icons.lock_outline_rounded,
                          size: 14,
                          color: AppColors.cream,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.cream,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      TypeChip(
                        icon: _typeIcon(room.type),
                        label: _typeLabel(room.type),
                      ),
                      const Spacer(),
                      AvatarStack(
                        names: activeMembers.map((m) => m.name).toList(),
                        max: 3,
                        size: 24,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExploreRoomCard extends StatelessWidget {
  const _ExploreRoomCard({
    required this.room,
    required this.isMember,
    required this.onTap,
  });

  final RoomEntity room;
  final bool isMember;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: _DarkImmersiveCard(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: IntrinsicHeight(
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: RoomThumbnail(room: room, width: 96, height: 96),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              room.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.cream,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          OnlineBadge(count: room.effectiveOnlineCount),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        room.description.isEmpty
                            ? 'Hang out with friends'
                            : room.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.cream.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.people_outline_rounded,
                            size: 14,
                            color: AppColors.cream.withValues(alpha: 0.65),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatMembers(room.effectiveMemberCount),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.cream.withValues(alpha: 0.65),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  margin:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  color: RoomsPalette.cardBorder,
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.lavenderDark,
                    foregroundColor: AppColors.cream,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: onTap,
                  child: Text(
                    isMember ? 'Open' : 'Join',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Full grid page for "Your Rooms" ("See All ->").
class YourRoomsGridPage extends StatefulWidget {
  const YourRoomsGridPage({super.key});

  @override
  State<YourRoomsGridPage> createState() => _YourRoomsGridPageState();
}

class _YourRoomsGridPageState extends State<YourRoomsGridPage> {
  bool _loading = true;
  List<RoomEntity> _mine = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await sl<GetRooms>()(NoParams());
    if (!mounted) return;
    res.fold(
      (_) => setState(() => _loading = false),
      (list) => setState(() {
        _mine = list.where((r) => r.members.any((m) => m.userId == 'me')).toList();
        _loading = false;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DarkHeaderScaffold(
      title: 'Your Rooms',
      showBack: true,
      body: ResponsiveCenter(
        maxWidth: 720,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _mine.isEmpty
                ? const EmptyState(
                    icon: Icons.meeting_room_outlined,
                    title: 'No rooms yet',
                    message: 'Join or create a room to see it here.',
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _mine.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: context.isCompact ? 1 : 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      mainAxisExtent: 222,
                    ),
                    itemBuilder: (_, i) => _YourRoomCard(
                      room: _mine[i],
                      onTap: () => context.push('/rooms/${_mine[i].id}'),
                    ),
                  ),
      ),
    );
  }
}
