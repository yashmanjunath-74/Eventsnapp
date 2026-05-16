import 'package:eventsnap/core/theme/pallete.dart';
import 'package:eventsnap/features/auth/controller/auth_controller.dart';
import 'package:eventsnap/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:routemaster/routemaster.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // UI TESTING MODE: Initialize with dummy values to avoid crash
  try {
    await Supabase.initialize(
      url: 'https://ososvnezzjhyzsdavdrp.supabase.co',
      anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im9zb3N2bmV6empoeXpzZGF2ZHJwIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzcwMTMxNDMsImV4cCI6MjA5MjU4OTE0M30.4g09e4C9uh3HEoaOFMN0aguKbJ2dC60uG-dlkpL1Mn8',
    );
  } catch (e) {
    debugPrint('Supabase init failed (expected in Mock Mode): $e');
  }

  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Set to true to bypass auth during UI development
    const isUiTesting = false;

    return ref.watch(authStateChangeProvider).when(
      data: (data) => MaterialApp.router(
        debugShowCheckedModeBanner: false,
        title: 'EventSnap',
        theme: Pallete.lightModeAppTheme,
        darkTheme: Pallete.darkModeAppTheme,
        themeMode: ThemeMode.dark,
        routerDelegate: RoutemasterDelegate(
          routesBuilder: (context) {
            if (data.session != null) {
              return loggedInRoute;
            }
            return loggedOutRoute;
          },
        ),
        routeInformationParser: const RoutemasterParser(),
      ),
      error: (error, stackTrace) => MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text(error.toString()),
          ),
        ),
      ),
      loading: () => const MaterialApp(
        home: Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      ),
    );
  }
}
