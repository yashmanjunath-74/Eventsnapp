class EventModel {
  final String id;
  final String organizerId;
  final String title;
  final String description;
  final String venue;
  final DateTime? eventDate;
  final String posterUrl;
  final String status; // 'draft', 'published', 'ended'
  final String category;
  final int maxCapacity;
  final DateTime createdAt;

  EventModel({
    required this.id,
    required this.organizerId,
    required this.title,
    required this.description,
    required this.venue,
    this.eventDate,
    required this.posterUrl,
    required this.status,
    required this.category,
    required this.maxCapacity,
    required this.createdAt,
  });

  factory EventModel.fromMap(Map<String, dynamic> map) {
    return EventModel(
      id: map['id'] ?? '',
      organizerId: map['organizer_id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      venue: map['venue'] ?? '',
      eventDate: map['event_date'] != null ? DateTime.parse(map['event_date']) : null,
      posterUrl: map['poster_url'] ?? '',
      status: map['status'] ?? 'draft',
      category: map['category'] ?? 'general',
      maxCapacity: map['max_capacity'] ?? 500,
      createdAt: map['created_at'] != null ? DateTime.parse(map['created_at']) : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'organizer_id': organizerId,
      'title': title,
      'description': description,
      'venue': venue,
      'event_date': eventDate?.toIso8601String(),
      'poster_url': posterUrl,
      'status': status,
      'category': category,
      'max_capacity': maxCapacity,
    };
  }

  EventModel copyWith({
    String? title,
    String? description,
    String? venue,
    DateTime? eventDate,
    String? posterUrl,
    String? status,
    String? category,
    int? maxCapacity,
  }) {
    return EventModel(
      id: id,
      organizerId: organizerId,
      title: title ?? this.title,
      description: description ?? this.description,
      venue: venue ?? this.venue,
      eventDate: eventDate ?? this.eventDate,
      posterUrl: posterUrl ?? this.posterUrl,
      status: status ?? this.status,
      category: category ?? this.category,
      maxCapacity: maxCapacity ?? this.maxCapacity,
      createdAt: createdAt,
    );
  }

  bool get isLive => status == 'published';
  bool get isDraft => status == 'draft';
  bool get isEnded => status == 'ended';
}
