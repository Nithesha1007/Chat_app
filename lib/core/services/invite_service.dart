import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/features/settings/presentation/cubit/app_lock_cubit.dart';
import 'package:namma_chat/injection_container.dart';
import 'package:share_plus/share_plus.dart';

class InviteService {
  InviteService._();

  static const String appLink = 'https://nammachat.app';
  static const String message =
      'Join me on Namma Chat! Chat, share and use AI together. Download: $appLink';

  static Future<void> shareInvite(BuildContext context) async {
    if (kIsWeb) {
      await _copyFallback(context);
      return;
    }
    try {
      sl<AppLockCubit>().ignoreNextResume();
      await SharePlus.instance.share(ShareParams(text: message));
    } catch (_) {
      if (context.mounted) {
        await _copyFallback(context);
      }
    }
  }

  static Future<void> _copyFallback(BuildContext context) async {
    await Clipboard.setData(const ClipboardData(text: message));
    if (context.mounted) {
      AppSnackBar.show(context, 'Invite link copied to clipboard');
    }
  }
}
