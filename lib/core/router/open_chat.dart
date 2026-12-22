import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/router/app_router.dart';
import 'package:namma_chat/features/chat/presentation/cubit/selected_chat_cubit.dart';

bool isTwoPane(BuildContext context) => MediaQuery.sizeOf(context).width >= 840;

void openChat(
  BuildContext context,
  String id, {
  String? messageId,
  bool replace = false,
}) {
  if (isTwoPane(context)) {
    context.read<SelectedChatCubit>().select(id, messageId: messageId);
    if (replace || GoRouter.of(context).canPop()) {
      context.go(AppRoutes.home);
    }
    return;
  }
  final route = messageId == null ? '/chat/$id' : '/chat/$id?msg=$messageId';
  if (replace) {
    context.pushReplacement(route);
  } else {
    context.push(route);
  }
}
