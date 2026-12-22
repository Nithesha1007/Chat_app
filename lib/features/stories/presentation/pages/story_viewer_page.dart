import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/utils/date_formatter.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/features/stories/domain/entities/story_entity.dart';
import 'package:namma_chat/features/stories/presentation/bloc/stories_bloc.dart';

class StoryViewerPage extends StatefulWidget {
  const StoryViewerPage({super.key, required this.authorId});
  final String authorId;

  @override
  State<StoryViewerPage> createState() => _StoryViewerPageState();
}

class _StoryViewerPageState extends State<StoryViewerPage> {
  int _index = 0;
  double _progress = 0;
  Timer? _timer;
  List<StoryEntity> _stories = const [];

  @override
  void initState() {
    super.initState();
    _stories = context.read<StoriesBloc>().state.forAuthor(widget.authorId);
    if (_stories.isNotEmpty) {
      _startTimer();
      _markCurrentSeen();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _markCurrentSeen() {
    if (_index < _stories.length && !_stories[_index].isSeen) {
      context.read<StoriesBloc>().add(StorySeenMarked(_stories[_index].id));
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _progress = 0;
    const tick = Duration(milliseconds: 50);
    const totalMs = 5000;
    _timer = Timer.periodic(tick, (t) {
      if (!mounted) return;
      setState(() {
        _progress += tick.inMilliseconds / totalMs;
        if (_progress >= 1.0) {
          _next();
        }
      });
    });
  }

  void _next() {
    if (_index + 1 < _stories.length) {
      setState(() => _index++);
      _markCurrentSeen();
      _startTimer();
    } else {
      _timer?.cancel();
      if (mounted) context.pop();
    }
  }

  void _prev() {
    if (_index > 0) {
      setState(() => _index--);
      _startTimer();
    } else {
      _startTimer();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_stories.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.ink,
        body: Center(
          child: TextButton(
            onPressed: () => context.pop(),
            child: const Text('Close', style: TextStyle(color: AppColors.cream)),
          ),
        ),
      );
    }

    final story = _stories[_index];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.ink,
        body: GestureDetector(
          onTapUp: (details) {
            final width = MediaQuery.sizeOf(context).width;
            if (details.globalPosition.dx < width * 0.35) {
              _prev();
            } else {
              _next();
            }
          },
          onVerticalDragEnd: (details) {
            if ((details.primaryVelocity ?? 0) > 250) {
              context.pop();
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (story.type == StoryType.text)
                Container(
                  color: StoryBackgrounds.at(story.backgroundIndex),
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  alignment: Alignment.center,
                  child: Text(
                    story.text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: StoryBackgrounds.textColorAt(story.backgroundIndex),
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                )
              else if (story.imagePath != null &&
                  !kIsWeb &&
                  File(story.imagePath!).existsSync())
                Center(
                  child: Image.file(
                    File(story.imagePath!),
                    fit: BoxFit.contain,
                  ),
                )
              else
                const Center(
                  child: Text(
                    'Story image unavailable',
                    style: TextStyle(color: AppColors.cream),
                  ),
                ),

              // Top overlay: progress bars + author + close
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          for (var i = 0; i < _stories.length; i++)
                            Expanded(
                              child: Container(
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                height: 3,
                                decoration: BoxDecoration(
                                  color: AppColors.cream.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: i < _index
                                      ? 1.0
                                      : (i == _index
                                          ? _progress.clamp(0.0, 1.0)
                                          : 0.0),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: AppColors.cream,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          AppAvatar(name: story.authorName, size: 38),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  story.authorId == 'me'
                                      ? 'Your story'
                                      : story.authorName,
                                  style: const TextStyle(
                                    color: AppColors.cream,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  DateFormatter.clock(story.createdAt),
                                  style: TextStyle(
                                    color: AppColors.cream.withValues(alpha: 0.7),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => context.pop(),
                            icon: const Icon(Icons.close_rounded,
                                color: AppColors.cream),
                          ),
                        ],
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
}
