import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/app_text_field.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/features/chat/domain/entities/conversation_entity.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_list_bloc.dart';
import 'package:namma_chat/features/secret/presentation/cubit/secret_setup_cubit.dart';
import 'package:namma_chat/features/settings/presentation/cubit/app_lock_cubit.dart';
import 'package:namma_chat/features/settings/presentation/cubit/settings_cubit.dart';

class SecretSpaceSetupPage extends StatefulWidget {
  const SecretSpaceSetupPage({super.key});

  @override
  State<SecretSpaceSetupPage> createState() => _SecretSpaceSetupPageState();
}

class _SecretSpaceSetupPageState extends State<SecretSpaceSetupPage> {
  bool _authorized = false;

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final appLockEnabled = context.read<SettingsCubit>().state.appLockEnabled;
    if (!appLockEnabled) {
      setState(() => _authorized = true);
      return;
    }
    final ok = await context.read<AppLockCubit>().authenticate(
          reason: 'Verify your identity to manage Secret space',
        );
    if (!mounted) return;
    if (ok) {
      setState(() => _authorized = true);
    } else {
      context.pop();
    }
  }

  String? _validateWord(String? v) {
    if (v == null || v.isEmpty) return 'Enter a code word';
    if (v.contains(RegExp(r'\s'))) return 'No spaces allowed';
    if (v.length < 4 || v.length > 32) return 'Use 4 to 32 characters';
    return null;
  }

  Future<void> _openSetSheet(ConversationEntity chat) async {
    final cubit = context.read<SecretSetupCubit>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.palette.surface,
      builder: (ctx) => _SetWordSheet(
        chatName: chat.name,
        validateWord: _validateWord,
        onSave: (word) async {
          final ok = await cubit.setWord(chat.id, word);
          if (ok && ctx.mounted) Navigator.pop(ctx);
          if (ok && mounted) {
            AppSnackBar.show(context, 'Secret space set for ${chat.name}');
          }
        },
      ),
    );
  }

  Future<void> _openManageSheet(ConversationEntity chat) async {
    await showModalBottomSheet<void>(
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
              Text(
                chat.name,
                style: Theme.of(ctx)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.password_rounded,
                    color: AppColors.lavenderDark),
                title: const Text('Change code word',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(ctx);
                  _openChangeSheet(chat);
                },
              ),
              ListTile(
                leading: Icon(Icons.delete_outline_rounded,
                    color: context.palette.danger),
                title: Text(
                  'Remove secret space',
                  style: TextStyle(
                    color: context.palette.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _confirmRemove(chat);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openChangeSheet(ConversationEntity chat) async {
    final cubit = context.read<SecretSetupCubit>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.palette.surface,
      builder: (ctx) => _ChangeWordSheet(
        chatName: chat.name,
        validateWord: _validateWord,
        onSave: (oldWord, newWord) async {
          final ok = await cubit.changeWord(
            chatId: chat.id,
            oldWord: oldWord,
            newWord: newWord,
          );
          if (ok && ctx.mounted) Navigator.pop(ctx);
          if (ok && mounted) {
            AppSnackBar.show(context, 'Code word updated');
          }
        },
      ),
    );
  }

  Future<void> _confirmRemove(ConversationEntity chat) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove secret space for ${chat.name}?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
                'All secret messages in this chat will be permanently deleted. Type RESET to confirm.'),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'Type RESET'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim() == 'RESET'),
            child: Text('Remove',
                style: TextStyle(color: context.palette.danger)),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (ok == true && mounted) {
      await context.read<SecretSetupCubit>().remove(chat.id);
      if (mounted) AppSnackBar.show(context, 'Secret space removed');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = Theme.of(context).textTheme;

    return DarkHeaderScaffold(
      title: 'Secret space',
      showBack: true,
      body: BlocListener<SecretSetupCubit, SecretSetupState>(
        listenWhen: (p, c) =>
            c.errorMessage != null && p.errorMessage != c.errorMessage,
        listener: (context, s) =>
            AppSnackBar.show(context, s.errorMessage!, isError: true),
        child: !_authorized
            ? const Center(child: CircularProgressIndicator.adaptive())
            : ResponsiveCenter(
                maxWidth: 640,
                child: BlocBuilder<SecretSetupCubit, SecretSetupState>(
                  builder: (context, setupState) {
                    if (setupState.loading) {
                      return const Center(
                          child: CircularProgressIndicator.adaptive());
                    }
                    final chats = context
                        .watch<ChatListBloc>()
                        .state
                        .conversations
                        .where((c) => !c.isGroup)
                        .toList();

                    return ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: palette.surfaceAlt.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.lock_outline_rounded,
                                  color: AppColors.lavenderDark),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Agree on a code word with your friend. Both of you set the SAME word on your own phones. We never send or save the word. If you forget it, the secret messages cannot be recovered.',
                                  style: text.bodyMedium?.copyWith(height: 1.4),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (chats.isEmpty)
                          const EmptyState(
                            icon: Icons.chat_bubble_outline_rounded,
                            title: 'No 1-1 chats yet',
                            message: 'Start a chat first to set a secret space.',
                          )
                        else
                          for (final c in chats) ...[
                            Builder(
                              builder: (_) {
                                final isSet =
                                    setupState.setupChatIds.contains(c.id);
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  decoration: BoxDecoration(
                                    color: palette.surface,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color:
                                          palette.border.withValues(alpha: 0.4),
                                    ),
                                  ),
                                  child: ListTile(
                                    leading: AppAvatar(name: c.name, size: 44),
                                    title: Text(c.name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700)),
                                    trailing: Chip(
                                      label: Text(isSet ? 'Set' : 'Not set'),
                                      backgroundColor: isSet
                                          ? AppColors.lavenderLight
                                          : palette.surfaceAlt,
                                      side: BorderSide.none,
                                    ),
                                    onTap: () => isSet
                                        ? _openManageSheet(c)
                                        : _openSetSheet(c),
                                  ),
                                );
                              },
                            ),
                          ],
                      ],
                    );
                  },
                ),
              ),
      ),
    );
  }
}

class _SetWordSheet extends StatefulWidget {
  const _SetWordSheet({
    required this.chatName,
    required this.validateWord,
    required this.onSave,
  });

  final String chatName;
  final String? Function(String?) validateWord;
  final Future<void> Function(String word) onSave;

  @override
  State<_SetWordSheet> createState() => _SetWordSheetState();
}

class _SetWordSheetState extends State<_SetWordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _word = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _word.dispose();
    _confirm.dispose();
    super.dispose();
  }

  double get _strength {
    final len = _word.text.length;
    if (len < 4) return 0.15;
    if (len < 8) return 0.5;
    return 1.0;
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
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Set code word for ${widget.chatName}',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _word,
              label: 'Code word',
              icon: Icons.lock_outline_rounded,
              isPassword: true,
              validator: widget.validateWord,
            ),
            const SizedBox(height: 8),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _word,
              builder: (_, __, ___) => LinearProgressIndicator(
                value: _strength,
                minHeight: 5,
                borderRadius: BorderRadius.circular(4),
                color: AppColors.lavenderDark,
                backgroundColor: AppColors.lavenderLight,
              ),
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _confirm,
              label: 'Confirm code word',
              icon: Icons.lock_reset_rounded,
              isPassword: true,
              textInputAction: TextInputAction.done,
              validator: (v) =>
                  v != _word.text ? 'Code words do not match' : null,
            ),
            const SizedBox(height: 18),
            AppButton(
              label: 'Save code word',
              isLoading: _saving,
              onPressed: () async {
                if (!_formKey.currentState!.validate()) return;
                setState(() => _saving = true);
                await widget.onSave(_word.text);
                if (mounted) setState(() => _saving = false);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ChangeWordSheet extends StatefulWidget {
  const _ChangeWordSheet({
    required this.chatName,
    required this.validateWord,
    required this.onSave,
  });

  final String chatName;
  final String? Function(String?) validateWord;
  final Future<void> Function(String oldWord, String newWord) onSave;

  @override
  State<_ChangeWordSheet> createState() => _ChangeWordSheetState();
}

class _ChangeWordSheetState extends State<_ChangeWordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _old = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _old.dispose();
    _next.dispose();
    _confirm.dispose();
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
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Change code word (${widget.chatName})',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _old,
              label: 'Current code word',
              icon: Icons.lock_outline_rounded,
              isPassword: true,
              validator: widget.validateWord,
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _next,
              label: 'New code word',
              icon: Icons.lock_reset_rounded,
              isPassword: true,
              validator: widget.validateWord,
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _confirm,
              label: 'Confirm new code word',
              icon: Icons.lock_reset_rounded,
              isPassword: true,
              textInputAction: TextInputAction.done,
              validator: (v) =>
                  v != _next.text ? 'Code words do not match' : null,
            ),
            const SizedBox(height: 18),
            AppButton(
              label: 'Update code word',
              isLoading: _saving,
              onPressed: () async {
                if (!_formKey.currentState!.validate()) return;
                setState(() => _saving = true);
                await widget.onSave(_old.text, _next.text);
                if (mounted) setState(() => _saving = false);
              },
            ),
          ],
        ),
      ),
    );
  }
}
