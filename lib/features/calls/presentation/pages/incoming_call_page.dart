import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/features/calls/domain/entities/call_entry.dart';
import 'package:namma_chat/features/calls/presentation/bloc/calls_bloc.dart';

class IncomingCallPage extends StatelessWidget {
  const IncomingCallPage({
    super.key,
    this.contactId,
    required this.name,
    required this.isVideo,
  });

  final String? contactId;
  final String name;
  final bool isVideo;

  void _decline(BuildContext context) {
    HapticFeedback.lightImpact();
    context.read<CallsBloc>().add(CallAdded(CallEntry(
          id: 'call_${DateTime.now().millisecondsSinceEpoch}',
          contactId: contactId,
          name: name,
          isVideo: isVideo,
          direction: CallDirection.missed,
          time: DateTime.now(),
        )));
    context.pop();
  }

  void _accept(BuildContext context) {
    HapticFeedback.mediumImpact();
    final uri = Uri(
      path: '/call',
      queryParameters: {
        if (contactId != null) 'contactId': contactId,
        'name': name,
        'video': isVideo ? '1' : '0',
        'incoming': '1',
      },
    );
    context.pushReplacement(uri.toString());
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.ink,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
            child: Column(
              children: [
                const Spacer(),
                AppAvatar(name: name, size: 116),
                const SizedBox(height: 24),
                Text(
                  name,
                  style: const TextStyle(
                    color: AppColors.cream,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isVideo
                      ? 'Namma Chat video call'
                      : 'Namma Chat audio call',
                  style: TextStyle(
                    color: AppColors.cream.withValues(alpha: 0.7),
                    fontSize: 15,
                  ),
                ),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _ActionCircle(
                      icon: Icons.call_end_rounded,
                      label: 'Decline',
                      color: AppColors.error,
                      onTap: () => _decline(context),
                    ),
                    _ActionCircle(
                      icon: isVideo ? Icons.videocam_rounded : Icons.call_rounded,
                      label: 'Accept',
                      color: AppColors.online,
                      onTap: () => _accept(context),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionCircle extends StatelessWidget {
  const _ActionCircle({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: 30),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.cream,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
