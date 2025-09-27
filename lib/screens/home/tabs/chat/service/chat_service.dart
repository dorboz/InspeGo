import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:inspego/screens/home/tabs/chat/model/chat_models.dart';
import 'package:inspego/screens/home/tabs/chat/model/user_lite.dart';

class ChatService {
  static const String baseUrl = 'https://inspego.elitesportholding.com';

  final String token;
  ChatService(this.token);

  Map<String, String> get _h => {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  void _log(String msg) {
    if (kDebugMode) debugPrint('[ChatService] $msg');
  }

  void _logReq({
    required String method,
    required Uri url,
    Map<String, String>? headers,
    Object? body,
  }) {
    final tok = token.isEmpty
        ? '(empty)'
        : '${token.substring(0, token.length.clamp(0, 6))}… (${token.length} chars)';
    _log('➡️  $method ${url.toString()}');
    if (headers != null) {
      final masked = Map.of(headers);
      if (masked['Authorization'] != null) masked['Authorization'] = 'Bearer $tok';
      _log('   headers: $masked');
    }
    if (body != null) {
      final s = body is String ? body : jsonEncode(body);
      _log('   body: $s');
    }
  }

  void _logRes(http.Response res) {
    final preview = res.body.length <= 400
        ? res.body
        : '${res.body.substring(0, 400)}… (+${res.body.length - 400} chars)';
    _log('⬅️  status: ${res.statusCode} • len: ${res.bodyBytes.length} bytes');
    _log('   body: $preview');
  }

  Future<void> heartbeat() async {
    final u = Uri.parse('$baseUrl/api/presence/heartbeat');
    _logReq(method: 'POST', url: u, headers: _h);
    final res = await http.post(u, headers: _h);
    _logRes(res);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('heartbeat ${res.statusCode}: ${res.body}');
    }
  }

  Future<List<UserLite>> teachersOfInspector(int inspectorId) async {
    final u = Uri.parse('$baseUrl/api/inspectors/$inspectorId/teachers');
    _logReq(method: 'GET', url: u, headers: _h);
    final res = await http.get(u, headers: _h);
    _logRes(res);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      final data = jsonDecode(res.body);
      final list = (data is Map && data['teachers'] is List)
          ? (data['teachers'] as List)
          : (data is List ? data : []);
      _log('   parsed teachers: ${list.length}');
      return list.map<UserLite>((e) => UserLite.fromJson(e)).toList();
    }
    throw Exception('teachersOfInspector ${res.statusCode}: ${res.body}');
  }

  Future<GroupsPayload> groupsByInstitutionInspector(
      int institutionId, int inspectorId) async {
    final u = Uri.parse(
        '$baseUrl/api/groups/institution/$institutionId/inspector/$inspectorId');
    _logReq(method: 'GET', url: u, headers: _h);
    final res = await http.get(u, headers: _h);
    _logRes(res);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      final data = jsonDecode(res.body);
      final grp = data['group'] ?? {};
      final teachersJson =
          (data['teachers'] is List) ? data['teachers'] as List : <dynamic>[];
      final teachers =
          teachersJson.map<UserLite>((e) => UserLite.fromJson(e)).toList();

      final info = GroupInfo(
        institutionId: _toInt(grp['institution_id']),
        inspectorId: _toInt(grp['inspector']?['id']),
        inspectorName: (grp['inspector']?['name'] ?? '').toString(),
        inspectorEmail: (grp['inspector']?['email'] ?? '').toString(),
        teacherIds: (grp['teacher_ids'] is List)
            ? (grp['teacher_ids'] as List).map<int>(_toInt).toList()
            : <int>[],
      );

      _log('   group: inst=${info.institutionId}, inspector=${info.inspectorId} (${info.inspectorName})');
      _log('   teachers in group payload: ${teachers.length}');
      return GroupsPayload(info: info, teachers: teachers);
    }
    throw Exception('groupsByInstitutionInspector ${res.statusCode}: ${res.body}');
  }

  Future<Thread> ensureDirectThread(int peerUserId) async {
    final u = Uri.parse('$baseUrl/api/threads/direct');
    final body = {'peer_user_id': peerUserId};
    _logReq(method: 'POST', url: u, headers: _h, body: jsonEncode(body));
    final res = await http.post(u, headers: _h, body: jsonEncode(body));
    _logRes(res);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      final data = jsonDecode(res.body);
      final th = Thread.fromJson(data['data'] ?? data);
      _log('   thread opened: id=${th.id}, isGroup=${th.isGroup}');
      return th;
    }
    throw Exception('ensureDirectThread ${res.statusCode}: ${res.body}');
  }

  Future<Thread> ensureGroupThread({
    required int inspectorId,
    required int institutionId,
  }) async {
    final u = Uri.parse('$baseUrl/api/threads/group');
    final body = {
      'inspector_id': inspectorId,
      'institution_id': institutionId,
    };
    _logReq(method: 'POST', url: u, headers: _h, body: jsonEncode(body));
    final res = await http.post(u, headers: _h, body: jsonEncode(body));
    _logRes(res);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      final data = jsonDecode(res.body);
      final th = Thread.fromJson(data['data'] ?? data);
      _log('   group thread opened: id=${th.id}, isGroup=${th.isGroup}');
      return th;
    }
    throw Exception('ensureGroupThread ${res.statusCode}: ${res.body}');
  }

  Future<List<Message>> listMessages(int threadId, int myId,
      {int limit = 50}) async {
    final u = Uri.parse('$baseUrl/api/threads/$threadId/messages?limit=$limit');
    _logReq(method: 'GET', url: u, headers: _h);
    final res = await http.get(u, headers: _h);
    _logRes(res);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      final data = jsonDecode(res.body);
      final list = (data is List) ? data : (data['data'] ?? []);
      _log('   parsed messages: ${list.length}');
      return list.map<Message>((e) => Message.fromJson(e, myId)).toList();
    }
    throw Exception('listMessages ${res.statusCode}: ${res.body}');
  }

  Future<Message> sendMessage(int threadId, String body, int myId) async {
    final u = Uri.parse('$baseUrl/api/threads/$threadId/messages');
    final payload = {'body': body};
    _logReq(method: 'POST', url: u, headers: _h, body: jsonEncode(payload));
    final res = await http.post(u, headers: _h, body: jsonEncode(payload));
    _logRes(res);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      final data = jsonDecode(res.body);
      final msg = Message.fromJson(data['data'] ?? data, myId);
      _log('   message sent: id=${msg.id}, mine=${msg.mine}');
      return msg;
    }
    throw Exception('sendMessage ${res.statusCode}: ${res.body}');
  }

  Future<void> markRead(int threadId) async {
    final u = Uri.parse('$baseUrl/api/threads/$threadId/read');
    _logReq(method: 'POST', url: u, headers: _h);
    final res = await http.post(u, headers: _h);
    _logRes(res);

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('markRead ${res.statusCode}: ${res.body}');
    }
  }

  Future<void> setTyping(int threadId, bool isTyping, {int ttl = 6}) async {
    final u = Uri.parse('$baseUrl/api/threads/$threadId/typing');
    final payload = {'is_typing': isTyping, 'ttl_seconds': ttl};
    _logReq(method: 'POST', url: u, headers: _h, body: jsonEncode(payload));
    final res = await http.post(u, headers: _h, body: jsonEncode(payload));
    _logRes(res);

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('setTyping ${res.statusCode}: ${res.body}');
    }
  }

  Future<List<int>> typingWho(int threadId) async {
    final u = Uri.parse('$baseUrl/api/threads/$threadId/typing');
    _logReq(method: 'GET', url: u, headers: _h);
    final res = await http.get(u, headers: _h);
    _logRes(res);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      final data = jsonDecode(res.body);
      final list = (data is List) ? data : (data['data'] ?? []);
      final ids = list.map<int>((e) => e is int ? e : int.tryParse('$e') ?? 0).toList();
      _log('   typing users: $ids');
      return ids;
    }
    throw Exception('typingWho ${res.statusCode}: ${res.body}');
  }
}

int _toInt(dynamic v) => v is int ? v : int.tryParse('$v') ?? 0;

class GroupInfo {
  final int institutionId;
  final int inspectorId;
  final String inspectorName;
  final String inspectorEmail;
  final List<int> teacherIds;
  const GroupInfo({
    required this.institutionId,
    required this.inspectorId,
    required this.inspectorName,
    required this.inspectorEmail,
    required this.teacherIds,
  });
}

class GroupsPayload {
  final GroupInfo info;
  final List<UserLite> teachers;
  const GroupsPayload({required this.info, required this.teachers});
}
