import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A small server on this computer that answers like Supabase. It lets a test
/// see which requests the app sends, without an account or a connection.
class FakeSupabase {
  static const uid = '11111111-1111-4111-8111-111111111111';

  /// The saved records: kind, then record ID, then payload.
  final records = <String, Map<String, Map<String, dynamic>>>{};

  /// What my_plan() answers. Null while the database has no plans.
  Map<String, dynamic>? plan;

  /// Every request so far, such as "GET courses" or "POST sign".
  final requests = <String>[];
  Map<String, String> lastQuery = {};
  Duration delay = Duration.zero;

  /// Never answers, like a connection that hangs.
  bool isSilent = false;

  /// Drops every request, like a phone without a connection.
  bool isOffline = false;

  /// The most requests that were waiting at the same time.
  int atOnce = 0;
  int _waiting = 0;
  bool get isIdle => _waiting == 0;
  late final HttpServer _server;

  static Future<FakeSupabase> start() async {
    HttpOverrides.global = null;
    SharedPreferences.setMockInitialValues({});
    final fake = FakeSupabase();
    fake._server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    fake._server.listen(fake._answer);
    await Supabase.initialize(
      url: 'http://127.0.0.1:${fake._server.port}',
      publishableKey: 'test',
      postgrestOptions: const PostgrestClientOptions(
        requestTimeout: Duration(seconds: 4),
        retryCount: 0,
      ),
      debug: false,
    );
    return fake;
  }

  Future<void> signIn() => Supabase.instance.client.auth.signInWithPassword(
    email: 'student@example.com',
    password: 'test-only',
  );

  void forgetRequests() {
    requests.clear();
    atOnce = 0;
  }

  Future<void> close() async {
    await Supabase.instance.dispose();
    await _server.close(force: true);
  }

  Future<void> _answer(HttpRequest request) async {
    final path = request.uri.pathSegments;
    final body = await utf8.decodeStream(request);
    final filters = request.uri.queryParameters;
    final kind = filters['kind']?.substring(3);
    requests.add('${request.method} ${kind ?? path[path.length > 3 ? 3 : 2]}');
    _waiting++;
    if (_waiting > atOnce) atOnce = _waiting;
    if (isSilent) return;
    if (isOffline) {
      _waiting--;
      (await request.response.detachSocket(writeHeaders: false)).destroy();
      return;
    }
    await Future<void>.delayed(delay);
    _waiting--;
    final Object? result;
    if (path.last == 'my_plan') {
      if (plan == null) request.response.statusCode = 404;
      result =
          plan ??
          {'code': 'PGRST202', 'message': 'Could not find the function'};
    } else if (path.first == 'auth') {
      result = path.last == 'token' ? _session() : {};
    } else if (path.first == 'storage') {
      result = {'signedURL': '/object/sign/photo?token=${requests.length}'};
    } else if (request.method == 'GET') {
      lastQuery = filters;
      result = _find(kind!, filters);
    } else {
      final change = jsonDecode(body) as Map<String, dynamic>;
      final (type, id, payload) = path.last == 'merge_student_record'
          ? (change['category'], change['identifier'], change['changes'])
          : (change['kind'], change['record_id'], change['payload']);
      records.putIfAbsent(type, () => {})[id] = {
        ...?records[type]?[id],
        ...payload as Map<String, dynamic>,
      };
      result = null;
    }
    request.response.headers.contentType = ContentType.json;
    request.response.write(jsonEncode(result));
    await request.response.close();
  }

  List<Map<String, dynamic>> _find(String kind, Map<String, String> filters) {
    var rows = [
      for (final MapEntry(key: id, value: payload)
          in (records[kind] ?? {}).entries)
        if (filters['record_id'] == null || filters['record_id'] == 'eq.$id')
          {'record_id': id, 'payload': payload},
    ];
    final order = RegExp(r'payload->(\w+)->>_date\.desc')
        .firstMatch(filters['order'] ?? '');
    if (order != null) {
      String date(Map row) => (row['payload'] as Map)[order[1]]['_date'];
      rows.sort((a, b) => date(b).compareTo(date(a)));
    }
    rows = rows.skip(int.parse(filters['offset'] ?? '0')).toList();
    return rows.take(int.parse(filters['limit'] ?? '1000')).toList();
  }

  Map<String, dynamic> _session() {
    String part(Object value) =>
        base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
    final expires = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
    return {
      'access_token':
          '${part({'alg': 'ES256'})}.${part({'sub': uid, 'exp': expires})}.x',
      'token_type': 'bearer',
      'expires_in': 3600,
      'expires_at': expires,
      'refresh_token': 'refresh',
      'user': {
        'id': uid,
        'aud': 'authenticated',
        'role': 'authenticated',
        'email': 'student@example.com',
        'app_metadata': <String, dynamic>{},
        'user_metadata': <String, dynamic>{},
        'created_at': '2026-01-01T00:00:00Z',
      },
    };
  }
}
