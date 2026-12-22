import 'package:namma_chat/features/chat/domain/entities/conversation_entity.dart';
import 'package:namma_chat/features/chat/domain/entities/group_member.dart';

class ConversationModel extends ConversationEntity {
  const ConversationModel({
    required super.id,
    required super.name,
    required super.lastMessage,
    required super.lastMessageTime,
    super.contactId,
    super.unreadCount,
    super.isOnline,
    super.isPinned,
    super.isArchived,
    super.isMuted,
    super.isBlocked,
    super.isGroup,
    super.description,
    super.photoPath,
    super.members,
    super.hasLeft,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> json) => ConversationModel(
        id: json['id'] as String,
        contactId: json['contactId'] as String?,
        name: json['name'] as String,
        lastMessage: json['lastMessage'] as String,
        lastMessageTime: DateTime.parse(json['lastMessageTime'] as String).toLocal(),
        unreadCount: (json['unreadCount'] as int?) ?? 0,
        isOnline: (json['isOnline'] as bool?) ?? false,
        isPinned: (json['isPinned'] as bool?) ?? false,
        isArchived: (json['isArchived'] as bool?) ?? false,
        isMuted: (json['isMuted'] as bool?) ?? false,
        isBlocked: (json['isBlocked'] as bool?) ?? false,
        isGroup: (json['isGroup'] as bool?) ?? false,
        description: (json['description'] as String?) ?? '',
        photoPath: json['photoPath'] as String?,
        hasLeft: (json['hasLeft'] as bool?) ?? false,
        members: [
          for (final m in (json['members'] as List?) ?? const [])
            GroupMember(
              id: (m as Map)['id'] as String,
              name: m['name'] as String,
              isAdmin: (m['isAdmin'] as bool?) ?? false,
            ),
        ],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'contactId': contactId,
        'name': name,
        'lastMessage': lastMessage,
        'lastMessageTime': lastMessageTime.toUtc().toIso8601String(),
        'unreadCount': unreadCount,
        'isOnline': isOnline,
        'isPinned': isPinned,
        'isArchived': isArchived,
        'isMuted': isMuted,
        'isBlocked': isBlocked,
        'isGroup': isGroup,
        'description': description,
        'photoPath': photoPath,
        'hasLeft': hasLeft,
        'members': [
          for (final m in members) {'id': m.id, 'name': m.name, 'isAdmin': m.isAdmin},
        ],
      };

  ConversationModel copyWith({
    String? name,
    String? lastMessage,
    DateTime? lastMessageTime,
    int? unreadCount,
    bool? isPinned,
    bool? isArchived,
    bool? isMuted,
    bool? isBlocked,
    String? description,
    String? photoPath,
    bool clearPhoto = false,
    List<GroupMember>? members,
    bool? hasLeft,
  }) =>
      ConversationModel(
        id: id,
        contactId: contactId,
        name: name ?? this.name,
        lastMessage: lastMessage ?? this.lastMessage,
        lastMessageTime: lastMessageTime ?? this.lastMessageTime,
        unreadCount: unreadCount ?? this.unreadCount,
        isOnline: isOnline,
        isPinned: isPinned ?? this.isPinned,
        isArchived: isArchived ?? this.isArchived,
        isMuted: isMuted ?? this.isMuted,
        isBlocked: isBlocked ?? this.isBlocked,
        isGroup: isGroup,
        description: description ?? this.description,
        photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
        members: members ?? this.members,
        hasLeft: hasLeft ?? this.hasLeft,
      );
}
