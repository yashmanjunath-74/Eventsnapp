import 'package:eventsnap/features/attendee/repository/attendee_repository.dart';
import 'package:eventsnap/models/booking_model.dart';
import 'package:eventsnap/models/event_model.dart';
import 'package:eventsnap/models/ticket_type_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// ── Providers ─────────────────────────────────────────────────────────────────

/// Stream of all published events (real-time)
final publishedEventsProvider = StreamProvider<List<EventModel>>((ref) {
  return ref.watch(attendeeRepositoryProvider).watchPublishedEvents();
});

/// Attendee's ticket bookings
final myBookingsProvider = FutureProvider<List<BookingModel>>((ref) {
  return ref.watch(attendeeRepositoryProvider).getMyBookings();
});

/// Single event detail
final eventDetailProvider = FutureProvider.family<EventModel?, String>((ref, eventId) async {
  if (eventId == 'dummy') {
    return EventModel(
      id: 'dummy',
      organizerId: 'dummy_org', 
      title: 'Neon Pulse Music Festival',
      description: 'Experience the ultimate neon-themed music festival. A night of immersive electronic beats and stunning visual art.',
      venue: 'Austin, TX',
      eventDate: DateTime.now().add(const Duration(days: 10)),
      posterUrl: 'https://images.unsplash.com/photo-1470225620780-dba8ba36b745?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80',
      status: 'published',
      category: 'music',
      maxCapacity: 1000,
      createdAt: DateTime.now(),
    );
  }
  return ref.watch(attendeeRepositoryProvider).getEventById(eventId);
});

/// Ticket types for an event
final attendeeTicketTypesProvider = FutureProvider.family<List<TicketTypeModel>, String>((ref, eventId) async {
  if (eventId == 'dummy') {
    return [
      TicketTypeModel(
        id: 'dummy_ticket_1',
        eventId: 'dummy',
        name: 'General Admission',
        price: 45.0,
        description: 'Standard access to all stages',
        benefits: ['Main stage access', 'Food court'],
        maxQuantity: 500,
      ),
      TicketTypeModel(
        id: 'dummy_ticket_2',
        eventId: 'dummy',
        name: 'VIP Experience',
        price: 150.0,
        description: 'Premium access with exclusive perks',
        benefits: ['VIP Lounge', 'Fast-track entry', 'Free drinks'],
        maxQuantity: 100,
      ),
    ];
  }
  return ref.watch(attendeeRepositoryProvider).getTicketTypes(eventId);
});

// ── Controller ────────────────────────────────────────────────────────────────

final attendeeControllerProvider = Provider<AttendeeController>((ref) {
  return AttendeeController(ref: ref);
});

class AttendeeController {
  final Ref ref;
  AttendeeController({required this.ref});

  AttendeeRepository get _repo => ref.read(attendeeRepositoryProvider);

  Future<BookingModel?> bookTicket({
    required String eventId,
    required String ticketTypeId,
    required int quantity,
    required double totalAmount,
  }) async {
    try {
      return await _repo.createBooking(
        eventId: eventId,
        ticketTypeId: ticketTypeId,
        quantity: quantity,
        totalAmount: totalAmount,
      );
    } catch (e) {
      rethrow;
    }
  }

  Future<List<EventModel>> searchEvents(String query) {
    return _repo.searchEvents(query);
  }
}
