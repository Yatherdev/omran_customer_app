import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/env.dart';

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
  /// Dev bypass: the whitelisted number skips SMS entirely.
  Future<void> sendOtp(String phone) async {
    if (_isDevBypass(phone)) return;
    return _client.auth.signInWithOtp(phone: phone);
  }

  Future<AuthResponse> verifyOtp(String phone, String token) async {
    if (_isDevBypass(phone)) {
      if (token != Env.devBypassPassword) {
        throw const AuthException('الكود غير صحيح');
      }
      return _client.auth.signInWithPassword(
        email: Env.devBypassEmail,
        password: token,
      );
    }
    return _client.auth.verifyOTP(
      type: OtpType.sms,
      phone: phone,
      token: token,
    );
  }

  bool _isDevBypass(String phone) =>
      Env.devBypassEnabled && phone == Env.devBypassPhone;

  /// Email + password sign-in (alternative to phone OTP).
  Future<AuthResponse> signInWithEmail(String email, String password) =>
      _client.auth.signInWithPassword(email: email, password: password);

  /// Deep link the email confirmation redirects back into the app.
  /// Must be whitelisted in Supabase -> Authentication -> URL Configuration.
  static const String emailRedirectTo = 'omran://auth-callback';

  /// Email + password sign-up. The handle_new_user trigger creates the
  /// customer profile; full_name/area are collected on /profile next.
  Future<AuthResponse> signUpWithEmail(String email, String password) =>
      _client.auth.signUp(
        email: email,
        password: password,
        emailRedirectTo: emailRedirectTo,
        data: const {'kind': 'customer'},
      );

  /// بياناتي: request an OTP on a NEW phone number. The number is only
  /// saved after [confirmPhoneChange] verifies the code.
  Future<void> requestPhoneChange(String phone) =>
      _client.auth.updateUser(UserAttributes(phone: phone));

  /// بياناتي: verify the phone-change OTP.
  Future<void> confirmPhoneChange(String phone, String token) =>
      _client.auth.verifyOTP(
        type: OtpType.phoneChange,
        phone: phone,
        token: token,
      );

  Future<void> signOut() => _client.auth.signOut();

  /// Returns the caller's profile row, or null when it does not exist yet.
  Future<Map<String, dynamic>?> fetchProfile() async {
    final userId = currentUserId;
    if (userId == null) return null;
    final row = await _client
        .from('profiles')
        .select(
            'id, kind, full_name, phone, area, email, birth_date, language, notification_prefs')
        .eq('id', userId)
        .maybeSingle();
    return row;
  }

  /// بياناتي page: name, email, birth date. Phone changes go through the
  /// OTP flow, never a plain update.
  Future<void> saveAccountDetails({
    required String fullName,
    String? email,
    String? birthDateIso,
  }) async {
    final userId = currentUserId;
    if (userId == null) return;
    await _client.from('profiles').update({
      'full_name': fullName,
      'email': email,
      'birth_date': birthDateIso,
    }).eq('id', userId);
  }

  /// Persists language + notification switches on the profile row.
  Future<void> savePreferences({
    String? language,
    Map<String, bool>? notificationPrefs,
  }) async {
    final userId = currentUserId;
    if (userId == null) return;
    await _client.from('profiles').update({
      if (language != null) 'language': language,
      if (notificationPrefs != null) 'notification_prefs': notificationPrefs,
    }).eq('id', userId);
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
