import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:namma_chat/core/utils/media_storage.dart';
import 'package:namma_chat/features/chat/domain/entities/attachment_data.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/chat/presentation/widgets/attach_sheet.dart';
import 'package:namma_chat/features/settings/presentation/cubit/app_lock_cubit.dart';
import 'package:namma_chat/injection_container.dart';

/// Opens the camera / gallery / file picker, copies the result into the
/// app's media folder and returns it ready to send. null = user cancelled.
class AttachmentPicker {
  AttachmentPicker._();

  static Future<AttachmentData?> pick(AttachKind kind) {
    sl<AppLockCubit>().ignoreNextResume();
    switch (kind) {
      case AttachKind.cameraPhoto:
        return _image(ImageSource.camera);
      case AttachKind.galleryPhoto:
        return _image(ImageSource.gallery);
      case AttachKind.cameraVideo:
        return _video(ImageSource.camera);
      case AttachKind.galleryVideo:
        return _video(ImageSource.gallery);
      case AttachKind.document:
        return _document();
      case AttachKind.canvas:
      case AttachKind.poll:
      case AttachKind.doodle:
      case AttachKind.puzzle:
        return Future.value();
    }
  }

  static Future<AttachmentData?> _image(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked == null) return null;
    final saved = await MediaStorage.saveCopy(picked.path);
    return AttachmentData(
      type: MessageType.image,
      path: saved,
      fileName: picked.name,
      fileSize: await File(saved).length(),
    );
  }

  static Future<AttachmentData?> _video(ImageSource source) async {
    final picked = await ImagePicker().pickVideo(
      source: source,
      maxDuration: const Duration(minutes: 3),
    );
    if (picked == null) return null;
    final saved = await MediaStorage.saveCopy(picked.path);
    return AttachmentData(
      type: MessageType.video,
      path: saved,
      fileName: picked.name,
      fileSize: await File(saved).length(),
    );
  }

  static Future<AttachmentData?> _document() async {
    final file = await FilePicker.pickFile();
    if (file == null || file.path == null) return null;
    final saved = await MediaStorage.saveCopy(file.path!);
    return AttachmentData(
      type: MessageType.document,
      path: saved,
      fileName: file.name,
      fileSize: await File(saved).length(),
    );
  }
}
