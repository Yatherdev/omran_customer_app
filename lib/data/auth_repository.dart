import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/env.dart';
import '../core/error_log.dart';

/// Single place that talks to Supabase Auth and the profiles table.
/// Repositories stay thin; screens never call Supabase directly.
class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  SupabaseClient get client => _client;

  Stream<AuthState> get authStates => _client.auth.onAuthStateChange;

  String? get currentUserId => _client.auth.currentUser?.id;

  /// البريد المؤكد للحساب الحالي — null لو مفيش جلسة.
  String? get currentUserEmail => _client.auth.currentUser?.email;

  /// true لما الجلسة تقول إن الإيميل اتأكد فعلاً.
  bool get isEmailConfirmed =>
      _client.auth.currentUser?.emailConfirmedAt != null;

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

  /// Deep links for the email-confirm / reset / OAuth flows.
  /// The scheme is omran:// (the app's own).
  static const String confirmRedirectTo = 'omran://auth/confirm';
  static const String resetRedirectTo = 'omran://auth/reset';
  static const String oauthRedirectTo = 'omran://auth/callback';

  /// Email + password sign-up. The handle_new_user trigger creates the
  /// customer profile; full_name is collected at signup and passed through.
  Future<AuthResponse> signUpWithEmail(
    String email,
    String password, {
    String? fullName,
  }) =>
      _client.auth.signUp(
        email: email,
        password: password,
        emailRedirectTo: confirmRedirectTo,
        data: {
          'kind': 'customer',
          if (fullName != null && fullName.isNotEmpty) 'full_name': fullName,
        },
      );

  /// Verify the six-digit signup code.
  Future<AuthResponse> verifyEmailOtp(String email, String token) =>
      _client.auth.verifyOTP(type: OtpType.signup, token: token, email: email);

  /// Resend the signup code and restart its countdown on screen.
  Future<void> resendSignupOtp(String email) =>
      _client.auth.resend(type: OtpType.signup, email: email);

  /// Ask Supabase to mail a recovery link to [email].
  Future<void> sendPasswordReset(String email) =>
      _client.auth.resetPasswordForEmail(email, redirectTo: resetRedirectTo);

  /// True while the live session is a recovery session (password reset).
  /// The router must not bounce /auth/reset to /home while this is set.
  static bool recoverySessionActive = false;

  /// Email links carry token_hash — verify without the 6-digit code.
  /// Returns true on success.
  Future<bool> verifyEmailLink({
    required OtpType type,
    required String tokenHash,
  }) async {
    // العلم بيتظبط قبل التحقق: تغيير الجلسة بيوصل للراوتر قبل ما الدالة
    // ترجع، ولو اتأخر كان الراوتر ودّى العميل للرئيسية بدل شاشة الباسورد.
    if (type == OtpType.recovery) recoverySessionActive = true;
    try {
      await _client.auth.verifyOTP(
        type: type,
        tokenHash: tokenHash,
      );
      return true;
    } catch (e) {
      if (type == OtpType.recovery) recoverySessionActive = false;
      logError('auth_repository.verifyEmailLink', e);
      return false;
    }
  }

  /// Set the new password on the live recovery session.
  Future<UserResponse> updatePassword(String newPassword) async {
    final res = await _client.auth
        .updateUser(UserAttributes(password: newPassword));
    recoverySessionActive = false;
    return res;
  }

  /// تغيير كلمة السر من جوه الحساب. الباسورد الحالي بيتأكد بإعادة تسجيل
  /// دخول بنفس الحساب قبل ما الجديد يتحفظ - عشان حد ماسك تليفون مفتوح
  /// ما يغيّرش الباسورد من غير ما يعرف القديم.
  Future<void> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  }) async {
    await _client.auth.signInWithPassword(
      email: email,
      password: currentPassword,
    );
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  /// Sign out every session except this device after a reset.
  Future<void> signOutOtherSessions() =>
      _client.auth.signOut(scope: SignOutScope.others);

  /// Google / Facebook sign-in. Opens the system browser, never a web view.
  Future<void> signInWithProvider(OAuthProvider provider) =>
      _client.auth.signInWithOAuth(
        provider,
        redirectTo: oauthRedirectTo,
        authScreenLaunchMode: LaunchMode.externalApplication,
      );

  /// true لو الجلسة الحالية جاية من مزوّد خارجي (جوجل) مش إيميل وباسورد.
  bool get isSocialSession {
    final user = _client.auth.currentUser;
    if (user == null) return false;
    final provider = user.appMetadata['provider'];
    return provider is String && provider != 'email';
  }

  /// الاسم اللي المزوّد الخارجي رجّعه مع الجلسة (جوجل). null لو مفيش جلسة
  /// أو الجلسة إيميل. بيتستخدم في «كمّل حسابك» عشان الخانة تيجي مليانة.
  String? get providerDisplayName {
    final meta = _client.auth.currentUser?.userMetadata;
    if (meta == null) return null;
    for (final key in const <String>['full_name', 'name']) {
      final value = meta[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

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

  /// بياناتي page: name, phone, area, email, birth date. Phone is a plain
  /// field saved with the rest — the old OTP flow never reached profiles.
  Future<void> saveAccountDetails({
    required String fullName,
    required String phone,
    required String area,
    String? email,
    String? birthDateIso,
  }) async {
    final userId = currentUserId;
    if (userId == null) return;
    await _client.from('profiles').update({
      'full_name': fullName,
      'phone': phone,
      'area': area,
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

  /// Saves the short post-signup profile (name + phone + area). All three are
  /// required: the workshop cannot call or reach a customer without them.
  Future<void> saveProfile({
    required String fullName,
    required String phone,
    required String area,
  }) async {
    final userId = currentUserId;
    if (userId == null) return;
    await _client.from('profiles').upsert({
      'id': userId,
      'full_name': fullName,
      'phone': phone,
      'area': area,
    });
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

/// Auth feature flags (phone/email/google/facebook). Read through the
/// anon-safe get_auth_flags RPC. A missing key means «مقفول»: a half-migrated
/// project must never show a sign-in button for a provider nobody set up.
class AuthFlags {
  const AuthFlags({
    this.phone = false,
    this.email = true,
    this.google = false,
    this.facebook = false,
  });
  final bool phone;
  final bool email;
  final bool google;
  final bool facebook;

  static const fallback = AuthFlags();

  factory AuthFlags.fromJson(Map<String, dynamic>? json) {
    if (json == null) return fallback;
    // الخادم (get_auth_flags) بيرجّع مفاتيح app_config باسم auth_*.
    // الاسم القديم بيتقرا كاحتياطي، والمفتاح الغايب معناه «مقفول» —
    // فزرار جوجل ما يظهرش غير لما المفتاح يبقى true فعلًا.
    bool flag(String key, String legacyKey, bool fallbackValue) {
      final value = json[key] ?? json[legacyKey];
      return value is bool ? value : fallbackValue;
    }

    return AuthFlags(
      phone: flag('auth_phone_enabled', 'phone_auth_enabled', false),
      email: flag('auth_email_enabled', 'email_auth_enabled', true),
      google: flag('auth_google_enabled', 'google_auth_enabled', false),
      facebook: flag('auth_facebook_enabled', 'facebook_auth_enabled', false),
    );
  }
}

final authFlagsProvider = FutureProvider<AuthFlags>((ref) async {
  try {
    final res = await ref
        .watch(supabaseClientProvider)
        .rpc<dynamic>('get_auth_flags');
    return AuthFlags.fromJson(Map<String, dynamic>.from(res as Map));
  } catch (e) {
    logError('auth_repository.authFlagsProvider', e);
    return AuthFlags.fallback;
  }
});
