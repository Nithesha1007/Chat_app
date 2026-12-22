import 'dart:convert';

import 'package:namma_chat/features/calls/data/models/call_model.dart';
import 'package:namma_chat/features/calls/domain/entities/call_entry.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class CallsDataSource {
  Future<List<CallModel>> getCalls();
  Future<CallModel> addCall(CallEntry entry);
  Future<void> deleteCall(String id);
  Future<void> clearCalls();
}

class CallsLocalDataSourceImpl implements CallsDataSource {
  CallsLocalDataSourceImpl(this._prefs);
  final SharedPreferences _prefs;
  static const _key = 'calls_v1';

  List<CallModel> _seed() {
    final now = DateTime.now();
    return [
      CallModel(
        id: 'call_1',
        contactId: 'c1',
        name: 'Amma',
        isVideo: false,
        direction: CallDirection.incoming,
        time: now.subtract(const Duration(minutes: 28)),
        durationSeconds: 185,
      ),
      CallModel(
        id: 'call_2',
        contactId: 'c2',
        name: 'Priya',
        isVideo: true,
        direction: CallDirection.outgoing,
        time: now.subtract(const Duration(hours: 2)),
        durationSeconds: 420,
      ),
      CallModel(
        id: 'call_3',
        contactId: 'c3',
        name: 'Arun Kumar',
        isVideo: false,
        direction: CallDirection.missed,
        time: now.subtract(const Duration(hours: 5)),
      ),
      CallModel(
        id: 'call_4',
        contactId: 'c4',
        name: 'Divya',
        isVideo: true,
        direction: CallDirection.incoming,
        time: now.subtract(const Duration(days: 1, hours: 1)),
        durationSeconds: 95,
      ),
      CallModel(
        id: 'call_5',
        contactId: 'c5',
        name: 'Karthik',
        isVideo: false,
        direction: CallDirection.outgoing,
        time: now.subtract(const Duration(days: 1, hours: 4)),
        durationSeconds: 62,
      ),
      CallModel(
        id: 'call_6',
        contactId: 'c6',
        name: 'Meena',
        isVideo: true,
        direction: CallDirection.missed,
        time: now.subtract(const Duration(days: 2)),
      ),
      CallModel(
        id: 'call_7',
        contactId: 'c7',
        name: 'Ravi',
        isVideo: false,
        direction: CallDirection.incoming,
        time: now.subtract(const Duration(days: 3)),
        durationSeconds: 240,
      ),
      CallModel(
        id: 'call_8',
        contactId: 'c8',
        name: 'Sneha',
        isVideo: false,
        direction: CallDirection.outgoing,
        time: now.subtract(const Duration(days: 4)),
        durationSeconds: 130,
      ),
    ];
  }

  List<CallModel> _read() {
    final raw = _prefs.getString(_key);
    if (raw == null) return _seed();
    return (jsonDecode(raw) as List)
        .map((e) => CallModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> _save(List<CallModel> list) =>
      _prefs.setString(_key, jsonEncode(list.map((e) => e.toJson()).toList()));

  @override
  Future<List<CallModel>> getCalls() async {
    final list = _read()..sort((a, b) => b.time.compareTo(a.time));
    return list;
  }

  @override
  Future<CallModel> addCall(CallEntry entry) async {
    final list = _read();
    final model = CallModel.fromEntity(entry);
    await _save([model, ...list]);
    return model;
  }

  @override
  Future<void> deleteCall(String id) async {
    final list = _read();
    await _save(list.where((e) => e.id != id).toList());
  }

  @override
  Future<void> clearCalls() => _save(const []);
}
