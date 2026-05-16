import 'package:eventsnap/core/providers/supabase_providers.dart';
import 'package:eventsnap/models/booking_model.dart';
import 'package:eventsnap/models/event_model.dart';
import 'package:eventsnap/models/ticket_type_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final attendeeRepositoryProvider = Provider((ref) => AttendeeRepository(
      supabase: ref.watch(supabaseClientProvider),
    ));

class AttendeeRepository {
  final SupabaseClient _supabase;
  AttendeeRepository({required SupabaseClient supabase}) : _supabase = supabase;

  // ── Browse published events ──────────────────────────────────────────────
  Future<List<EventModel>> getPublishedEvents({String? category}) async {
    var query = _supabase
        .from('events')
        .select()
        .eq('status', 'published')
        .order('event_date', ascending: true);

    if (category != null && category.isNotEmpty) {
      query = _supabase
          .from('events')
          .select()
          .eq('status', 'published')
          .eq('category', category)
          .order('event_date', ascending: true);
    }

    final data = await query;
    return (data as List).map((e) => EventModel.fromMap(e)).toList();
  }

  // ── Get a single event by ID ─────────────────────────────────────────────
  Future<EventModel?> getEventById(String eventId) async {
    final data = await _supabase
        .from('events')
        .select()
        .eq('id', eventId)
        .maybeSingle();

    if (data == null) return null;
    return EventModel.fromMap(data);
  }

  // ── Fetch ticket types for an event ──────────────────────────────────────
  Future<List<TicketTypeModel>> getTicketTypes(String eventId) async {
    final response = await _supabase
        .from('ticket_types')
        .select()
        .eq('event_id', eventId)
        .order('price', ascending: true);
    return (response as List).map((m) => TicketTypeModel.fromMap(m)).toList();
  }

  // ── Get attendee's bookings (Tickets tab) ────────────────────────────────
  Future<List<BookingModel>> getMyBookings() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return [];

    final data = await _supabase
        .from('bookings')
        .select('*, events(title, poster_url, event_date, venue), ticket_types(name, price)')
        .eq('attendee_id', userId)
        .eq('status', 'confirmed')
        .order('created_at', ascending: false);

    return (data as List).map((b) => BookingModel.fromMap(b)).toList();
  }

  // ── Create a booking ─────────────────────────────────────────────────────
  Future<BookingModel?> createBooking({
    required String eventId,
    required String ticketTypeId,
    required int quantity,
    required double totalAmount,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('Not authenticated');

    if (eventId == 'dummy') {
      await Future.delayed(const Duration(seconds: 1));
      return BookingModel(
        id: 'dummy_booking_id',
        attendeeId: userId,
        eventId: 'dummy',
        ticketTypeId: ticketTypeId,
        quantity: quantity,
        totalAmount: totalAmount,
        status: 'confirmed',
        qrCode: 'dummy_qr_code',
        createdAt: DateTime.now(),
      );
    }

    final data = await _supabase.from('bookings').insert({
      'attendee_id': userId,
      'event_id': eventId,
      'ticket_type_id': ticketTypeId,
      'quantity': quantity,
      'total_amount': totalAmount,
      'status': 'confirmed',
    }).select().single();

    return BookingModel.fromMap(data);
  }

  // ── Search events by keyword ─────────────────────────────────────────────
  Future<List<EventModel>> searchEvents(String query) async {
    final data = await _supabase
        .from('events')
        .select()
        .eq('status', 'published')
        .ilike('title', '%$query%')
        .order('event_date', ascending: true);

    return (data as List).map((e) => EventModel.fromMap(e)).toList();
  }

  // ── Real-time stream of published events ─────────────────────────────────
  Stream<List<EventModel>> watchPublishedEvents() {
    return _supabase
        .from('events')
        .stream(primaryKey: ['id'])
        .eq('status', 'published')
        .order('event_date', ascending: true)
        .map((data) => data.map((e) => EventModel.fromMap(e)).toList());
  }
}
