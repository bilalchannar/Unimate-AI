import 'dart:math';

import 'package:flutter/foundation.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

typedef Data = Map<String, dynamic>;
final _random = Random.secure();
String _newId() => List.generate(
  16,
  (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();

dynamic _convert(dynamic value, bool encode) {
  if (value is DateTime) return {'_date': value.toUtc().toIso8601String()};
  if (value is List) return value.map((v) => _convert(v, encode)).toList();
  if (value is Data) {
    if (!encode && value.length == 1 && value['_date'] is String) {
      return DateTime.parse(value['_date']).toLocal();
    }
    return value.map((k, v) => MapEntry(k, _convert(v, encode)));
  }
  return value;
}

class StudentStore {
  static final changed = ValueNotifier<int>(0);
  static final instance = StudentStore();
  final String? owner;
  StudentStore([this.owner]);
  SupabaseClient get client => Supabase.instance.client;
  String get uid {
    final id = client.auth.currentUser?.id;
    if (id == null || (owner != null && owner != id)) {
      throw StateError('Please sign in again.');
    }
    return id;
  }

  StudentStore scope(String owner) => StudentStore(owner);
  StudentCollection collection(String kind) =>
      StudentCollection(scope(uid), kind);
  Future<void> deleteCourse(String id) async {
    await client
        .from('student_records')
        .delete()
        .eq('owner_id', uid)
        .inFilter('kind', ['attendance', 'courses'])
        .eq('record_id', id);
    changed.value++;
  }
}

class StudentCollection {
  final StudentStore store;
  final String kind;
  final String? field, value, sort;

  StudentCollection(this.store, this.kind, {this.field, this.value, this.sort});
  StudentCollection where(String key, {required String isEqualTo}) =>
      StudentCollection(store, kind, field: key, value: isEqualTo);
  StudentCollection orderBy(String key) =>
      StudentCollection(store, kind, sort: key);
  Future<String?> firstId({Data matching = const {}}) async {
    var q = store.client
        .from('student_records')
        .select('record_id')
        .eq('owner_id', store.uid)
        .eq('kind', kind);
    if (field != null) q = q.eq('payload->>$field', value!);
    for (final entry in matching.entries) {
      q = q.eq('payload->>${entry.key}', entry.value.toString());
    }
    final row = await q.limit(1).maybeSingle();
    return row?['record_id'] as String?;
  }

  StudentDocument doc([String? id]) => StudentDocument(this, id ?? _newId());
  PostgrestFilterBuilder<List<Data>> get query => store.client
      .from('student_records')
      .select('record_id,payload')
      .eq('owner_id', store.uid)
      .eq('kind', kind);
  Future<({List<StudentRow> docs})> get() async {
    final rows = <StudentRow>[];
    const size = 200;
    while (true) {
      var q = query;
      if (field != null) q = q.eq('payload->>$field', value!);
      final page = await q
          .order('record_id')
          .range(rows.length, rows.length + size - 1);
      for (final r in page) {
        rows.add(StudentRow(r['record_id'], _convert(r['payload'], false)));
      }
      if (page.length < size) break;
    }
    if (sort != null) {
      rows.sort(
        (a, b) =>
            a.data()[sort].toString().compareTo(b.data()[sort].toString()),
      );
    }
    return (docs: rows);
  }

  /// The one record with the latest date in [key], without loading the others.
  Future<StudentRow?> newest(String key) async {
    final rows = await query
        .order('payload->$key->>_date', ascending: false)
        .limit(1);
    if (rows.isEmpty) return null;
    final row = rows.first;
    return StudentRow(row['record_id'], _convert(row['payload'], false));
  }
}

/// One saved record.
class StudentRow {
  final String id;
  final Data _data;
  StudentRow(this.id, this._data);
  Data data() => _data;
}

class StudentSnapshot {
  final String id;
  final Data? _data;
  StudentSnapshot(this.id, this._data);
  bool get exists => _data != null;
  Data? data() => _data;
}

class StudentDocument {
  final StudentCollection collection;
  final String id;
  StudentDocument(this.collection, this.id);
  StudentStore get store => collection.store;
  Future<StudentSnapshot> get() async {
    final row = await collection.query.eq('record_id', id).maybeSingle();
    return StudentSnapshot(id, _convert(row?['payload'], false));
  }

  Future<void> set(Data values, {bool merge = false}) async {
    final payload = _convert(values, true);
    if (merge) {
      await store.client.rpc(
        'merge_student_record',
        params: {
          'student': store.uid,
          'category': collection.kind,
          'identifier': id,
          'changes': payload,
        },
      );
    } else {
      await store.client.from('student_records').upsert({
        'owner_id': store.uid,
        'kind': collection.kind,
        'record_id': id,
        'payload': payload,
      });
    }
    StudentStore.changed.value++;
  }

  Future<void> delete() async {
    await store.client
        .from('student_records')
        .delete()
        .eq('owner_id', store.uid)
        .eq('kind', collection.kind)
        .eq('record_id', id);
    StudentStore.changed.value++;
  }
}
