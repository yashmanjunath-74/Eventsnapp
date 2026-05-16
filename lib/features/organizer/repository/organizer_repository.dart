import 'dart:io';
import 'package:eventsnap/core/providers/supabase_providers.dart';
import 'package:eventsnap/models/booking_model.dart';
import 'package:eventsnap/models/check_in_model.dart';
import 'package:eventsnap/models/event_model.dart';
import 'package:eventsnap/models/ticket_type_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final organizerRepositoryProvider = Provider((ref) => OrganizerRepository(
      supabase: ref.watch(supabaseClientProvider),
    ));

class OrganizerRepository {
  final SupabaseClient _supabase;
  OrganizerRepository({required SupabaseClient supabase}) : _supabase = supabase;

  String get _currentUserId => _supabase.auth.currentUser!.id;

  // ── EVENTS ───────────────────────────────────────────────────────────────

  /// Get all events owned by the current organizer
  Future<List<EventModel>> getMyEvents() async {
    final data = await _supabase
        .from('events')
        .select()
        .eq('organizer_id', _currentUserId)
        .order('created_at', ascending: false);

    return (data as List).map((e) => EventModel.fromMap(e)).toList();
  }

  /// Upload poster to Supabase storage and return public URL
  Future<String> uploadPoster(File file) async {
    final fileName = '${const Uuid().v4()}.jpg';
    final path = '$_currentUserId/$fileName';
    await _supabase.storage.from('event-posters').upload(path, file);
    return _supabase.storage.from('event-posters').getPublicUrl(path);
  }

  /// Create a new event (draft by default)
  Future<EventModel> createEvent({
    required String title,
    required String description,
    required String venue,
    DateTime? eventDate,
    String posterUrl = '',
    String category = 'general',
    int maxCapacity = 500,
  }) async {
    final data = await _supabase.from('events').insert({
      'organizer_id': _currentUserId,
      'title': title,
      'description': description,
      'venue': venue,
      'event_date': eventDate?.toIso8601String(),
      'poster_url': posterUrl,
      'status': 'draft',
      'category': category,
      'max_capacity': maxCapacity,
    }).select().single();

    return EventModel.fromMap(data);
  }

  /// Update existing event fields
  Future<EventModel> updateEvent(String eventId, Map<String, dynamic> fields) async {
    final data = await _supabase
        .from('events')
        .update(fields)
        .eq('id', eventId)
        .eq('organizer_id', _currentUserId)
        .select()
        .single();

    return EventModel.fromMap(data);
  }

  /// Publish a draft event
  Future<void> publishEvent(String eventId) async {
    await _supabase
        .from('events')
        .update({'status': 'published'})
        .eq('id', eventId)
        .eq('organizer_id', _currentUserId);
  }

  /// Mark event as ended
  Future<void> endEvent(String eventId) async {
    await _supabase
        .from('events')
        .update({'status': 'ended'})
        .eq('id', eventId)
        .eq('organizer_id', _currentUserId);
  }

  // ── TICKET TYPES ─────────────────────────────────────────────────────────

  Future<List<TicketTypeModel>> getTicketTypes(String eventId) async {
    final data = await _supabase
        .from('ticket_types')
        .select()
        .eq('event_id', eventId);

    return (data as List).map((t) => TicketTypeModel.fromMap(t)).toList();
  }

  Future<TicketTypeModel> createTicketType({
    required String eventId,
    required String name,
    required double price,
    String description = '',
    List<String> benefits = const [],
    int maxQuantity = 100,
  }) async {
    final data = await _supabase.from('ticket_types').insert({
      'event_id': eventId,
      'name': name,
      'price': price,
      'description': description,
      'benefits': benefits,
      'max_quantity': maxQuantity,
    }).select().single();

    return TicketTypeModel.fromMap(data);
  }

  // ── ATTENDEES & BOOKINGS ─────────────────────────────────────────────────

  /// Get all confirmed bookings for a specific event
  Future<List<BookingModel>> getEventBookings(String eventId) async {
    final data = await _supabase
        .from('bookings')
        .select('*, profiles(name, email, avatar_url), ticket_types(name, price)')
        .eq('event_id', eventId)
        .eq('status', 'confirmed')
        .order('created_at', ascending: false);

    return (data as List).map((b) => BookingModel.fromMap(b)).toList();
  }

  /// Get recent attendees across all events owned by this organizer
  Future<List<BookingModel>> getRecentAttendees() async {
    // We join events to filter by organizer_id
    final data = await _supabase
        .from('bookings')
        .select('*, events!inner(organizer_id), profiles(name, avatar_url), ticket_types(name), check_ins(id)')
        .eq('events.organizer_id', _currentUserId)
        .eq('status', 'confirmed')
        .order('created_at', ascending: false)
        .limit(20);

    return (data as List).map((b) => BookingModel.fromMap(b)).toList();
  }

  // ── CHECK-INS / QR SCANNER ───────────────────────────────────────────────

  /// Validate a QR code and return booking info
  Future<BookingModel?> validateQrCode(String qrCode) async {
    final data = await _supabase
        .from('bookings')
        .select('*, profiles(name, avatar_url), ticket_types(name)')
        .ilike('qr_code', '$qrCode%')
        .eq('status', 'confirmed')
        .maybeSingle();

    if (data == null) return null;

    // Check if already checked in
    final existing = await _supabase
        .from('check_ins')
        .select()
        .eq('booking_id', data['id'])
        .maybeSingle();

    if (existing != null) {
      throw Exception('ALREADY_CHECKED_IN');
    }

    return BookingModel.fromMap(data);
  }

  /// Record a successful check-in
  Future<CheckInModel> checkIn({
    required String bookingId,
    required String eventId,
  }) async {
    final data = await _supabase.from('check_ins').insert({
      'booking_id': bookingId,
      'event_id': eventId,
      'checked_in_by': _currentUserId,
    }).select().single();

    return CheckInModel.fromMap(data);
  }

  /// Get check-in stats for an event
  Future<Map<String, int>> getEventStats(String eventId) async {
    final stats = await _supabase
        .from('event_stats')
        .select()
        .eq('id', eventId)
        .maybeSingle();

    return {
      'total_tickets_sold': stats?['total_tickets_sold'] ?? 0,
      'total_checked_in': stats?['total_checked_in'] ?? 0,
      'remaining': ((stats?['max_capacity'] ?? 0) - (stats?['total_tickets_sold'] ?? 0)).clamp(0, 99999),
    };
  }

  // ── DASHBOARD ANALYTICS ──────────────────────────────────────────────────

  /// Get total revenue across all organizer events
  Future<double> getTotalRevenue() async {
    final data = await _supabase
        .from('event_stats')
        .select('total_revenue')
        .eq('organizer_id', _currentUserId);

    double total = 0;
    for (final row in data as List) {
      total += (row['total_revenue'] as num?)?.toDouble() ?? 0;
    }
    return total;
  }
}
