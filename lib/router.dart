import 'package:eventsnap/features/attendee/screens/attendee_dashboard_screen.dart';
import 'package:eventsnap/features/attendee/screens/ticket_details_screen.dart';
import 'package:eventsnap/features/auth/screens/login_screen.dart';
import 'package:eventsnap/features/auth/screens/signup_screen.dart';
import 'package:eventsnap/features/dashboard/screens/dashboard_selection_screen.dart';
import 'package:eventsnap/features/event/screens/booking_screen.dart';
import 'package:eventsnap/features/event/screens/event_detail_screen.dart';
import 'package:eventsnap/features/home/screens/home_screen.dart';
import 'package:eventsnap/features/organizer/screens/create_event_screen.dart';
import 'package:eventsnap/features/organizer/screens/organizer_dashboard_screen.dart';
import 'package:eventsnap/features/organizer/screens/ticket_scanner_screen.dart';
import 'package:flutter/material.dart';
import 'package:routemaster/routemaster.dart';

final loggedOutRoute = RouteMap(routes: {
  '/': (_) => const MaterialPage(child: LoginScreen()),
  '/signup': (_) => const MaterialPage(child: SignUpScreen()),
});

final loggedInRoute = RouteMap(routes: {
  '/': (_) => const MaterialPage(child: DashboardSelectionScreen()),
  '/signup': (_) => const MaterialPage(child: SignUpScreen()),
  '/login': (_) => const MaterialPage(child: LoginScreen()),
  '/create-event': (_) => const MaterialPage(child: CreateEventScreen()),
  '/home': (_) => const MaterialPage(child: HomeScreen()),
  '/organizer-dashboard': (_) => const MaterialPage(child: OrganizerDashboardScreen()),
  '/attendee-dashboard': (_) => const MaterialPage(child: AttendeeDashboardScreen()),
  '/ticket-details/:id': (routeData) {
    return MaterialPage(child: TicketDetailsScreen(bookingId: routeData.pathParameters['id'] ?? ''));
  },
  '/event-detail/:id': (routeData) {
    return MaterialPage(child: EventDetailScreen(eventId: routeData.pathParameters['id'] ?? ''));
  },
  '/booking/:id': (routeData) {
    return MaterialPage(child: BookingScreen(eventId: routeData.pathParameters['id'] ?? ''));
  },
  '/ticket-scanner': (_) => const MaterialPage(child: TicketScannerScreen()),
});
