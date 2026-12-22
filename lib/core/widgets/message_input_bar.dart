import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';

class MessageInputBar extends StatefulWidget {
  const MessageInputBar({
    super.key,
    required this.onSend,
    this.hint = 'Message...',
    this.controller,
    this.focusNode,
    this.banner,
    this.isEditing = false,
    this.onAttach,
    this.onMic,
    this.extraTrailing,
  });

  final ValueChanged<String> onSend;
  final String hint;

  /// Pass your own controller if the page needs to fill the text (edit message).
  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// Small bar above the text field (reply preview / edit notice).
  final Widget? banner;
  final bool isEditing;

  /// Paperclip button (hidden when null).
  final VoidCallback? onAttach;

  /// Microphone button (hidden when null or editing).
  final VoidCallback? onMic;

  /// Optional extra widget inside the input pill (e.g., AI sparkle button).
  final Widget? extraTrailing;

  @override
  State<MessageInputBar> createState() => _MessageInputBarState();
}

class _MessageInputBarState extends State<MessageInputBar> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();
  bool get _ownsController => widget.controller == null;

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onSend(text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.banner != null) widget.banner!,
          Container(
            margin: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: isDark ? palette.surfaceAlt : AppColors.creamDark,
              borderRadius: BorderRadius.circular(32),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (widget.onMic != null && !widget.isEditing)
                  IconButton.filled(
                    tooltip: 'Record voice message',
                    onPressed: widget.onMic,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.lavenderLight,
                      foregroundColor: AppColors.lavenderDark,
                      fixedSize: const Size(42, 42),
                    ),
                    icon: const Icon(Icons.mic_rounded, size: 20),
                  ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: widget.focusNode,
                    minLines: 1,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      filled: false,
                      hintText: widget.hint,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                    ),
                  ),
                ),
                if (widget.extraTrailing != null) widget.extraTrailing!,
                if (widget.onAttach != null && !widget.isEditing)
                  IconButton(
                    tooltip: 'Attach',
                    onPressed: widget.onAttach,
                    icon: Icon(
                      Icons.attach_file_rounded,
                      color: palette.textSecondary,
                    ),
                  ),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _controller,
                  builder: (context, value, _) {
                    final enabled = value.text.trim().isNotEmpty;
                    return IconButton.filled(
                      onPressed: enabled ? _send : null,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.lavender,
                        foregroundColor: AppColors.ink,
                        disabledBackgroundColor: AppColors.lavenderLight,
                        disabledForegroundColor:
                            AppColors.ink.withValues(alpha: 0.45),
                        fixedSize: const Size(42, 42),
                      ),
                      icon: Icon(
                        widget.isEditing
                            ? Icons.check_rounded
                            : Icons.send_rounded,
                        size: 20,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
