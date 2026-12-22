import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/image_storage.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/features/settings/presentation/cubit/app_lock_cubit.dart';
import 'package:namma_chat/injection_container.dart';

/// Camera / gallery sheet -> saved photo path (null = cancelled).
Future<String?> pickGroupPhoto(BuildContext context) async {
  if (!ImageStorage.isSupported) {
    AppSnackBar.show(context, 'Photo upload works on the mobile app');
    return null;
  }
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Take a photo'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose from gallery'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
  if (source == null) return null;
  try {
    sl<AppLockCubit>().ignoreNextResume();
    return await ImageStorage.pick(source);
  } catch (_) {
    if (context.mounted) {
      AppSnackBar.show(context, 'Could not open the photo', isError: true);
    }
    return null;
  }
}
