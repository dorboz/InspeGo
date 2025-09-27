import 'package:flutter/foundation.dart';

@immutable
class Thread {
  final int id;
  final bool isGroup;
  final String? title;
  final int? peerUserId;
  final Map<String, dynamic>? peerUser;
  final DateTime? updatedAt;

  const Thread({
    required this.id,
    required this.isGroup,
    this.title,
    this.peerUserId,
    this.peerUser,
    this.updatedAt,
  });

  factory Thread.fromJson(Map<String, dynamic> j) => Thread(
    id: _toInt(j['id']),
    isGroup: j['is_group'] == true || j['type'] == 'group',
    title: j['title'],
    peerUserId: _toIntOrNull(j['peer_user_id']),
    peerUser: j['peer_user'],
    updatedAt: j['updated_at'] != null
        ? DateTime.tryParse(j['updated_at'])
        : null,
  );
}

@immutable
class Message {
  final int id;
  final int threadId;
  final int authorId;
  final String body;
  final DateTime createdAt;
  final bool mine;

  const Message({
    required this.id,
    required this.threadId,
    required this.authorId,
    required this.body,
    required this.createdAt,
    required this.mine,
  });

  factory Message.fromJson(Map<String, dynamic> j, int myId) => Message(
    id: _toInt(j['id']),
    threadId: _toInt(j['thread_id']),
    authorId: _toInt(j['author_id']),
    body: (j['body'] ?? '').toString(),
    createdAt:
        DateTime.tryParse(j['created_at'] ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0),
    mine:
        (j['author_id']?.toString() == myId.toString()) ||
        (j['author']?['id']?.toString() == myId.toString()),
  );
}

int _toInt(dynamic v) => v is int ? v : int.tryParse('$v') ?? 0;
int? _toIntOrNull(dynamic v) =>
    v == null ? null : (v is int ? v : int.tryParse('$v'));
