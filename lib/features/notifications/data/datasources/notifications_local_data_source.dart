import 'dart:convert';

import 'package:namma_chat/features/notifications/domain/entities/app_notification.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Phase 1: sample activity so the screen can be tested.
/// Later: Firestore + push notifications fill this list.
abstract class NotificationsDataSource {
  Future<List<AppNotification>> getAll();
  Future<void> markRead(String id);
  Future<void> markAllRead();
  Future<void> delete(String id);
  Future<void> clearAll();
}

class NotificationsLocalDataSourceImpl implements NotificationsDataSource {
  NotificationsLocalDataSourceImpl(this._prefs);

  final SharedPreferences _prefs;
  static const _key = 'notifications_v1';

  List<AppNotification> _read() {
    final raw = _prefs.getString(_key);
    if (raw == null) return _seed();
    return (jsonDecode(raw) as List).map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      return AppNotification(
        id: m['id'] as String,
        type: NotificationType.values.firstWhere((t) => t.name == m['type'],
            orElse: () => NotificationType.system),
        title: m['title'] as String,
        body: m['body'] as String,
        time: DateTime.parse(m['time'] as String).toLocal(),
        isRead: (m['isRead'] as bool?) ?? false,
        conversationId: m['conversationId'] as String?,
      );
    }).toList();
  }

  Future<void> _save(List<AppNotification> list) async {
    await _prefs.setString(
      _key,
      jsonEncode([
        for (final n in list)
          {
            'id': n.id,
            'type': n.type.name,
            'title': n.title,
            'body': n.body,
            'time': n.time.toUtc().toIso8601String(),
            'isRead': n.isRead,
            'conversationId': n.conversationId,
          },
      ]),
    );
  }

  List<AppNotification> _seed() {
    final now = DateTime.now();
    final list = [
      AppNotification(
        id: 'n1',
        type: NotificationType.mention,
        title: 'Karthik mentioned you in Flutter Devs',
        body: '@You BLoC architecture doc share panren',
        time: now.subtract(const Duration(minutes: 38)),
        conversationId: '2',
      ),
      AppNotification(
        id: 'n2',
        type: NotificationType.message,
        title: '2 new messages from Amma',
        body: 'Saapteengala? Time-ku sapidu da',
        time: now.subtract(const Duration(minutes: 4)),
        conversationId: '1',
      ),
      AppNotification(
        id: 'n3',
        type: NotificationType.group,
        title: 'You were added to Amsol Team',
        body: 'Meena added you to the group',
        time: now.subtract(const Duration(hours: 5)),
        conversationId: '5',
        isRead: true,
      ),
      AppNotification(
        id: 'n4',
        type: NotificationType.message,
        title: 'Priya sent a message',
        body: 'Design files ready, check pannunga',
        time: now.subtract(const Duration(days: 1, hours: 2)),
        conversationId: '3',
        isRead: true,
      ),
      AppNotification(
        id: 'n5',
        type: NotificationType.system,
        title: 'Welcome to Namma Chat',
        body: 'Tap the pencil button on the Chats tab to start a conversation.',
        time: now.subtract(const Duration(days: 3)),
        isRead: true,
      ),
    ]..sort((a, b) => b.time.compareTo(a.time));
    return list;
  }

  @override
  Future<List<AppNotification>> getAll() async {
    final list = _read()..sort((a, b) => b.time.compareTo(a.time));
    return list;
  }

  @override
  Future<void> markRead(String id) async =>
      _save([for (final n in _read()) n.id == id ? n.copyWith(isRead: true) : n]);

  @override
  Future<void> markAllRead() async =>
      _save([for (final n in _read()) n.copyWith(isRead: true)]);

  @override
  Future<void> delete(String id) async =>
      _save(_read().where((n) => n.id != id).toList());

  @override
  Future<void> clearAll() async => _save([]);
}
