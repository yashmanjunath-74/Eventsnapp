import 'package:eventsnap/features/attendee/controller/attendee_controller.dart';
import 'package:eventsnap/models/event_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:routemaster/routemaster.dart';

class BookingScreen extends ConsumerStatefulWidget {
  final String eventId;
  const BookingScreen({super.key, required this.eventId});

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  final Map<String, int> _counts = {};
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final eventAsync = ref.watch(eventDetailProvider(widget.eventId));
    final ticketTypesAsync = ref.watch(attendeeTicketTypesProvider(widget.eventId));

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF111827)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'EventSnap',
          style: TextStyle(
            color: Color(0xFF3730A3),
            fontWeight: FontWeight.bold,
            fontSize: 22,
            fontFamily: 'Manrope',
          ),
        ),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.smart_toy_outlined, color: Color(0xFF4B5563))),
          const CircleAvatar(
            radius: 16,
            backgroundImage: NetworkImage('https://i.pravatar.cc/150?u=a042581f4e29026704d'),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: eventAsync.when(
        data: (event) {
          if (event == null) return const Center(child: Text('Event not found'));
          return ticketTypesAsync.when(
            data: (types) {
              if (types.isEmpty) {
                return const Center(
                  child: Text(
                    'No tickets available for this event.',
                    style: TextStyle(fontSize: 16, color: Color(0xFF6B7280)),
                  ),
                );
              }

              double total = 0;
              for (var t in types) {
                total += (_counts[t.id] ?? 0) * t.price;
              }

              return Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildStepper(),
                          const SizedBox(height: 32),
                          _buildEventHeaderCard(event),
                          const SizedBox(height: 32),
                          const Text(
                            'SELECT ADMISSION',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF4B5563), letterSpacing: 1),
                          ),
                          const SizedBox(height: 16),
                          ...types.map((t) {
                            final isVip = t.name.toLowerCase().contains('vip') || t.name.toLowerCase().contains('premium');
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 20),
                              child: _buildAdmissionCard(
                                title: t.name,
                                price: t.price,
                                badge: isVip ? 'PREMIUM EXPERIENCE' : null,
                                benefits: isVip ? t.benefits : null,
                                description: t.description,
                                count: _counts[t.id] ?? 0,
                                onChanged: (val) => setState(() => _counts[t.id] = val),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                  _buildStickyFooter(total, types),
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Error loading tickets: $err')),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }

  Widget _buildStepper() {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(color: Color(0xFF4F46E5), shape: BoxShape.circle),
          alignment: Alignment.center,
          child: const Text('1', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(width: 12),
        const Text('Tickets', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF111827))),
        const SizedBox(width: 12),
        Expanded(child: Container(height: 1, color: const Color(0xFFE5E7EB))),
        const SizedBox(width: 12),
        Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(color: Color(0xFFF3F4F6), shape: BoxShape.circle),
          alignment: Alignment.center,
          child: const Text('2', style: TextStyle(color: Color(0xFF9CA3AF), fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  Widget _buildEventHeaderCard(EventModel event) {
    final imageUrl = event.posterUrl.isNotEmpty ? event.posterUrl : 'https://images.unsplash.com/photo-1492684223066-81342ee5ff30?ixlib=rb-1.2.1&auto=format&fit=crop&w=100&q=80';
    final dateStr = event.eventDate != null ? '${event.eventDate!.month}/${event.eventDate!.day}/${event.eventDate!.year}' : 'TBD';
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20)],
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              imageUrl,
              height: 80,
              width: 80,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF111827))),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 14, color: Color(0xFF6B7280)),
                    const SizedBox(width: 6),
                    Text(dateStr, style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13)),
                    const SizedBox(width: 12),
                    const Icon(Icons.location_on, size: 14, color: Color(0xFF6B7280)),
                    const SizedBox(width: 6),
                    Expanded(child: Text(event.venue, style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13), overflow: TextOverflow.ellipsis)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdmissionCard({
    required String title,
    required double price,
    String? badge,
    List<String>? benefits,
    String? description,
    String? limitText,
    required int count,
    required Function(int) onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (badge != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: const Color(0xFFCFFAFE), borderRadius: BorderRadius.circular(8)),
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Text(badge, style: const TextStyle(color: Color(0xFF0891B2), fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF111827))),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('\$${price.toInt()}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF3730A3))),
                  const Text('PER PERSON', style: TextStyle(fontSize: 10, color: Color(0xFF6B7280), fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (benefits != null)
            ...benefits.map((b) => Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF6366F1), size: 18),
                      const SizedBox(width: 12),
                      Text(b, style: const TextStyle(color: Color(0xFF4B5563), fontSize: 15)),
                    ],
                  ),
                )),
          if (description != null)
            Text(description, style: const TextStyle(color: Color(0xFF4B5563), fontSize: 15, height: 1.5)),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (limitText != null)
                Text(limitText, style: const TextStyle(color: Color(0xFF6366F1), fontWeight: FontWeight.bold, fontSize: 14))
              else
                const Text('Standard Admission', style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 14)),
              Container(
                decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(30)),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove, size: 18),
                      onPressed: count > 0 ? () => onChanged(count - 1) : null,
                      color: const Color(0xFF4F46E5),
                    ),
                    SizedBox(
                      width: 20,
                      child: Text('$count', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add, size: 18),
                      onPressed: () => onChanged(count + 1),
                      color: const Color(0xFF4F46E5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStickyFooter(double total, List<dynamic> types) {
    String selectedText = '';
    for (var t in types) {
      final count = _counts[t.id] ?? 0;
      if (count > 0) {
        if (selectedText.isNotEmpty) selectedText += ' + ';
        selectedText += '${count}x ${t.name}';
      }
    }
    if (selectedText.isEmpty) selectedText = 'None';

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, -5))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('SUBTOTAL', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF9CA3AF), letterSpacing: 1)),
                  const SizedBox(height: 4),
                  Text('\$${total.toStringAsFixed(2)}', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF111827))),
                ],
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('SELECTED', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF9CA3AF), letterSpacing: 1)),
                    const SizedBox(height: 4),
                    Text(
                      selectedText,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF4F46E5)),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: (total > 0 && !_isLoading) ? _handleBooking : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4F46E5),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              child: _isLoading 
                ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Confirm Booking', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(width: 8),
                  Icon(Icons.check_circle_outline, size: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _handleBooking() async {
    final ticketTypes = ref.read(attendeeTicketTypesProvider(widget.eventId)).value;
    if (ticketTypes == null || ticketTypes.isEmpty) return;

    setState(() => _isLoading = true);
    try {
      for (final t in ticketTypes) {
        final count = _counts[t.id] ?? 0;
        if (count > 0) {
          await ref.read(attendeeControllerProvider).bookTicket(
            eventId: widget.eventId,
            ticketTypeId: t.id,
            quantity: count,
            totalAmount: count * t.price,
          );
        }
      }

      // Refresh bookings
      ref.invalidate(myBookingsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Booking Confirmed!'), backgroundColor: Colors.green));
        Routemaster.of(context).push('/attendee-dashboard');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Booking failed: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}
