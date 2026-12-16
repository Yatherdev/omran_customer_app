import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/auth_strings.dart';

/// Where an auth failure surfaces on screen (spec 6 / 7f).
enum AuthErrorSlot { none, email, password, otp, newPassword }

/// One mapped failure: the Arabic message plus the field it belongs under.
class AuthFailure {
  const AuthFailure(this.message, this.slot, {this.code = ''});
  final String message;
  final AuthErrorSlot slot;
  final String code;
}

/// The single place that turns a Supabase/auth exception into an AUTH-*
/// string. Screens never show a raw code or an English message (7f).
AuthFailure mapAuthError(Object error) {
  var code = '';
  var status = '';
  var message = '';
  if (error is AuthApiException) {
    code = error.code ?? '';
    status = error.statusCode ?? '';
    message = error.message;
  } else if (error is AuthException) {
    status = error.statusCode ?? '';
    message = error.message;
  } else {
    message = error.toString();
  }
  final hay = '$code $status $message'.toLowerCase();

  AuthFailure f(String msg, AuthErrorSlot slot) =>
      AuthFailure(msg, slot, code: code);

  if (hay.contains('invalid_credentials') ||
      (status == '400' && hay.contains('invalid login'))) {
    return f(AuthStrings.eBadCredentials, AuthErrorSlot.password);
  }
  if (hay.contains('email_not_confirmed')) {
    return f(AuthStrings.eEmailNotConfirmed, AuthErrorSlot.none);
  }
  if (hay.contains('user_already_exists') ||
      hay.contains('user already registered') ||
      status == '422' && hay.contains('already')) {
    return f(AuthStrings.eEmailRegistered, AuthErrorSlot.email);
  }
  if (hay.contains('weak_password') ||
      (status == '422' && hay.contains('password'))) {
    return f(AuthStrings.eWeakPassword, AuthErrorSlot.password);
  }
  if (hay.contains('same_password')) {
    return f(AuthStrings.eSamePassword, AuthErrorSlot.newPassword);
  }
  if (hay.contains('session_not_found') || status == '403' && hay.contains('session')) {
    return f(AuthStrings.eSessionEnded, AuthErrorSlot.none);
  }
  if (hay.contains('otp_expired')) {
    return f(AuthStrings.eCodeExpired, AuthErrorSlot.otp);
  }
  if (hay.contains('invalid_otp') ||
      (status == '403' && hay.contains('otp'))) {
    return f(AuthStrings.eWrongCode, AuthErrorSlot.otp);
  }
  if (hay.contains('over_request_rate_limit') || status == '429') {
    return f(AuthStrings.eTooManyOtp, AuthErrorSlot.otp);
  }
  if (hay.contains('over_email_send_rate_limit')) {
    return f(AuthStrings.eRateLimit, AuthErrorSlot.none);
  }
  // الـprovider مش متظبط في Supabase: رسالة مفهومة بدل كود إنجليزي.
  if (hay.contains('provider is not enabled') ||
      hay.contains('unsupported provider') ||
      hay.contains('provider_not_enabled')) {
    return f(AuthStrings.eProviderOff, AuthErrorSlot.none);
  }
  if (error is SocketException ||
      hay.contains('socketexception') ||
      hay.contains('clientexception') ||
      hay.contains('timed out') ||
      hay.contains('failed host lookup')) {
    return f(AuthStrings.eOffline, AuthErrorSlot.none);
  }
  return f(AuthStrings.eUnknown, AuthErrorSlot.none);
}
