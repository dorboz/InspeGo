
class Institution {
  final int id;
  final String name;

  Institution({required this.id, required this.name});

  factory Institution.fromJson(Map<String, dynamic> json) => Institution(
        id: (json['id'] ?? json['institution_id'] ?? 0) is int
            ? (json['id'] ?? json['institution_id']) as int
            : int.tryParse((json['id'] ?? json['institution_id'] ?? '0').toString()) ?? 0,
        name: (json['name'] ?? json['institution_name'] ?? '').toString(),
      );

  @override
  String toString() => 'Institution($id, $name)';
}

class InspectorBrief {
  final int id;
  final String name;
  final String? email;

  InspectorBrief({required this.id, required this.name, this.email});

  factory InspectorBrief.fromJson(Map<String, dynamic> json) => InspectorBrief(
        id: (json['id'] ?? json['inspector_id'] ?? 0) is int
            ? (json['id'] ?? json['inspector_id']) as int
            : int.tryParse((json['id'] ?? json['inspector_id'] ?? '0').toString()) ?? 0,
        name: (json['name'] ?? json['full_name'] ?? json['username'] ?? 'Inspector').toString(),
        email: json['email']?.toString(),
      );

  @override
  String toString() => 'Inspector($id, $name)';
}
