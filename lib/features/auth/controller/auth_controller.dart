import 'package:eventsnap/core/providers/supabase_providers.dart';
import 'package:eventsnap/features/auth/repository/auth_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final authControllerProvider = NotifierProvider<AuthController, bool>(() {
  return AuthController();
});

final authStateChangeProvider = StreamProvider((ref) {
  final authController = ref.watch(authControllerProvider.notifier);
  return authController.authStateChange;
});

final userProfileProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  final supabase = ref.watch(supabaseClientProvider);
  final user = supabase.auth.currentUser;
  if (user == null) return null;
  final data = await supabase.from('profiles').select().eq('id', user.id).maybeSingle();
  return data;
});

class AuthController extends Notifier<bool> {
  AuthRepository get _authRepository => ref.read(authRepositoryProvider);

  @override
  bool build() => false; // false = not loading

  Stream<AuthState> get authStateChange => _authRepository.authStateChange;

  // ── Email Sign In ────────────────────────────────────────────────────────
  Future<String?> signInWithEmail({
    required String email,
    required String password,
    required BuildContext context,
  }) async {
    state = true;
    try {
      await _authRepository.signInWithEmail(email: email, password: password);
      return null; // success
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'An unexpected error occurred. Please try again.';
    } finally {
      state = false;
    }
  }

  // ── Email Sign Up ────────────────────────────────────────────────────────
  Future<String?> signUpWithEmail({
    required String name,
    required String email,
    required String password,
    required BuildContext context,
  }) async {
    state = true;
    try {
      final response = await _authRepository.signUpWithEmail(
        email: email,
        password: password,
        name: name,
      );
      if (response.user == null) {
        return 'CONFIRM_EMAIL';
      }
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'An unexpected error occurred. Please try again.';
    } finally {
      state = false;
    }
  }

  // ── Password Reset ───────────────────────────────────────────────────────
  Future<String?> sendPasswordReset(String email) async {
    state = true;
    try {
      await _authRepository.sendPasswordResetEmail(email);
      return null;
    } on AuthException catch (e) {
      return e.message;
    } finally {
      state = false;
    }
  }

  // ── Google OAuth ─────────────────────────────────────────────────────────
  void signInWithGoogle() async {
    state = true;
    await _authRepository.signInWithGoogle();
    state = false;
  }

  Future<void> updateUserProfile({required String name, required String bio, required String avatarUrl}) async {
    state = true;
    try {
      final supabase = ref.read(supabaseClientProvider);
      final user = supabase.auth.currentUser;
      if (user != null) {
        await supabase.from('profiles').update({
          'name': name,
          'bio': bio,
          'avatar_url': avatarUrl,
        }).eq('id', user.id);
        ref.invalidate(userProfileProvider);
      }
    } catch (e) {
      debugPrint('Error updating profile: $e');
    } finally {
      state = false;
    }
  }

  void logout() async {
    _authRepository.logOut();
  }
}
