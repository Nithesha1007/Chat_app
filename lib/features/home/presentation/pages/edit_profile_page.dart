import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/image_storage.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/utils/validators.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/app_text_field.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/features/auth/presentation/bloc/auth_bloc.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _username;
  late final TextEditingController _bio;
  late final TextEditingController _phone;
  String? _photoPath;

  @override
  void initState() {
    super.initState();
    final state = context.read<AuthBloc>().state;
    final user = state is AuthAuthenticated ? state.user : null;
    _name = TextEditingController(text: user?.name ?? '');
    _username = TextEditingController(text: user?.username ?? '');
    _bio = TextEditingController(text: user?.bio ?? '');
    _phone = TextEditingController(text: user?.phone ?? '');
    _photoPath = user?.photoPath;
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _bio.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _choosePhoto() async {
    if (!ImageStorage.isSupported) {
      AppSnackBar.show(context, 'Photo upload works on the mobile app');
      return;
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
            if (_photoPath != null)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                title: const Text('Remove photo', style: TextStyle(color: AppColors.error)),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _photoPath = null);
                },
              ),
          ],
        ),
      ),
    );
    if (source == null) return;

    try {
      final path = await ImageStorage.pick(source);
      if (path != null && mounted) setState(() => _photoPath = path);
    } catch (_) {
      if (mounted) AppSnackBar.show(context, 'Could not open the photo', isError: true);
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<AuthBloc>().add(AuthProfileUpdated(
          name: _name.text.trim(),
          username: _username.text.trim(),
          bio: _bio.text.trim(),
          phone: _phone.text.trim(),
          photoPath: _photoPath,
        ));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (p, c) =>
          (p is AuthAuthenticated && c is AuthAuthenticated && p.user != c.user) ||
          c is AuthError,
      listener: (context, state) {
        if (state is AuthError) {
          AppSnackBar.show(context, state.message, isError: true);
        } else {
          AppSnackBar.show(context, 'Profile updated');
          context.pop();
        }
      },
      child: DarkHeaderScaffold(
        title: 'Edit profile',
        showBack: true,
        body: ResponsiveCenter(
          maxWidth: 520,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _choosePhoto,
                    child: Stack(
                      children: [
                        AppAvatar(
                          name: _name.text.isEmpty ? 'N' : _name.text,
                          size: 112,
                          imagePath: _photoPath,
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.lavenderDark,
                              shape: BoxShape.circle,
                              border: Border.all(color: context.palette.background, width: 3),
                            ),
                            child: const Icon(Icons.camera_alt_rounded,
                                size: 18, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  AppTextField(
                    controller: _name,
                    label: 'Full name',
                    icon: Icons.person_outline_rounded,
                    validator: Validators.name,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _username,
                    label: 'Username',
                    prefixText: '@',
                    hint: 'namma_user',
                    icon: Icons.alternate_email_rounded,
                    validator: Validators.username,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _bio,
                    label: 'About',
                    hint: 'Hey there! I am using Namma Chat',
                    icon: Icons.info_outline_rounded,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _phone,
                    label: 'Phone number',
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    validator: Validators.phoneOptional,
                    textInputAction: TextInputAction.done,
                    onSubmitted: _save,
                  ),
                  const SizedBox(height: 28),
                  AppButton(label: 'Save changes', onPressed: _save),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
