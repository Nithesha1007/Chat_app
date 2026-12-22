import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/utils/validators.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/app_text_field.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/features/auth/presentation/cubit/change_password_cubit.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<ChangePasswordCubit>().submit(
          currentPassword: _current.text,
          newPassword: _next.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ChangePasswordCubit, ChangePasswordState>(
      listener: (context, state) {
        if (state.status == ChangePasswordStatus.failure && state.message != null) {
          AppSnackBar.show(context, state.message!, isError: true);
        } else if (state.status == ChangePasswordStatus.success) {
          AppSnackBar.show(context, 'Password changed');
          context.pop();
        }
      },
      child: DarkHeaderScaffold(
        title: 'Change password',
        showBack: true,
        body: ResponsiveCenter(
          maxWidth: 520,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  AppTextField(
                    controller: _current,
                    label: 'Current password',
                    icon: Icons.lock_outline_rounded,
                    isPassword: true,
                    validator: Validators.password,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _next,
                    label: 'New password',
                    icon: Icons.lock_reset_rounded,
                    isPassword: true,
                    validator: (v) {
                      final base = Validators.password(v);
                      if (base != null) return base;
                      if (v == _current.text) {
                        return 'New password must differ from current password';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _confirm,
                    label: 'Confirm new password',
                    icon: Icons.lock_outline_rounded,
                    isPassword: true,
                    textInputAction: TextInputAction.done,
                    validator: Validators.confirmPassword(() => _next.text),
                    onSubmitted: _submit,
                  ),
                  const SizedBox(height: 28),
                  BlocBuilder<ChangePasswordCubit, ChangePasswordState>(
                    builder: (context, state) => AppButton(
                      label: 'Update password',
                      isLoading: state.status == ChangePasswordStatus.loading,
                      onPressed: _submit,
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
