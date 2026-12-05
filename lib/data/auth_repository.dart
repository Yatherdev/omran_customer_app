import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Single place that talks to Supabase Auth and the profiles table.
/// Repositories stay thin; screens never call Supabase directly.
class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  SupabaseClient get client => _client;

  Stream<AuthState> get authStates => _client.auth.onAuthStateChange;

  String? get currentUserId => _client.auth.currentUser?.id;

  bool get isSignedIn => _client.auth.currentSession != null;

  /// Sends the SMS OTP. [phone] must be E.164, e.g. +201012345678.
  Future<void> sendOtp(String phone) {
    return _client.auth.signInWithOtp(phone: phone);
  }

  Future<AuthResponse> verifyOtp(String phone, String token) {
    return _client.auth.verifyOTP(
      type: OtpType.sms,
      phone: phone,
      token: token,
    );
  }

  Future<void> signOut() => _client.auth.signOut();

  /// Returns the caller's profile row, or null when it does not exist yet.
  Future<Map<String, dynamic>?> fetchProfile() async {
    final userId = currentUserId;
    if (userId == null) return null;
    final row = await _client
        .from('profiles')
        .select('id, kind, full_name, phone, area')
        .eq('id', userId)
        .maybeSingle();
    return row;
  }

  /// Saves the short post-signup profile (name + area, C2).
  Future<void> saveProfile({required String fullName, String? area}) async {
    final userId = currentUserId;
    if (userId == null) return;
    await _client
        .from('profiles')
        .update({'full_name': fullName, 'area': area})
        .eq('id', userId);
  }
}

final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(supabaseClientProvider)),
);

/// Emits on every auth change (sign in, sign out, token refresh).
final authStateProvider = StreamProvider<AuthState>(
  (ref) => ref.watch(authRepositoryProvider).authStates,
);

/// The signed-in user's profile. Null while loading or signed out.
final profileProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  ref.watch(authStateProvider);
  return ref.watch(authRepositoryProvider).fetchProfile();
});
