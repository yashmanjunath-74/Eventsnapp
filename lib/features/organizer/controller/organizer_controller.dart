import 'dart:io';
import 'package:eventsnap/features/organizer/repository/organizer_repository.dart';
import 'package:eventsnap/models/booking_model.dart';
import 'package:eventsnap/models/event_model.dart';
import 'package:eventsnap/models/ticket_type_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// ── Providers ─────────────────────────────────────────────────────────────────

/// All events owned by current organizer
final myEventsProvider = FutureProvider<List<EventModel>>((ref) {
  return ref.watch(organizerRepositoryProvider).getMyEvents();
});

/// Ticket types for a specific event
final ticketTypesProvider = FutureProvider.family<List<TicketTypeModel>, String>((ref, eventId) {
  return ref.watch(organizerRepositoryProvider).getTicketTypes(eventId);
});

/// Bookings list for a specific event (attendees tab)
final eventBookingsProvider = FutureProvider.family<List<BookingModel>, String>((ref, eventId) {
  return ref.watch(organizerRepositoryProvider).getEventBookings(eventId);
});

/// Recent attendees across all events
final recentAttendeesProvider = FutureProvider<List<BookingModel>>((ref) {
  return ref.watch(organizerRepositoryProvider).getRecentAttendees();
});

/// Scanner stats for an event
final eventStatsProvider = FutureProvider.family<Map<String, int>, String>((ref, eventId) {
  return ref.watch(organizerRepositoryProvider).getEventStats(eventId);
});

/// Dashboard stats (total revenue, active events)
final organizerDashboardStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final repo = ref.watch(organizerRepositoryProvider);
  final revenue = await repo.getTotalRevenue();
  final events = await repo.getMyEvents();
  final activeEventsCount = events.where((e) => e.status == 'published').length;
  return {
    'total_revenue': revenue,
    'active_events': activeEventsCount,
  };
});

// ── Controller ────────────────────────────────────────────────────────────────

final organizerControllerProvider = Provider<OrganizerController>((ref) {
  return OrganizerController(ref: ref);
});

class OrganizerController {
  final Ref ref;
  OrganizerController({required this.ref});

  OrganizerRepository get _repo => ref.read(organizerRepositoryProvider);

  /// Create event and ticket types in one call
  Future<EventModel> createEventWithTickets({
    required String title,
    required String description,
    required String venue,
    DateTime? eventDate,
    File? posterFile,
    String category = 'general',
    int maxCapacity = 500,
    List<Map<String, dynamic>> ticketTypes = const [],
  }) async {
    String finalPosterUrl = '';
    if (posterFile != null) {
      finalPosterUrl = await _repo.uploadPoster(posterFile);
    }

    final event = await _repo.createEvent(
      title: title,
      description: description,
      venue: venue,
      eventDate: eventDate,
      posterUrl: finalPosterUrl,
      category: category,
      maxCapacity: maxCapacity,
    );

    for (final tt in ticketTypes) {
      await _repo.createTicketType(
        eventId: event.id,
        name: tt['name'],
        price: tt['price'],
        description: tt['description'] ?? '',
        benefits: List<String>.from(tt['benefits'] ?? []),
        maxQuantity: tt['max_quantity'] ?? 100,
      );
    }

    ref.invalidate(myEventsProvider);
    return event;
  }

  /// Publish a draft event
  Future<void> publishEvent(String eventId) async {
    await _repo.publishEvent(eventId);
    ref.invalidate(myEventsProvider);
  }

  /// Validate QR code and perform check-in
  /// Returns the attendee's name and ticket type on success.
  /// Throws 'ALREADY_CHECKED_IN' or 'INVALID_QR' on failure.
  Future<Map<String, String>> performCheckIn(String qrCode, String eventId) async {
    final booking = await _repo.validateQrCode(qrCode);
    if (booking == null) throw Exception('INVALID_QR');

    await _repo.checkIn(bookingId: booking.id, eventId: eventId);

    ref.invalidate(eventStatsProvider(eventId));

    return {
      'attendeeName': booking.attendeeName ?? 'Unknown',
      'ticketType': booking.ticketTypeName ?? 'General',
    };
  }
}
