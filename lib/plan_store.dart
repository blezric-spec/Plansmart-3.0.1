import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SavedPlan {
  const SavedPlan({
    required this.id,
    required this.kind,
    required this.classLevel,
    required this.subject,
    required this.indicatorCode,
    required this.content,
    required this.createdAt,
    this.pending = false,
  });

  final String id;
  final String kind;
  final String classLevel;
  final String subject;
  final String indicatorCode;
  final Map<String, dynamic> content;
  final DateTime createdAt;
  final bool pending;

  Map<String, dynamic> get plan =>
      Map<String, dynamic>.from((content['plan'] as Map?) ?? {});
  Map<String, dynamic> get indicator =>
      Map<String, dynamic>.from((content['indicator'] as Map?) ?? {});

  factory SavedPlan.fromJson(Map<String, dynamic> j, {bool pending = false}) {
    return SavedPlan(
      id: j['id'].toString(),
      kind: (j['kind'] ?? 'plan').toString(),
      classLevel: (j['class_level'] ?? '').toString(),
      subject: (j['subject'] ?? '').toString(),
      indicatorCode: (j['indicator_code'] ?? '').toString(),
      content: Map<String, dynamic>.from((j['content'] as Map?) ?? {}),
      createdAt:
          DateTime.tryParse((j['created_at'] ?? '').toString())?.toLocal() ??
              DateTime.now(),
      pending: pending,
    );
  }
}

class PlanStore {
  static const _cacheKey = 'plans_cache_v1';
  static const _pendingKey = 'plans_pending_v1';

  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  static SupabaseClient get _db => Supabase.instance.client;

  static String _key(String base) =>
      '${base}_${_db.auth.currentUser?.id ?? 'anon'}';

  static Future<List<Map<String, dynamic>>> _read(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return [];
      final data = jsonDecode(raw) as List;
      return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _write(String key, List<Map<String, dynamic>> rows) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(rows));
  }

  /// Returns true if saved online, false if saved on the phone only.
  static Future<bool> save({
    required String kind,
    required String classLevel,
    required String subject,
    required String indicatorCode,
    required Map<String, dynamic> plan,
    required Map<String, dynamic> indicator,
  }) async {
    final row = <String, dynamic>{
      'kind': kind,
      'class_level': classLevel,
      'subject': subject,
      'indicator_code': indicatorCode,
      'content': {'plan': plan, 'indicator': indicator},
    };
    var online = true;
    try {
      await _db.from('saved_plans').insert(row);
    } catch (_) {
      online = false;
      final pending = await _read(_key(_pendingKey));
      pending.add({
        ...row,
        'local_id': DateTime.now().microsecondsSinceEpoch.toString(),
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
      await _write(_key(_pendingKey), pending);
    }
    changes.value++;
    return online;
  }

  static Future<void> _syncPending() async {
    final pending = await _read(_key(_pendingKey));
    if (pending.isEmpty) return;
    final left = <Map<String, dynamic>>[];
    for (final p in pending) {
      try {
        await _db.from('saved_plans').insert({
          'kind': p['kind'],
          'class_level': p['class_level'],
          'subject': p['subject'],
          'indicator_code': p['indicator_code'],
          'content': p['content'],
          'created_at': p['created_at'],
        });
      } catch (_) {
        left.add(p);
      }
    }
    await _write(_key(_pendingKey), left);
  }

  static Future<List<SavedPlan>> _merge(List<Map<String, dynamic>> online) async {
    final pending = await _read(_key(_pendingKey));
    final all = <SavedPlan>[
      for (final p in pending)
        SavedPlan.fromJson({...p, 'id': 'local-${p['local_id']}'}, pending: true),
      for (final o in online) SavedPlan.fromJson(o),
    ];
    all.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return all;
  }

  static Future<List<SavedPlan>> list() async {
    try {
      await _syncPending();
      final rows = await _db
          .from('saved_plans')
          .select()
          .order('created_at', ascending: false);
      final online = (rows as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      await _write(_key(_cacheKey), online);
      return _merge(online);
    } catch (_) {
      final cached = await _read(_key(_cacheKey));
      return _merge(cached);
    }
  }

  static Future<void> delete(SavedPlan p) async {
    if (p.pending) {
      final key = _key(_pendingKey);
      final pending = await _read(key);
      pending.removeWhere((r) => 'local-${r['local_id']}' == p.id);
      await _write(key, pending);
    } else {
      await _db.from('saved_plans').delete().eq('id', p.id);
      final key = _key(_cacheKey);
      final cached = await _read(key);
      cached.removeWhere((r) => r['id'].toString() == p.id);
      await _write(key, cached);
    }
    changes.value++;
  }
}
