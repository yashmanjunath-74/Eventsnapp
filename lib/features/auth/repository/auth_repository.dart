import 'package:eventsnap/core/providers/supabase_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final authRepositoryProvider = Provider((ref) => AuthRepository(
      supabase: ref.watch(supabaseClientProvider),
    ));

class AuthRepository {
  final SupabaseClient _supabase;
  AuthRepository({required SupabaseClient supabase}) : _supabase = supabase;

  Stream<AuthState> get authStateChange => _supabase.auth.onAuthStateChange;

  // ── Email / Password Sign In ─────────────────────────────────────────────
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return await _supabase.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  // ── Email / Password Sign Up ─────────────────────────────────────────────
  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    required String name,
  }) async {
    final response = await _supabase.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': name},
    );

    // Upsert profile — no role stored, dashboard chosen at runtime
    if (response.user != null) {
      await _supabase.from('profiles').upsert({
        'id': response.user!.id,
        'name': name,
        'email': email.trim(),
      });
    }

    return response;
  }

  // ── Password Reset ───────────────────────────────────────────────────────
  Future<void> sendPasswordResetEmail(String email) async {
    await _supabase.auth.resetPasswordForEmail(email.trim());
  }

  // ── Google OAuth ─────────────────────────────────────────────────────────
  Future<void> signInWithGoogle() async {
    await _supabase.auth.signInWithOAuth(OAuthProvider.google);
  }

  Future<void> logOut() async {
    await _supabase.auth.signOut();
  }
}
