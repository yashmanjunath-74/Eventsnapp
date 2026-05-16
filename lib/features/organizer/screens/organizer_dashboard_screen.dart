import 'package:eventsnap/features/organizer/widgets/attendees_tab.dart';
import 'package:eventsnap/features/organizer/widgets/events_tab.dart';
import 'package:eventsnap/features/organizer/widgets/insights_tab.dart';
import 'package:eventsnap/features/organizer/widgets/settings_tab.dart';
import 'package:flutter/material.dart';
import 'package:routemaster/routemaster.dart';

class OrganizerDashboardScreen extends StatefulWidget {
  const OrganizerDashboardScreen({super.key});

  @override
  State<OrganizerDashboardScreen> createState() => _OrganizerDashboardScreenState();
}

class _OrganizerDashboardScreenState extends State<OrganizerDashboardScreen> {
  int _currentIndex = 0;

  final List<Widget> _tabs = [
    const InsightsTab(),
    const EventsTab(),
    const AttendeesTab(),
    const SettingsTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            const CircleAvatar(
              radius: 18,
              backgroundImage: NetworkImage('https://i.pravatar.cc/100?u=organizer'),
            ),
            const SizedBox(width: 12),
            Text(
              _currentIndex == 0 ? 'Dashboard' : 'EventSnap',
              style: const TextStyle(
                color: Color(0xFF3730A3),
                fontFamily: 'Manrope',
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_rounded, color: Color(0xFF4B5563)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: _tabs,
      ),
      bottomNavigationBar: _buildBottomNav(),
      floatingActionButton: _buildFAB(),
    );
  }

  Widget? _buildFAB() {
    if (_currentIndex == 0 || _currentIndex == 1) {
      return FloatingActionButton(
        onPressed: () => Routemaster.of(context).push('/create-event'),
        backgroundColor: const Color(0xFF4338CA),
        child: const Icon(Icons.add, color: Colors.white),
      );
    } else if (_currentIndex == 2) {
      return FloatingActionButton.extended(
        onPressed: () => Routemaster.of(context).push('/ticket-scanner'),
        backgroundColor: const Color(0xFF4338CA),
        icon: const Icon(Icons.qr_code_scanner_rounded, color: Colors.white),
        label: const Text('Scan Ticket', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      );
    }
    return null;
  }

  Widget _buildBottomNav() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, -4)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(0, Icons.insights_rounded, 'INSIGHTS'),
          _buildNavItem(1, Icons.calendar_today_rounded, 'EVENTS'),
          _buildNavItem(2, Icons.people_alt_rounded, 'ATTENDEES'),
          _buildNavItem(3, Icons.settings_rounded, 'SETTINGS'),
        ],
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    bool isActive = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFFEDE9FE) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isActive ? const Color(0xFF4338CA) : const Color(0xFF9CA3AF),
              size: 22,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                color: isActive ? const Color(0xFF4338CA) : const Color(0xFF9CA3AF),
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
