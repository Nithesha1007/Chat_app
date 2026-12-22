import 'package:equatable/equatable.dart';
import 'package:namma_chat/features/chat/domain/entities/group_member.dart';

class ConversationEntity extends Equatable {
  const ConversationEntity({
    required this.id,
    required this.name,
    required this.lastMessage,
    required this.lastMessageTime,
    this.contactId,
    this.unreadCount = 0,
    this.isOnline = false,
    this.isPinned = false,
    this.isArchived = false,
    this.isMuted = false,
    this.isBlocked = false,
    this.isGroup = false,
    this.description = '',
    this.photoPath,
    this.members = const [],
    this.hasLeft = false,
  });

  final String id;
  final String? contactId; // null for groups
  final String name;
  final String lastMessage;
  final DateTime lastMessageTime;
  final int unreadCount;
  final bool isOnline;
  final bool isPinned;
  final bool isArchived;
  final bool isMuted;
  final bool isBlocked;

  // group only
  final bool isGroup;
  final String description;
  final String? photoPath;
  final List<GroupMember> members; // includes "me" while I am in the group
  final bool hasLeft;

  bool get iAmAdmin => members.any((m) => m.isMe && m.isAdmin);
  List<GroupMember> get otherMembers => members.where((m) => !m.isMe).toList();

  /// "You, Priya, Arun Kumar"
  String get memberSummary =>
      members.map((m) => m.isMe ? 'You' : m.name).join(', ');

  @override
  List<Object?> get props => [
        id,
        contactId,
        name,
        lastMessage,
        lastMessageTime,
        unreadCount,
        isOnline,
        isPinned,
        isArchived,
        isMuted,
        isBlocked,
        isGroup,
        description,
        photoPath,
        members,
        hasLeft,
      ];
}
