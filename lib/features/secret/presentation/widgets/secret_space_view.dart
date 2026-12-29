import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/utils/date_formatter.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/features/secret/presentation/bloc/secret_space_bloc.dart';

class SecretSpaceView extends StatefulWidget {
  const SecretSpaceView({super.key});

  @override
  State<SecretSpaceView> createState() => _SecretSpaceViewState();
}

class _SecretSpaceViewState extends State<SecretSpaceView>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  static const _channel = MethodChannel('namma_chat/screen_security');
  final _input = TextEditingController();
  late final AnimationController _anim;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HapticFeedback.mediumImpact();
    _setSecure(true);
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scale = Tween<double>(begin: 0.96, end: 1.0).animate(
      CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic),
    );
    _anim.forward();
  }

  Future<void> _setSecure(bool enable) async {
    try {
      await _channel.invokeMethod<void>('setSecure', {'enable': enable});
    } catch (_) {
      // Ignored on platforms without FLAG_SECURE.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && mounted) {
      context.read<SecretSpaceBloc>().add(const SecretLocked());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _setSecure(false);
    _anim.dispose();
    _input.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    context.read<SecretSpaceBloc>().add(SecretMessageSent(text));
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<SecretSpaceBloc>();

    return FadeTransition(
      opacity: _anim,
      child: ScaleTransition(
        scale: _scale,
        child: Listener(
          onPointerDown: (_) => bloc.add(const SecretInteraction()),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.ink,
              gradient: RadialGradient(
                center: Alignment.topCenter,
                radius: 1.2,
                colors: [
                  AppColors.lavender.withValues(alpha: 0.16),
                  AppColors.ink,
                ],
              ),
            ),
            child: BlocBuilder<SecretSpaceBloc, SecretSpaceState>(
              builder: (context, state) => Column(
                children: [
                  // Top bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
                    child: Row(
                      children: [
                        const Icon(Icons.lock_rounded,
                            color: AppColors.lavender, size: 20),
                        const SizedBox(width: 8),
                        const Text(
                          'Secret space',
                          style: TextStyle(
                            color: AppColors.cream,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        if (state.messages.isNotEmpty)
                          IconButton(
                            tooltip: 'Clear secret messages',
                            icon: Icon(
                              Icons.delete_sweep_outlined,
                              color: AppColors.cream.withValues(alpha: 0.7),
                              size: 20,
                            ),
                            onPressed: () => bloc.add(const SecretCleared()),
                          ),
                        SizedBox(
                          width: 30,
                          height: 30,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircularProgressIndicator(
                                value: state.secondsLeft / 60.0,
                                strokeWidth: 2.5,
                                color: AppColors.lavender,
                                backgroundColor:
                                    AppColors.cream.withValues(alpha: 0.15),
                              ),
                              Text(
                                '${state.secondsLeft}',
                                style: const TextStyle(
                                  color: AppColors.cream,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonal(
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                AppColors.cream.withValues(alpha: 0.14),
                            foregroundColor: AppColors.cream,
                            minimumSize: const Size(0, 34),
                            padding:
                                const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          onPressed: () => bloc.add(const SecretLocked()),
                          child: const Text('Lock'),
                        ),
                      ],
                    ),
                  ),
                  Divider(color: AppColors.cream.withValues(alpha: 0.1)),

                  // Messages
                  Expanded(
                    child: state.messages.isEmpty
                        ? const EmptyState(
                            icon: Icons.lock_outline_rounded,
                            title: 'Nothing here yet',
                            message:
                                'Messages sent here are encrypted with your code word.',
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            itemCount: state.messages.length +
                                (state.isPartnerTyping ? 1 : 0),
                            itemBuilder: (context, i) {
                              if (i == state.messages.length) {
                                return Align(
                                  alignment: Alignment.centerLeft,
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      'typing...',
                                      style: TextStyle(
                                        color: AppColors.lavender
                                            .withValues(alpha: 0.85),
                                        fontSize: 12.5,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ),
                                );
                              }
                              final m = state.messages[i];
                              return Align(
                                alignment: m.isMe
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                                child: GestureDetector(
                                  onLongPress: () =>
                                      bloc.add(SecretMessageDeleted(m.id)),
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 10),
                                    constraints: BoxConstraints(
                                      maxWidth:
                                          MediaQuery.sizeOf(context).width *
                                              0.74,
                                    ),
                                    decoration: BoxDecoration(
                                      color: m.isMe
                                          ? AppColors.lavenderDark
                                          : AppColors.cream
                                              .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.only(
                                        topLeft: const Radius.circular(20),
                                        topRight: const Radius.circular(20),
                                        bottomLeft:
                                            Radius.circular(m.isMe ? 20 : 6),
                                        bottomRight:
                                            Radius.circular(m.isMe ? 6 : 20),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          m.text,
                                          style: const TextStyle(
                                            color: AppColors.cream,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          DateFormatter.clock(m.time),
                                          style: TextStyle(
                                            color: AppColors.cream
                                                .withValues(alpha: 0.6),
                                            fontSize: 10.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),

                  // Input
                  SafeArea(
                    top: false,
                    child: Container(
                      margin: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.cream.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(32),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _input,
                              style: const TextStyle(color: AppColors.cream),
                              cursorColor: AppColors.lavender,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _send(),
                              decoration: InputDecoration(
                                filled: false,
                                hintText: 'Type a secret...',
                                hintStyle: TextStyle(
                                  color:
                                      AppColors.cream.withValues(alpha: 0.55),
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 10),
                              ),
                            ),
                          ),
                          IconButton.filled(
                            onPressed: _send,
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.lavender,
                              foregroundColor: AppColors.ink,
                              fixedSize: const Size(40, 40),
                            ),
                            icon: const Icon(Icons.send_rounded, size: 18),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
