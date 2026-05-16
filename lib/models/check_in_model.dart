class CheckInModel {
  final String id;
  final String bookingId;
  final String eventId;
  final DateTime checkedInAt;
  final String? checkedInBy;

  // Joined fields (from bookings → profiles)
  final String? attendeeName;
  final String? ticketTypeName;

  CheckInModel({
    required this.id,
    required this.bookingId,
    required this.eventId,
    required this.checkedInAt,
    this.checkedInBy,
    this.attendeeName,
    this.ticketTypeName,
  });

  factory CheckInModel.fromMap(Map<String, dynamic> map) {
    return CheckInModel(
      id: map['id'] ?? '',
      bookingId: map['booking_id'] ?? '',
      eventId: map['event_id'] ?? '',
      checkedInAt: DateTime.parse(map['checked_in_at']),
      checkedInBy: map['checked_in_by'],
      attendeeName: map['bookings']?['profiles']?['name'],
      ticketTypeName: map['bookings']?['ticket_types']?['name'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'booking_id': bookingId,
      'event_id': eventId,
      'checked_in_by': checkedInBy,
    };
  }
}
