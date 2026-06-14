import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_config.dart';

class AuthService {
  bool get isConfigured => AppConfig.hasSupabaseConfig;

  SupabaseClient get _client => Supabase.instance.client;

  User? get currentUser => isConfigured ? _client.auth.currentUser : null;

  Stream<AuthState> get authStateChanges =>
      isConfigured ? _client.auth.onAuthStateChange : const Stream<AuthState>.empty();

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    _ensureConfigured();
    await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    _ensureConfigured();
    await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'display_name': name.trim()},
    );
  }

  String get displayName {
    final metadata = currentUser?.userMetadata;
    return metadata?['display_name'] ?? currentUser?.email?.split('@')[0] ?? 'Driver';
  }

  Future<void> updateDisplayName(String name) async {
    _ensureConfigured();
    await _client.auth.updateUser(
      UserAttributes(data: {'display_name': name.trim()}),
    );
  }

  Future<void> signOut() async {
    _ensureConfigured();
    await _client.auth.signOut();
  }

  void _ensureConfigured() {
    if (!isConfigured) {
      throw StateError(
        'Supabase is not configured. Run the app with SUPABASE_URL and '
        'SUPABASE_PUBLISHABLE_KEY dart defines.',
      );
    }
  }
}
