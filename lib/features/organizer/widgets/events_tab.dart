import 'package:eventsnap/features/organizer/controller/organizer_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class EventsTab extends ConsumerWidget {
  const EventsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventsAsync = ref.watch(myEventsProvider);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAIBanner(),
          const SizedBox(height: 24),
          _buildStatusTabs(),
          const SizedBox(height: 24),
          const SizedBox(height: 24),
          eventsAsync.when(
            data: (events) {
              if (events.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text('No events created yet.', style: TextStyle(color: Colors.grey)),
                  ),
                );
              }
              return Column(
                children: events.map((event) {
                  final dateStr = event.eventDate != null 
                    ? '${event.eventDate!.month}/${event.eventDate!.day}/${event.eventDate!.year}' 
                    : 'No Date';
                  final imageUrl = event.posterUrl.isNotEmpty 
                    ? event.posterUrl 
                    : 'https://images.unsplash.com/photo-1492684223066-81342ee5ff30?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80';
                  
                  if (event.isEnded) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: _buildSmallPastEventCard(
                        event.title,
                        dateStr,
                        'N/A', // rating
                        imageUrl,
                      ),
                    );
                  }
                  
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: _buildEventCard(
                      event.title,
                      dateStr,
                      'See Dashboard',
                      imageUrl,
                      status: event.status.toUpperCase(),
                      isDraft: event.isDraft,
                    ),
                  );
                }).toList(),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Error: $err')),
          ),
          const SizedBox(height: 100), // FAB space
        ],
      ),
    );
  }

  Widget _buildAIBanner() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF4338CA),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.bolt_rounded, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text(
                'AI INSIGHTS',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            '2,480 Active Attendees',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Engagement is up 12% this week. "Tech Summit 2024" is trending in your region.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusTabs() {
    return Row(
      children: [
        _buildStatusChip('Active (3)', true),
        const SizedBox(width: 12),
        _buildStatusChip('Drafts (2)', false),
        const SizedBox(width: 12),
        _buildStatusChip('Past (14)', false),
      ],
    );
  }

  Widget _buildStatusChip(String label, bool isActive) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF4338CA) : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: isActive ? Colors.white : const Color(0xFF6B7280),
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEventCard(String title, String date, String stats, String imageUrl, {required String status, String? capacity, bool isDraft = false}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                child: Image.network(imageUrl, height: 180, width: double.infinity, fit: BoxFit.cover),
              ),
              Positioned(
                top: 16,
                left: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: status == 'LIVE' ? const Color(0xFF10B981) : const Color(0xFFF97316),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    status,
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              if (capacity != null)
                Positioned(
                  top: 16,
                  left: 65,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      capacity,
                      style: const TextStyle(color: Color(0xFF4338CA), fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
                        maxLines: 2,
                      ),
                    ),
                    const Icon(Icons.more_vert, color: Color(0xFF6B7280)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.calendar_today_rounded, size: 14, color: Color(0xFF6B7280)),
                    const SizedBox(width: 6),
                    Text(date, style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13)),
                    const SizedBox(width: 16),
                    if (isDraft)
                      const Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 14, color: Color(0xFF4338CA)),
                          SizedBox(width: 6),
                          Text('Continue Editing', style: TextStyle(color: Color(0xFF4338CA), fontSize: 13, fontWeight: FontWeight.bold)),
                        ],
                      )
                    else ...[
                      const Icon(Icons.people_alt_rounded, size: 14, color: Color(0xFF6B7280)),
                      const SizedBox(width: 6),
                      Text(stats, style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13)),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallPastEventCard(String title, String date, String rating, String imageUrl) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(imageUrl, height: 80, width: 80, fit: BoxFit.cover),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text('ENDED', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF6B7280))),
                ),
                const SizedBox(height: 6),
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF111827))),
                Text(date, style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.stars_rounded, color: Color(0xFF6366F1), size: 16),
                    const SizedBox(width: 4),
                    Text(rating, style: const TextStyle(color: Color(0xFF6366F1), fontWeight: FontWeight.bold, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.more_vert, color: Color(0xFF6B7280)),
        ],
      ),
    );
  }
}
