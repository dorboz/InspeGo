

class Meeting {
  final int id;
  final String title;
  final String description;
  final DateTime startsAt;
  final DateTime endsAt;
  final String link;
  final String location;
  late final bool isStarted;
  final String? creatorName;

  Meeting({
    required this.id,
    required this.title,
    required this.description,
    required this.startsAt,
    required this.endsAt,
    required this.link,
    required this.location,
    this.isStarted = false,
    this.creatorName,
  });

  factory Meeting.fromJson(Map<String, dynamic> json) {
    return Meeting(
      id: json['id'] ?? 0,
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      startsAt: DateTime.parse(json['starts_at'] ?? DateTime.now().toIso8601String()),
      endsAt: DateTime.parse(json['ends_at'] ?? DateTime.now().toIso8601String()),
      link: json['link'] ?? '',
      location: json['location'] ?? '',
      isStarted: json['is_started'] ?? false,
      creatorName: json['creator_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'starts_at': startsAt.toUtc().toIso8601String(),
      'ends_at': endsAt.toUtc().toIso8601String(),
      'link': link,
      'location': location,
    };
  }
}
