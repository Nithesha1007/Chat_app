import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:namma_chat/features/chat/data/models/conversation_model.dart';
import 'package:namma_chat/features/chat/data/models/message_model.dart';
import 'package:namma_chat/features/chat/domain/entities/attachment_data.dart';
import 'package:namma_chat/features/chat/domain/entities/group_member.dart';
import 'package:namma_chat/features/chat/domain/entities/media_item.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/chat/domain/entities/message_search_result.dart';
import 'package:namma_chat/features/chat/domain/entities/starred_message.dart';
import 'package:namma_chat/features/puzzles/domain/entities/puzzle_entities.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Phase 1: chats and messages live on the device (SharedPreferences).
/// Phase 2: write a Firestore version of this same interface and swap it
/// in injection_container.dart - nothing above the data layer changes.
abstract class ChatDataSource {
  Future<List<ConversationModel>> getConversations();
  Future<List<MessageModel>> getMessages(String conversationId);
  Future<MessageModel> sendMessage({
    required String conversationId,
    required String text,
    required bool isMe,
    MessageEntity? replyTo,
    bool isForwarded = false,
    AttachmentData? attachment,
  });
  Future<void> editMessage(String conversationId, String messageId, String text);
  Future<void> deleteMessage(String conversationId, String messageId, bool forEveryone);
  Future<void> toggleReaction(
    String conversationId,
    String messageId,
    String userKey,
    String emoji,
  );
  Future<void> updateStatus(String conversationId, MessageStatus status);
  Future<void> toggleStar(String conversationId, String messageId);
  Future<List<StarredMessage>> getStarredMessages();
  Future<void> toggleMute(String conversationId);
  Future<void> toggleBlock(String conversationId);
  Future<void> clearChat(String conversationId);
  Future<List<MessageSearchResult>> searchMessages(String query);
  Future<ConversationModel> createGroup({
    required String name,
    required String description,
    String? photoPath,
    required List<GroupMember> members,
  });
  Future<void> updateGroupInfo(
    String id, {
    String? name,
    String? description,
    String? photoPath,
    bool clearPhoto = false,
  });
  Future<void> addGroupMembers(String id, List<GroupMember> members);
  Future<void> removeGroupMember(String id, String memberId);
  Future<void> setGroupAdmin(String id, String memberId, bool isAdmin);
  Future<void> leaveGroup(String id);
  Future<void> togglePin(String conversationId);
  Future<void> toggleArchive(String conversationId);
  Future<void> markAsRead(String conversationId);
  Future<void> deleteConversation(String conversationId);
  Future<ConversationModel> startConversation({
    required String contactId,
    required String name,
    required bool isOnline,
  });
  Future<void> renameByContact(String contactId, String name);
  Future<List<MediaItem>> getMediaItems();
  Future<void> deleteMediaFiles(List<String> paths);
  Future<void> clearMediaOfChat(String conversationId);
  Future<void> saveTranscript(
    String conversationId,
    String messageId,
    String transcript,
  );
  Future<void> addVoiceReaction(
    String conversationId,
    String messageId,
    VoiceReaction reaction,
  );
  Future<void> addDoodleReaction(
    String conversationId,
    String messageId,
    DoodleReaction reaction,
  );
  Future<void> votePoll(
    String conversationId,
    String messageId,
    String optionId,
    String userKey,
  );
  Future<void> recordChallengeTap(
    String conversationId,
    String messageId,
    ChallengeEntry entry,
  );
  Future<void> updatePuzzlePayload(
    String conversationId,
    String messageId,
    PuzzlePayload payload,
  );
}

class ChatLocalDataSourceImpl implements ChatDataSource {
  ChatLocalDataSourceImpl(this._prefs);

  final SharedPreferences _prefs;
  static const _conversationsKey = 'chat_conversations_v1';
  static String _messagesKey(String id) => 'chat_messages_v1_$id';

  // ---------- low level read / write ----------

  Future<List<ConversationModel>> _readConversations() async {
    final raw = _prefs.getString(_conversationsKey);
    if (raw == null) return _seed();
    return (jsonDecode(raw) as List)
        .map((e) => ConversationModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .map(_withGroupDefaults)
        .toList();
  }

  /// Sample groups from the first launch have no members saved yet.
  ConversationModel _withGroupDefaults(ConversationModel c) {
    if (!c.isGroup || c.members.isNotEmpty) return c;
    switch (c.id) {
      case '2':
        return c.copyWith(
          description: 'Flutter developers - share tips, code and doubts.',
          members: const [
            GroupMember(id: GroupMember.meId, name: 'You', isAdmin: true),
            GroupMember(id: 'c2', name: 'Priya'),
            GroupMember(id: 'c3', name: 'Arun Kumar'),
            GroupMember(id: 'c4', name: 'Divya'),
            GroupMember(id: 'c5', name: 'Karthik', isAdmin: true),
          ],
        );
      case '5':
        return c.copyWith(
          description: 'Amsol office announcements and updates.',
          members: const [
            GroupMember(id: GroupMember.meId, name: 'You'),
            GroupMember(id: 'c6', name: 'Meena', isAdmin: true),
            GroupMember(id: 'c7', name: 'Ravi'),
            GroupMember(id: 'c8', name: 'Sneha'),
            GroupMember(id: 'c3', name: 'Arun Kumar'),
          ],
        );
      default:
        return c.copyWith(
          members: const [GroupMember(id: GroupMember.meId, name: 'You', isAdmin: true)],
        );
    }
  }

  Future<void> _saveConversations(List<ConversationModel> list) async {
    await _prefs.setString(
      _conversationsKey,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  List<MessageModel> _readMessages(String id) {
    final raw = _prefs.getString(_messagesKey(id));
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => MessageModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> _saveMessages(String id, List<MessageModel> list) async {
    await _prefs.setString(
      _messagesKey(id),
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _update(
    String id,
    ConversationModel Function(ConversationModel) change,
  ) async {
    final all = await _readConversations();
    await _saveConversations([for (final c in all) c.id == id ? change(c) : c]);
  }

  // ---------- interface ----------

  @override
  Future<List<ConversationModel>> getConversations() => _readConversations();

  @override
  Future<List<MessageModel>> getMessages(String conversationId) async {
    await _readConversations(); // makes sure sample data is created
    final list = _readMessages(conversationId)..sort((a, b) => a.time.compareTo(b.time));
    return list;
  }

  /// Runs [change] on the saved messages of one chat, saves, and keeps the
  /// chat list's "last message" correct.
  Future<void> _mutateMessages(
    String conversationId,
    List<MessageModel> Function(List<MessageModel>) change,
  ) async {
    await _saveMessages(conversationId, change(_readMessages(conversationId)));
    await _syncLastMessage(conversationId);
  }

  Future<void> _syncLastMessage(String id) async {
    final msgs = _readMessages(id)..sort((a, b) => a.time.compareTo(b.time));
    if (msgs.isEmpty) {
      await _update(id, (c) => c.copyWith(lastMessage: 'No messages yet'));
      return;
    }
    final last = msgs.last;
    await _update(
      id,
      (c) => c.copyWith(
        lastMessage: last.senderName != null && !last.isMe && !last.isSystem
            ? '${last.senderName}: ${last.previewText}'
            : last.previewText,
        lastMessageTime: last.time,
      ),
    );
  }

  @override
  Future<MessageModel> sendMessage({
    required String conversationId,
    required String text,
    required bool isMe,
    MessageEntity? replyTo,
    bool isForwarded = false,
    AttachmentData? attachment,
  }) async {
    final now = DateTime.now();

    // group chat: the demo "other person" is one of the members
    String? sender;
    if (!isMe) {
      final conv = (await _readConversations()).where((c) => c.id == conversationId).firstOrNull;
      if (conv != null && conv.isGroup) {
        final others = conv.otherMembers;
        if (others.isNotEmpty) {
          sender = others[_readMessages(conversationId).length % others.length].name;
        }
      }
    }

    final message = MessageModel(
      id: now.microsecondsSinceEpoch.toString(),
      conversationId: conversationId,
      text: text,
      time: now,
      isMe: isMe,
      status: isMe ? MessageStatus.sent : MessageStatus.seen,
      type: attachment?.type ?? MessageType.text,
      mediaPath: attachment?.path,
      fileName: attachment?.fileName,
      fileSize: attachment?.fileSize,
      durationMs: attachment?.durationMs,
      senderName: sender,
      replyToId: replyTo?.id,
      replyToText: replyTo?.previewText,
      replyToIsMe: replyTo?.isMe ?? false,
      replyToSender: replyTo?.senderName,
      isForwarded: isForwarded,
      isDoodle: attachment?.isDoodle ?? false,
      poll: attachment?.poll,
      challenge: attachment?.challenge,
      puzzle: attachment?.puzzle,
    );
    await _mutateMessages(conversationId, (list) => [...list, message]);
    return message;
  }

  @override
  Future<void> editMessage(String conversationId, String messageId, String text) =>
      _mutateMessages(
        conversationId,
        (list) => [
          for (final m in list)
            m.id == messageId ? m.copyWith(text: text, isEdited: true) : m,
        ],
      );

  @override
  Future<void> deleteMessage(
    String conversationId,
    String messageId,
    bool forEveryone,
  ) =>
      _mutateMessages(
        conversationId,
        (list) => forEveryone
            // stays in the chat as "This message was deleted"
            ? [
                for (final m in list)
                  m.id == messageId
                      ? m.copyWith(isDeleted: true, text: '', reactions: const {})
                      : m,
              ]
            // removed only from this phone
            : list.where((m) => m.id != messageId).toList(),
      );

  @override
  Future<void> toggleReaction(
    String conversationId,
    String messageId,
    String userKey,
    String emoji,
  ) =>
      _mutateMessages(
        conversationId,
        (list) => [
          for (final m in list)
            if (m.id == messageId)
              _withToggledReaction(m, userKey, emoji)
            else
              m,
        ],
      );

  MessageModel _withToggledReaction(
    MessageModel m,
    String userKey,
    String emoji,
  ) {
    final removed = m.reactions[userKey] == emoji;
    final nextReactions = {...m.reactions};
    if (removed) {
      nextReactions.remove(userKey);
    } else {
      nextReactions[userKey] = emoji;
    }
    final nextLog = m.reactionLog.where((r) => r.user != userKey).toList();
    if (!removed) {
      nextLog.add(
        ReactionLogEntry(user: userKey, emoji: emoji, time: DateTime.now()),
      );
    }
    return m.copyWith(reactions: nextReactions, reactionLog: nextLog);
  }

  @override
  Future<void> updateStatus(String conversationId, MessageStatus status) =>
      _mutateMessages(
        conversationId,
        (list) => [
          for (final m in list)
            m.isMe && m.status.index < status.index ? m.copyWith(status: status) : m,
        ],
      );

  @override
  Future<void> toggleStar(String conversationId, String messageId) => _mutateMessages(
        conversationId,
        (list) => [
          for (final m in list)
            m.id == messageId ? m.copyWith(isStarred: !m.isStarred) : m,
        ],
      );

  @override
  Future<List<StarredMessage>> getStarredMessages() async {
    final conversations = await _readConversations();
    final result = <StarredMessage>[];
    for (final c in conversations) {
      for (final m in _readMessages(c.id)) {
        if (m.isStarred && !m.isDeleted) {
          result.add(StarredMessage(message: m, conversationName: c.name));
        }
      }
    }
    result.sort((a, b) => b.message.time.compareTo(a.message.time));
    return result;
  }

  @override
  Future<void> toggleMute(String id) => _update(id, (c) => c.copyWith(isMuted: !c.isMuted));

  @override
  Future<void> toggleBlock(String id) =>
      _update(id, (c) => c.copyWith(isBlocked: !c.isBlocked));

  @override
  Future<void> clearChat(String id) async {
    await _saveMessages(id, []);
    await _syncLastMessage(id);
    await _update(id, (c) => c.copyWith(unreadCount: 0));
  }

  // ---------- search across all chats ----------

  @override
  Future<List<MessageSearchResult>> searchMessages(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    final results = <MessageSearchResult>[];
    for (final c in await _readConversations()) {
      for (final m in _readMessages(c.id)) {
        if (m.isDeleted || m.isSystem) continue;
        if (m.text.toLowerCase().contains(q) ||
            (m.fileName?.toLowerCase().contains(q) ?? false)) {
          results.add(MessageSearchResult(message: m, conversationName: c.name));
        }
      }
    }
    results.sort((a, b) => b.message.time.compareTo(a.message.time));
    return results.take(50).toList();
  }

  // ---------- groups ----------

  Future<ConversationModel> _byId(String id) async =>
      (await _readConversations()).firstWhere((c) => c.id == id);

  /// Centered event line inside the chat ("You added Priya").
  Future<void> _systemMessage(String conversationId, String text) {
    final now = DateTime.now();
    final message = MessageModel(
      id: 's${now.microsecondsSinceEpoch}',
      conversationId: conversationId,
      text: text,
      time: now,
      isMe: false,
      status: MessageStatus.seen,
      type: MessageType.system,
    );
    return _mutateMessages(conversationId, (list) => [...list, message]);
  }

  @override
  Future<ConversationModel> createGroup({
    required String name,
    required String description,
    String? photoPath,
    required List<GroupMember> members,
  }) async {
    final all = await _readConversations();
    final id = 'g${DateTime.now().millisecondsSinceEpoch}';
    final group = ConversationModel(
      id: id,
      name: name,
      lastMessage: '',
      lastMessageTime: DateTime.now(),
      isGroup: true,
      description: description,
      photoPath: photoPath,
      members: [
        const GroupMember(id: GroupMember.meId, name: 'You', isAdmin: true),
        ...members,
      ],
    );
    await _saveConversations([group, ...all]);
    await _systemMessage(id, 'You created group "$name"');
    return _byId(id);
  }

  @override
  Future<void> updateGroupInfo(
    String id, {
    String? name,
    String? description,
    String? photoPath,
    bool clearPhoto = false,
  }) async {
    final before = await _byId(id);
    await _update(
      id,
      (c) => c.copyWith(
        name: name,
        description: description,
        photoPath: photoPath,
        clearPhoto: clearPhoto,
      ),
    );
    if (name != null && name != before.name) {
      await _systemMessage(id, 'You changed the group name to "$name"');
    } else if (description != null && description != before.description) {
      await _systemMessage(id, 'You updated the group description');
    } else if (photoPath != null || clearPhoto) {
      await _systemMessage(id, 'You changed the group photo');
    }
  }

  @override
  Future<void> addGroupMembers(String id, List<GroupMember> newMembers) async {
    final group = await _byId(id);
    final existing = group.members.map((m) => m.id).toSet();
    final fresh = newMembers.where((m) => !existing.contains(m.id)).toList();
    if (fresh.isEmpty) return;
    await _update(id, (c) => c.copyWith(members: [...c.members, ...fresh]));
    await _systemMessage(id, 'You added ${fresh.map((m) => m.name).join(', ')}');
  }

  @override
  Future<void> removeGroupMember(String id, String memberId) async {
    final group = await _byId(id);
    final member = group.members.where((m) => m.id == memberId).firstOrNull;
    if (member == null) return;
    await _update(
      id,
      (c) => c.copyWith(members: c.members.where((m) => m.id != memberId).toList()),
    );
    await _systemMessage(id, 'You removed ${member.name}');
  }

  @override
  Future<void> setGroupAdmin(String id, String memberId, bool isAdmin) async {
    final group = await _byId(id);
    final member = group.members.where((m) => m.id == memberId).firstOrNull;
    if (member == null) return;
    await _update(
      id,
      (c) => c.copyWith(
        members: [
          for (final m in c.members) m.id == memberId ? m.copyWith(isAdmin: isAdmin) : m,
        ],
      ),
    );
    await _systemMessage(
      id,
      isAdmin ? '${member.name} is now an admin' : '${member.name} is no longer an admin',
    );
  }

  @override
  Future<void> leaveGroup(String id) async {
    final group = await _byId(id);
    var others = group.otherMembers;
    // I was the last admin -> the first member becomes admin
    if (group.iAmAdmin && others.isNotEmpty && !others.any((m) => m.isAdmin)) {
      others = [others.first.copyWith(isAdmin: true), ...others.skip(1)];
    }
    await _update(id, (c) => c.copyWith(members: others, hasLeft: true));
    await _systemMessage(id, 'You left the group');
  }

  @override
  Future<void> togglePin(String id) => _update(id, (c) => c.copyWith(isPinned: !c.isPinned));

  @override
  Future<void> toggleArchive(String id) =>
      _update(id, (c) => c.copyWith(isArchived: !c.isArchived));

  @override
  Future<void> markAsRead(String id) => _update(id, (c) => c.copyWith(unreadCount: 0));

  @override
  Future<void> deleteConversation(String id) async {
    final all = await _readConversations();
    await _saveConversations(all.where((c) => c.id != id).toList());
    await _prefs.remove(_messagesKey(id));
  }

  @override
  Future<ConversationModel> startConversation({
    required String contactId,
    required String name,
    required bool isOnline,
  }) async {
    final all = await _readConversations();
    final existing = all.where((c) => c.contactId == contactId).firstOrNull;

    if (existing != null) {
      if (!existing.isArchived) return existing;
      final restored = existing.copyWith(isArchived: false);
      await _saveConversations([for (final c in all) c.id == existing.id ? restored : c]);
      return restored;
    }

    final created = ConversationModel(
      id: 'n${DateTime.now().millisecondsSinceEpoch}',
      contactId: contactId,
      name: name,
      lastMessage: 'No messages yet',
      lastMessageTime: DateTime.now(),
      isOnline: isOnline,
    );
    await _saveConversations([created, ...all]);
    return created;
  }

  @override
  Future<void> renameByContact(String contactId, String name) async {
    final all = await _readConversations();
    var changed = false;
    final updated = [
      for (final c in all)
        if (!c.isGroup && c.contactId == contactId && c.name != name)
          (() {
            changed = true;
            return c.copyWith(name: name);
          })()
        else
          c,
    ];
    if (changed) {
      await _saveConversations(updated);
    }
  }

  @override
  Future<List<MediaItem>> getMediaItems() async {
    if (kIsWeb) return const [];
    final conversations = await _readConversations();
    final items = <MediaItem>[];
    for (final c in conversations) {
      final msgs = await getMessages(c.id);
      for (final m in msgs) {
        final path = m.mediaPath;
        if (path == null || path.isEmpty) continue;
        final file = File(path);
        if (!file.existsSync()) continue;
        final size = m.fileSize ?? file.lengthSync();
        items.add(MediaItem(
          messageId: m.id,
          conversationId: c.id,
          conversationName: c.name,
          type: m.type,
          path: path,
          fileName: m.fileName ?? path.split(RegExp(r'[/\\]')).last,
          sizeBytes: size,
          time: m.time,
        ));
      }
    }
    items.sort((a, b) => b.time.compareTo(a.time));
    return items;
  }

  @override
  Future<void> deleteMediaFiles(List<String> paths) async {
    if (kIsWeb) return;
    for (final p in paths) {
      final file = File(p);
      if (await file.exists()) {
        await file.delete();
      }
    }
  }

  @override
  Future<void> clearMediaOfChat(String conversationId) async {
    if (kIsWeb) return;
    final msgs = await getMessages(conversationId);
    final paths = msgs
        .map((m) => m.mediaPath)
        .whereType<String>()
        .where((p) => p.isNotEmpty)
        .toList();
    await deleteMediaFiles(paths);
  }

  @override
  Future<void> saveTranscript(
    String conversationId,
    String messageId,
    String transcript,
  ) =>
      _mutateMessages(
        conversationId,
        (list) => [
          for (final m in list)
            m.id == messageId ? m.copyWith(transcript: transcript) : m,
        ],
      );

  @override
  Future<void> addVoiceReaction(
    String conversationId,
    String messageId,
    VoiceReaction reaction,
  ) =>
      _mutateMessages(
        conversationId,
        (list) => [
          for (final m in list)
            if (m.id == messageId)
              m.copyWith(voiceReactions: [...m.voiceReactions, reaction])
            else
              m,
        ],
      );

  @override
  Future<void> addDoodleReaction(
    String conversationId,
    String messageId,
    DoodleReaction reaction,
  ) =>
      _mutateMessages(
        conversationId,
        (list) => [
          for (final m in list)
            if (m.id == messageId)
              m.copyWith(doodleReactions: [...m.doodleReactions, reaction])
            else
              m,
        ],
      );

  @override
  Future<void> votePoll(
    String conversationId,
    String messageId,
    String optionId,
    String userKey,
  ) =>
      _mutateMessages(
        conversationId,
        (list) => [
          for (final m in list)
            if (m.id == messageId && m.poll != null)
              _withPollVote(m, m.poll!, optionId, userKey)
            else
              m,
        ],
      );

  MessageModel _withPollVote(
    MessageModel m,
    PollData poll,
    String optionId,
    String userKey,
  ) {
    final nextVotes = <String, List<String>>{
      for (final e in poll.votes.entries) e.key: List.of(e.value),
    };
    final current = nextVotes[optionId] ?? <String>[];
    final alreadyVoted = current.contains(userKey);

    if (!poll.multipleAnswers) {
      for (final list in nextVotes.values) {
        list.remove(userKey);
      }
      if (!alreadyVoted) {
        nextVotes[optionId] = [...(nextVotes[optionId] ?? <String>[]), userKey];
      }
    } else {
      if (alreadyVoted) {
        current.remove(userKey);
      } else {
        current.add(userKey);
      }
      nextVotes[optionId] = current;
    }
    return m.copyWith(poll: poll.copyWith(votes: nextVotes));
  }

  @override
  Future<void> recordChallengeTap(
    String conversationId,
    String messageId,
    ChallengeEntry entry,
  ) =>
      _mutateMessages(
        conversationId,
        (list) => [
          for (final m in list)
            if (m.id == messageId && m.challenge != null)
              m.copyWith(
                challenge: m.challenge!.copyWith(
                  entries: [
                    ...m.challenge!.entries
                        .where((e) => e.user != entry.user),
                    entry,
                  ]..sort((a, b) => a.reactionMs.compareTo(b.reactionMs)),
                ),
              )
            else
              m,
        ],
      );

  @override
  Future<void> updatePuzzlePayload(
    String conversationId,
    String messageId,
    PuzzlePayload payload,
  ) =>
      _mutateMessages(
        conversationId,
        (list) => [
          for (final m in list)
            m.id == messageId ? m.copyWith(puzzle: payload) : m,
        ],
      );

  // ---------- sample data (first launch only) ----------

  Future<List<ConversationModel>> _seed() async {
    final now = DateTime.now();
    final conversations = <ConversationModel>[];

    for (final s in _seeds) {
      final messages = <MessageModel>[];
      for (var i = 0; i < s.msgs.length; i++) {
        final m = s.msgs[i];
        messages.add(MessageModel(
          id: '${s.id}_$i',
          conversationId: s.id,
          text: m.text,
          time: now.subtract(Duration(minutes: m.minutesAgo)),
          isMe: m.isMe,
          status: MessageStatus.seen,
          senderName: m.sender,
        ));
      }
      await _saveMessages(s.id, messages);
      conversations.add(ConversationModel(
        id: s.id,
        contactId: s.contactId,
        name: s.name,
        lastMessage: messages.last.text,
        lastMessageTime: messages.last.time,
        unreadCount: s.unread,
        isOnline: s.online,
        isPinned: s.pinned,
        isGroup: s.group,
      ));
    }
    final withDefaults = conversations.map(_withGroupDefaults).toList();
    await _saveConversations(withDefaults);
    return withDefaults;
  }

  static const _seeds = [
    _Seed('1', 'c1', 'Amma', online: true, pinned: true, unread: 2, msgs: [
      _SeedMsg(false, 'Kalaila ezhundhutiya?', 600),
      _SeedMsg(true, 'Aama ma, ippo dhaan', 590),
      _SeedMsg(false, 'Saapteengala? Time-ku sapidu da', 4),
    ]),
    _Seed('2', null, 'Flutter Devs', group: true, pinned: true, unread: 5, msgs: [
      _SeedMsg(false, 'Today standup 10 AM', 200, 'Karthik'),
      _SeedMsg(true, 'Okay, naan join pannuren', 190),
      _SeedMsg(false, '@You BLoC architecture doc share panren', 38, 'Karthik'),
    ]),
    _Seed('3', 'c2', 'Priya', online: true, msgs: [
      _SeedMsg(true, 'Design files ready aaiduchaa?', 300),
      _SeedMsg(false, 'Design files ready, check pannunga', 120),
    ]),
    _Seed('4', 'c3', 'Arun Kumar', unread: 1, msgs: [
      _SeedMsg(true, 'Client call eppo?', 1700),
      _SeedMsg(false, 'Meeting tomorrow 10 AM', 1500),
    ]),
    _Seed('5', null, 'Amsol Team', group: true, msgs: [
      _SeedMsg(false, 'Sprint review is moved to Friday', 1900, 'Meena'),
    ]),
    _Seed('6', 'c4', 'Divya', online: true, msgs: [
      _SeedMsg(false, 'Flutter doubt clear aachu', 4400),
      _SeedMsg(false, 'Thanks da, super help!', 4300),
    ]),
    _Seed('7', 'c5', 'Karthik', msgs: [
      _SeedMsg(true, 'PR review pannitten', 8700),
      _SeedMsg(false, 'PR merge pannitten', 8600),
    ]),
  ];
}

class _Seed {
  const _Seed(
    this.id,
    this.contactId,
    this.name, {
    this.online = false,
    this.pinned = false,
    this.group = false,
    this.unread = 0,
    required this.msgs,
  });

  final String id;
  final String? contactId;
  final String name;
  final bool online;
  final bool pinned;
  final bool group;
  final int unread;
  final List<_SeedMsg> msgs;
}

class _SeedMsg {
  const _SeedMsg(this.isMe, this.text, this.minutesAgo, [this.sender]);
  final bool isMe;
  final String text;
  final int minutesAgo;
  final String? sender; // group chats
}
