import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  SupabaseClient get _c => Supabase.instance.client;

  User?    get currentUser    => _c.auth.currentUser;
  Session? get currentSession => _c.auth.currentSession;
  Stream<AuthState> get onAuthStateChange => _c.auth.onAuthStateChange;

  String get userId => currentUser!.id;

  /// Returns the display name stored in user metadata, falling back to
  /// the part before @ in the email address.
  String get displayName {
    final meta = currentUser?.userMetadata;
    if (meta != null && meta['username'] != null) {
      return meta['username'] as String;
    }
    final email = currentUser?.email ?? '';
    return email.split('@').first;
  }

  Future<AuthResponse> signIn(String email, String password) =>
      _c.auth.signInWithPassword(email: email, password: password);

  Future<AuthResponse> signUp(
      String email, String password, String username) =>
      _c.auth.signUp(
        email: email,
        password: password,
        data: {'username': username},
      );

  Future<void> signOut() => _c.auth.signOut();

  Future<void> resetPassword(String email) =>
      _c.auth.resetPasswordForEmail(email);
}
