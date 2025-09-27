import 'package:flutter/foundation.dart';

@immutable
class UserLite {
  final int id;
  final String name;
  final String email;
  final String? avatarUrl;
  final int institutionId;
  final int? inspectorId;
  final bool online;

  const UserLite({
    required this.id,
    required this.name,
    required this.email,
    required this.institutionId,
    this.avatarUrl,
    this.inspectorId,
    this.online = false,
  });

  factory UserLite.fromJson(Map<String, dynamic> j) => UserLite(
        id: j['id'] is int ? j['id'] : int.tryParse('${j['id']}') ?? 0,
        name: (j['name'] ?? '').toString(),
        email: (j['email'] ?? '').toString(),
        institutionId: j['institution_id'] is int
            ? j['institution_id']
            : int.tryParse('${j['institution_id']}') ?? 0,
        inspectorId: j['inspector_id'] == null
            ? null
            : (j['inspector_id'] is int
                ? j['inspector_id']
                : int.tryParse('${j['inspector_id']}')),
        avatarUrl: (j['avatar'] ?? j['avatar_url'])?.toString(),
        online: (j['online'] == true) || (j['is_online'] == true),
      );
}
