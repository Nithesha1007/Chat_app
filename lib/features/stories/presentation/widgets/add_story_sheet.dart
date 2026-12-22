import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/media_storage.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:namma_chat/features/settings/presentation/cubit/app_lock_cubit.dart';
import 'package:namma_chat/features/stories/domain/entities/story_entity.dart';
import 'package:namma_chat/features/stories/presentation/bloc/stories_bloc.dart';
import 'package:namma_chat/injection_container.dart';

Future<void> showAddStorySheet(BuildContext context) {
  final palette = context.palette;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: palette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetCtx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Add Story',
              style: Theme.of(sheetCtx)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            ListTile(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              leading: const CircleAvatar(
                backgroundColor: AppColors.lavenderLight,
                child: Icon(Icons.text_fields_rounded,
                    color: AppColors.lavenderDark),
              ),
              title: const Text('Text story',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Write a status with a colored background'),
              onTap: () {
                Navigator.pop(sheetCtx);
                _showTextStoryDialog(context);
              },
            ),
            const SizedBox(height: 6),
            ListTile(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              leading: const CircleAvatar(
                backgroundColor: AppColors.creamDark,
                child:
                    Icon(Icons.photo_library_rounded, color: AppColors.ink),
              ),
              title: const Text('Photo story',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Choose a photo from gallery'),
              onTap: () {
                Navigator.pop(sheetCtx);
                _pickPhotoStory(context);
              },
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> _pickPhotoStory(BuildContext context) async {
  if (kIsWeb) {
    AppSnackBar.show(context, 'Photo stories work on the mobile app');
    return;
  }
  try {
    sl<AppLockCubit>().ignoreNextResume();
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked == null || !context.mounted) return;
    final saved = await MediaStorage.saveCopy(picked.path);
    if (!context.mounted) return;
    final auth = context.read<AuthBloc>().state;
    final name = auth is AuthAuthenticated ? auth.user.name : 'You';
    context.read<StoriesBloc>().add(StoryImageAdded(
          authorId: 'me',
          authorName: name,
          imagePath: saved,
        ));
    AppSnackBar.show(context, 'Story added');
  } catch (_) {
    if (context.mounted) {
      AppSnackBar.show(context, 'Could not add photo story', isError: true);
    }
  }
}

Future<void> _showTextStoryDialog(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _TextStoryComposer(
      onSubmit: (text, bgIndex) {
        final auth = context.read<AuthBloc>().state;
        final name = auth is AuthAuthenticated ? auth.user.name : 'You';
        context.read<StoriesBloc>().add(StoryTextAdded(
              authorId: 'me',
              authorName: name,
              text: text,
              backgroundIndex: bgIndex,
            ));
      },
    ),
  );
}

class _TextStoryComposer extends StatefulWidget {
  const _TextStoryComposer({required this.onSubmit});
  final void Function(String text, int backgroundIndex) onSubmit;

  @override
  State<_TextStoryComposer> createState() => _TextStoryComposerState();
}

class _TextStoryComposerState extends State<_TextStoryComposer> {
  final _controller = TextEditingController();
  int _bg = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'New text story',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          Container(
            height: 160,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: StoryBackgrounds.at(_bg),
              borderRadius: BorderRadius.circular(20),
            ),
            alignment: Alignment.center,
            child: TextField(
              controller: _controller,
              maxLines: 4,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: StoryBackgrounds.textColorAt(_bg),
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: 'Type a story...',
                hintStyle: TextStyle(
                  color: StoryBackgrounds.textColorAt(_bg).withValues(alpha: 0.55),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < StoryBackgrounds.colors.length; i++)
                GestureDetector(
                  onTap: () => setState(() => _bg = i),
                  child: Container(
                    width: 36,
                    height: 36,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: StoryBackgrounds.colors[i],
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _bg == i ? AppColors.lavenderDark : AppColors.tan,
                        width: _bg == i ? 3 : 1.2,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          AppButton(
            label: 'Share story',
            onPressed: () {
              final text = _controller.text.trim();
              if (text.isEmpty) return;
              Navigator.pop(context);
              widget.onSubmit(text, _bg);
            },
          ),
        ],
      ),
    );
  }
}
