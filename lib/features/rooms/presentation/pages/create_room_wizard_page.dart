import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/features/contacts/presentation/bloc/contacts_bloc.dart';
import 'package:namma_chat/features/rooms/data/datasources/room_local_data_source.dart';
import 'package:namma_chat/features/rooms/domain/entities/room_entities.dart';
import 'package:namma_chat/features/rooms/domain/usecases/room_usecases.dart';
import 'package:namma_chat/features/rooms/engine/room_engine_controller.dart';
import 'package:namma_chat/features/rooms/engine/room_iso_painter.dart';
import 'package:namma_chat/features/rooms/presentation/rooms_palette.dart';
import 'package:namma_chat/injection_container.dart';

class CreateRoomWizardPage extends StatefulWidget {
  const CreateRoomWizardPage({super.key});

  @override
  State<CreateRoomWizardPage> createState() => _CreateRoomWizardPageState();
}

class _CreateRoomWizardPageState extends State<CreateRoomWizardPage>
    with TickerProviderStateMixin {
  int _step = 0; // 0..3
  final _typePageCtrl = PageController(viewportFraction: 0.86);
  final _themePageCtrl = PageController(viewportFraction: 0.86);
  late final RoomEngineController _previewEngine;

  RoomType _type = RoomType.hangout;
  int _themeIndex = 0;
  String _lightingMode = 'auto'; // auto | day | evening | night
  bool _ambience = true;
  RoomPrivacy _privacy = RoomPrivacy.public;
  int _capacity = 12;
  final List<String> _tags = [];
  final Set<String> _invitedIds = {};

  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _tagCtrl = TextEditingController();
  late final String _previewCode =
      'NM${1000 + math.Random().nextInt(8999)}';
  bool _building = false;
  int _dropStep = 0;

  static const _typeMeta = [
    (RoomType.personal, 'Personal', 'Cozy bedroom with warm lamp & moonlight'),
    (RoomType.hangout, 'Hangout', 'Fairy-light lounge with sofa & plants'),
    (RoomType.study, 'Study', 'Quiet library with bookshelves & ticking clock'),
    (RoomType.gaming, 'Gaming', 'Neon arcade grid with TV & bean bags'),
    (RoomType.music, 'Music', 'Stage spotlights, speakers & disco sparkles'),
    (RoomType.movie, 'Movie', 'Cinema screen glow, sofas & popcorn'),
  ];

  @override
  void initState() {
    super.initState();
    _previewEngine = RoomEngineController()..attachTicker(this);
    _typePageCtrl.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _previewEngine.dispose();
    _typePageCtrl.dispose();
    _themePageCtrl.dispose();
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _tagCtrl.dispose();
    super.dispose();
  }

  RoomLighting _resolvedLighting() {
    switch (_lightingMode) {
      case 'day':
        return RoomLighting.day;
      case 'evening':
        return RoomLighting.evening;
      case 'night':
        return RoomLighting.night;
      default:
        final h = DateTime.now().hour;
        if (h >= 6 && h < 17) return RoomLighting.day;
        if (h >= 17 && h < 20) return RoomLighting.evening;
        return RoomLighting.night;
    }
  }

  RoomEntity _buildPreviewRoom(RoomType type, int themeIndex) => RoomEntity(
        id: 'wiz_${type.name}_$themeIndex',
        name: _nameCtrl.text.trim().isEmpty ? 'Preview' : _nameCtrl.text.trim(),
        type: type,
        themeIndex: themeIndex,
        lighting: _resolvedLighting(),
        furniture: RoomLocalDataSourceImpl.defaultFurnitureFor(type),
        inviteCode: _previewCode,
        createdAt: DateTime(2026),
      );

  Future<void> _createRoom() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      AppSnackBar.show(context, 'Enter a room name', isError: true);
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() {
      _building = true;
      _dropStep = 0;
    });
    for (int i = 1; i <= 4; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 140));
      if (!mounted) return;
      setState(() => _dropStep = i);
    }

    final contacts = context.read<ContactsBloc>().state.contacts;
    final members = [
      for (final c in contacts)
        if (_invitedIds.contains(c.id))
          RoomMember(userId: c.id, name: c.name),
    ];

    final res = await sl<CreateRoom>()(
      CreateRoomParams(
        name: name,
        description: _descCtrl.text.trim(),
        type: _type,
        privacy: _privacy,
        themeIndex: _themeIndex,
        lighting: _resolvedLighting(),
        lightingMode: _lightingMode,
        ambienceEnabled: _ambience,
        capacity: _capacity,
        tags: _tags,
        extraMembers: members,
      ),
    );
    if (!mounted) return;
    res.fold(
      (f) {
        setState(() => _building = false);
        AppSnackBar.show(context, f.message, isError: true);
      },
      (room) => context.pushReplacement('/rooms/${room.id}'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: RoomsPalette.deepNight,
        body: SafeArea(
          child: ResponsiveCenter(
            maxWidth: 680,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 16, 6),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close_rounded,
                            color: AppColors.cream),
                        onPressed: () => context.pop(),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Create room',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    color: AppColors.cream,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            Text(
                              'Step ${_step + 1} of 4',
                              style: TextStyle(
                                color: AppColors.cream.withValues(alpha: 0.65),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: LinearProgressIndicator(
                    value: (_step + 1) / 4,
                    minHeight: 5,
                    borderRadius: BorderRadius.circular(4),
                    backgroundColor: AppColors.cream.withValues(alpha: 0.14),
                    color: AppColors.lavender,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: switch (_step) {
                    0 => _buildStepType(),
                    1 => _buildStepStyle(),
                    2 => _buildStepDetails(),
                    _ => _buildStepInvite(),
                  },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: Row(
                    children: [
                      if (_step > 0)
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.cream,
                              side: BorderSide(color: RoomsPalette.cardBorder),
                            ),
                            onPressed: _building
                                ? null
                                : () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _step--);
                                  },
                            child: const Text('Back'),
                          ),
                        ),
                      if (_step > 0) const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: AppButton(
                          label: _step < 3 ? 'Next' : 'Create room',
                          isLoading: _building,
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            if (_step == 2 && _nameCtrl.text.trim().isEmpty) {
                              AppSnackBar.show(
                                context,
                                'Enter a room name',
                                isError: true,
                              );
                              return;
                            }
                            if (_step < 3) {
                              setState(() => _step++);
                            } else {
                              _createRoom();
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepType() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Choose your space',
            style: TextStyle(
              color: AppColors.cream,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: PageView.builder(
            controller: _typePageCtrl,
            itemCount: _typeMeta.length,
            onPageChanged: (i) {
              HapticFeedback.selectionClick();
              setState(() => _type = _typeMeta[i].$1);
            },
            itemBuilder: (_, i) {
              final meta = _typeMeta[i];
              final page = _typePageCtrl.hasClients
                  ? (_typePageCtrl.page ?? _typePageCtrl.initialPage.toDouble())
                  : 0.0;
              final delta = (i - page).abs().clamp(0.0, 1.0);
              final selected = _type == meta.$1;
              return Transform.scale(
                scale: 1 - delta * 0.06,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        RoomsPalette.cardDarkTop,
                        RoomsPalette.cardDarkBottom,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: selected
                          ? AppColors.lavender
                          : RoomsPalette.cardBorder,
                      width: selected ? 2 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: RoomsPalette.lavenderGlow,
                        blurRadius: 16,
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: RoomIsoCanvas(
                          room: _buildPreviewRoom(meta.$1, _themeIndex),
                          controller: _previewEngine,
                          editMode: false,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              meta.$2,
                              style: const TextStyle(
                                color: AppColors.cream,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              meta.$3,
                              style: TextStyle(
                                color: AppColors.cream.withValues(alpha: 0.7),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStepStyle() {
    const lightings = [
      ('auto', 'Auto'),
      ('day', 'Day'),
      ('evening', 'Evening'),
      ('night', 'Night'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Pick a theme & lighting',
            style: TextStyle(
              color: AppColors.cream,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: PageView.builder(
            controller: _themePageCtrl,
            itemCount: RoomsPalette.themes.length,
            onPageChanged: (i) {
              HapticFeedback.selectionClick();
              setState(() => _themeIndex = i);
            },
            itemBuilder: (_, i) {
              final t = RoomsPalette.themes[i];
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      RoomsPalette.cardDarkTop,
                      RoomsPalette.cardDarkBottom,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: _themeIndex == i
                        ? AppColors.lavender
                        : RoomsPalette.cardBorder,
                    width: _themeIndex == i ? 2 : 1,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: RoomIsoCanvas(
                        room: _buildPreviewRoom(_type, i),
                        controller: _previewEngine,
                        editMode: false,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.name,
                            style: const TextStyle(
                              color: AppColors.cream,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            t.subtitle,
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
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            children: [
              for (final l in lightings)
                ChoiceChip(
                  label: Text(l.$2),
                  selected: _lightingMode == l.$1,
                  onSelected: (_) => setState(() => _lightingMode = l.$1),
                ),
            ],
          ),
        ),
        SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 20),
          title: const Text(
            'Room ambience',
            style: TextStyle(color: AppColors.cream),
          ),
          subtitle: Text(
            'Subtle background sound & glow',
            style: TextStyle(color: AppColors.cream.withValues(alpha: 0.65)),
          ),
          value: _ambience,
          onChanged: (v) => setState(() => _ambience = v),
        ),
      ],
    );
  }

  Widget _buildStepDetails() {
    const privacies = [
      (
        RoomPrivacy.public,
        Icons.public_rounded,
        'Public',
        'Anyone in Explore can join right away',
      ),
      (
        RoomPrivacy.private,
        Icons.lock_outline_rounded,
        'Private',
        'Visible in Explore, requires invite code to enter',
      ),
      (
        RoomPrivacy.inviteOnly,
        Icons.vpn_key_outlined,
        'Invite only',
        'Hidden from Explore; join only with the invite code',
      ),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _nameCtrl,
            style: const TextStyle(color: AppColors.cream),
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: 'Room name',
              labelStyle: TextStyle(
                color: AppColors.cream.withValues(alpha: 0.7),
              ),
              filled: true,
              fillColor: RoomsPalette.cardDarkTop,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: RoomsPalette.cardBorder),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            style: const TextStyle(color: AppColors.cream),
            maxLines: 2,
            decoration: InputDecoration(
              labelText: 'Description (optional)',
              labelStyle: TextStyle(
                color: AppColors.cream.withValues(alpha: 0.7),
              ),
              filled: true,
              fillColor: RoomsPalette.cardDarkTop,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: RoomsPalette.cardBorder),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Privacy',
            style: TextStyle(
              color: AppColors.cream,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          for (final pr in privacies)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => setState(() => _privacy = pr.$1),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: RoomsPalette.cardDarkTop,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: _privacy == pr.$1
                          ? AppColors.lavender
                          : RoomsPalette.cardBorder,
                      width: _privacy == pr.$1 ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(pr.$2, color: AppColors.lavender),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pr.$3,
                              style: const TextStyle(
                                color: AppColors.cream,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              pr.$4,
                              style: TextStyle(
                                color: AppColors.cream.withValues(alpha: 0.65),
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
            ),
          const SizedBox(height: 12),
          const Text(
            'Capacity',
            style: TextStyle(
              color: AppColors.cream,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              for (final cap in const [4, 8, 12, 20])
                ChoiceChip(
                  label: Text('$cap people'),
                  selected: _capacity == cap,
                  onSelected: (_) => setState(() => _capacity = cap),
                ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Tags (up to 3)',
            style: TextStyle(
              color: AppColors.cream,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _tagCtrl,
                  style: const TextStyle(color: AppColors.cream),
                  decoration: InputDecoration(
                    hintText: 'Add a tag...',
                    hintStyle: TextStyle(
                      color: AppColors.cream.withValues(alpha: 0.5),
                    ),
                    isDense: true,
                    filled: true,
                    fillColor: RoomsPalette.cardDarkTop,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _tags.length >= 3
                    ? null
                    : () {
                        final t = _tagCtrl.text.trim();
                        if (t.isNotEmpty) {
                          setState(() => _tags.add(t));
                          _tagCtrl.clear();
                        }
                      },
                child: const Text('Add'),
              ),
            ],
          ),
          if (_tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final t in _tags)
                  Chip(
                    label: Text('#$t'),
                    onDeleted: () => setState(() => _tags.remove(t)),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildStepInvite() {
    final contacts = context.watch<ContactsBloc>().state.contacts;
    final preview = _buildPreviewRoom(_type, _themeIndex);
    final dropCount = _building
        ? ((preview.furniture.length * _dropStep) / 4).ceil()
        : preview.furniture.length;
    final animatedRoom = preview.copyWith(
      furniture: preview.furniture.take(dropCount).toList(),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 170,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: RoomsPalette.cardBorder),
            ),
            clipBehavior: Clip.antiAlias,
            child: RoomIsoCanvas(
              room: animatedRoom,
              controller: _previewEngine,
              editMode: false,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: RoomsPalette.cardDarkTop,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: RoomsPalette.cardBorder),
            ),
            child: Row(
              children: [
                const Icon(Icons.vpn_key_outlined, color: AppColors.lavender),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Invite code',
                        style: TextStyle(
                          color: AppColors.cream.withValues(alpha: 0.65),
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        _previewCode,
                        style: const TextStyle(
                          color: AppColors.cream,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (contacts.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Invite friends (optional)',
              style: TextStyle(
                color: AppColors.cream,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in contacts)
                  FilterChip(
                    label: Text(c.name.split(' ').first),
                    selected: _invitedIds.contains(c.id),
                    onSelected: (v) => setState(() {
                      v ? _invitedIds.add(c.id) : _invitedIds.remove(c.id);
                    }),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
