import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  static const _faqs = [
    (
      'How do I start a new chat?',
      'Go to the Chats tab and tap the pencil button, then pick a contact. You can also open a contact and tap "Send message".'
    ),
    (
      'How do I pin or archive a chat?',
      'Long press any chat in the Chats list. You will see Pin, Archive, Mark as read and Delete.'
    ),
    (
      'How do I change my photo or name?',
      'Open the Profile tab and tap Edit profile.'
    ),
    (
      'Where are my messages stored?',
      'Right now everything is stored on this device. Cloud sync arrives in Phase 2.'
    ),
    (
      'How do I copy a message?',
      'Long press the message bubble inside a chat.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return DarkHeaderScaffold(
      title: 'Help & support',
      showBack: true,
      body: ResponsiveCenter(
        maxWidth: 560,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Frequently asked questions',
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            for (final faq in _faqs)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: palette.border.withValues(alpha: 0.45)),
                ),
                child: Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    title: Text(faq.$1, style: const TextStyle(fontWeight: FontWeight.w600)),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(faq.$2, style: text.bodyMedium?.copyWith(color: palette.textSecondary)),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Center(
              child: Column(
                children: [
                  Text('Need more help?', style: text.titleSmall),
                  const SizedBox(height: 4),
                  Text('support@nammachat.app',
                      style: text.bodyMedium?.copyWith(color: AppColors.lavenderDark)),
                  const SizedBox(height: 18),
                  Text('Namma Chat  v0.1.0 (Phase 1)',
                      style: text.bodySmall?.copyWith(color: palette.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
