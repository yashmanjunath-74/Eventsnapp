import 'package:eventsnap/models/event_model.dart';

class BookingModel {
  final String id;
  final String attendeeId;
  final String eventId;
  final String ticketTypeId;
  final int quantity;
  final double totalAmount;
  final String status; // 'confirmed', 'cancelled', 'pending'
  final String qrCode;
  final DateTime createdAt;

  // Joined fields (optional)
  final String? eventTitle;
  final String? eventPosterUrl;
  final String? ticketTypeName;
  final String? attendeeName;
  final EventModel? event;
  final bool isCheckedIn;

  BookingModel({
    required this.id,
    required this.attendeeId,
    required this.eventId,
    required this.ticketTypeId,
    required this.quantity,
    required this.totalAmount,
    required this.status,
    required this.qrCode,
    required this.createdAt,
    this.eventTitle,
    this.eventPosterUrl,
    this.ticketTypeName,
    this.attendeeName,
    this.event,
    this.isCheckedIn = false,
  });

  factory BookingModel.fromMap(Map<String, dynamic> map) {
    return BookingModel(
      id: map['id'] ?? '',
      attendeeId: map['attendee_id'] ?? '',
      eventId: map['event_id'] ?? '',
      ticketTypeId: map['ticket_type_id'] ?? '',
      quantity: map['quantity'] ?? 1,
      totalAmount: (map['total_amount'] as num?)?.toDouble() ?? 0.0,
      status: map['status'] ?? 'confirmed',
      qrCode: map['qr_code'] ?? '',
      createdAt: map['created_at'] != null ? DateTime.parse(map['created_at']) : DateTime.now(),
      eventTitle: map['events']?['title'],
      eventPosterUrl: map['events']?['poster_url'],
      ticketTypeName: map['ticket_types']?['name'],
      attendeeName: map['profiles']?['name'],
      event: map['events'] != null ? EventModel.fromMap(map['events']) : null,
      isCheckedIn: map['check_ins'] != null && (map['check_ins'] as List).isNotEmpty,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'attendee_id': attendeeId,
      'event_id': eventId,
      'ticket_type_id': ticketTypeId,
      'quantity': quantity,
      'total_amount': totalAmount,
      'status': status,
    };
  }

  bool get isConfirmed => status == 'confirmed';
}
