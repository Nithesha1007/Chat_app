import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/features/contacts/domain/entities/contact_entity.dart';

class ContactTile extends StatelessWidget {
  const ContactTile({
    super.key,
    required this.contact,
    required this.onTap,
    this.isBlocked = false,
  });

  final ContactEntity contact;
  final VoidCallback onTap;
  final bool isBlocked;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: AppAvatar(name: contact.name, size: 46, isOnline: contact.isOnline),
      title: Text(contact.name, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      subtitle: Text(
        contact.about,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: text.bodyMedium?.copyWith(color: context.palette.textSecondary),
      ),
      trailing: isBlocked
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Blocked',
                style: text.labelSmall?.copyWith(
                  color: AppColors.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          : null,
    );
  }
}
