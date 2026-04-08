import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileService {
  ProfileService._();
  static final ProfileService instance = ProfileService._();

  SupabaseClient get _c => Supabase.instance.client;
  String get _uid => _c.auth.currentUser!.id;

  Future<Map<String, dynamic>?> fetchProfile() async {
    return await _c
        .from('profiles')
        .select()
        .eq('id', _uid)
        .maybeSingle();
  }

  Future<void> updateUsername(String username) async {
    await _c.from('profiles').update({'username': username}).eq('id', _uid);
  }

  Future<void> updateAvatarUrl(String url) async {
    await _c.from('profiles').update({'avatar_url': url}).eq('id', _uid);
  }

  /// Increments the streak counter by 1.
  Future<void> incrementStreak() async {
    final profile = await fetchProfile();
    final current = (profile?['streak'] as int?) ?? 0;
    await _c.from('profiles').update({'streak': current + 1}).eq('id', _uid);
  }
}
