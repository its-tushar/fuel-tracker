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

  Future<void> resetPasswordForEmail(String email) async {
    _ensureConfigured();
    await _client.auth.resetPasswordForEmail(email.trim());
  }

  /// Deletes the signed-in user's own fuel/service rows (RLS already scopes
  /// these to the caller, so no elevated privileges are needed for this
  /// part) and signs them out. This does NOT delete the underlying
  /// auth.users record -- Supabase's client-side publishable key cannot do
  /// that. Deploy the Edge Function in supabase/functions/delete-account/
  /// (which uses the service-role key server-side) and call it here via
  /// `_client.functions.invoke('delete-account')` once that's deployed to
  /// complete full account erasure.
  Future<void> deleteAccountData() async {
    _ensureConfigured();
    final userId = currentUser?.id;
    if (userId == null) return;
    await _client.from('fuel_logs').delete().eq('user_id', userId);
    await _client.from('service_records').delete().eq('user_id', userId);
    await signOut();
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
