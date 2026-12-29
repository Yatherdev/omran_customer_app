import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/auth_strings.dart';
import '../l10n/app_localizations.dart';

/// Where an auth failure surfaces on screen.
enum AuthErrorSlot { none, email, password, otp, newPassword }

/// One mapped failure: the Arabic message plus the field it belongs under.
class AuthFailure {
  const AuthFailure(this.message, this.slot, {this.code = ''});
  final String message;
  final AuthErrorSlot slot;
  final String code;
}

/// The single place that turns a Supabase/auth exception into an AUTH-*
/// string. Screens never show a raw code or an English message.
AuthFailure mapAuthError(Object error, {AppLocalizations? l10n}) {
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
    return f(l10n?.authEBadCredentials ?? AuthStrings.eBadCredentials, AuthErrorSlot.password);
  }
  if (hay.contains('email_not_confirmed')) {
    return f(l10n?.authEEmailNotConfirmed ?? AuthStrings.eEmailNotConfirmed, AuthErrorSlot.none);
  }
  if (hay.contains('user_already_exists') ||
      hay.contains('user already registered') ||
      status == '422' && hay.contains('already')) {
    return f(l10n?.authEEmailRegistered ?? AuthStrings.eEmailRegistered, AuthErrorSlot.email);
  }
  if (hay.contains('weak_password') ||
      (status == '422' && hay.contains('password'))) {
    return f(l10n?.authEWeakPassword ?? AuthStrings.eWeakPassword, AuthErrorSlot.password);
  }
  if (hay.contains('same_password')) {
    return f(l10n?.authESamePassword ?? AuthStrings.eSamePassword, AuthErrorSlot.newPassword);
  }
  if (hay.contains('session_not_found') || status == '403' && hay.contains('session')) {
    return f(l10n?.authESessionEnded ?? AuthStrings.eSessionEnded, AuthErrorSlot.none);
  }
  if (hay.contains('otp_expired')) {
    return f(l10n?.authECodeExpired ?? AuthStrings.eCodeExpired, AuthErrorSlot.otp);
  }
  if (hay.contains('invalid_otp') ||
      (status == '403' && hay.contains('otp'))) {
    return f(l10n?.authEWrongCode ?? AuthStrings.eWrongCode, AuthErrorSlot.otp);
  }
  if (hay.contains('over_request_rate_limit') || status == '429') {
    return f(l10n?.authETooManyOtp ?? AuthStrings.eTooManyOtp, AuthErrorSlot.otp);
  }
  if (hay.contains('over_email_send_rate_limit')) {
    return f(l10n?.authERateLimit ?? AuthStrings.eRateLimit, AuthErrorSlot.none);
  }
  // الـprovider مش متظبط في Supabase: رسالة مفهومة بدل كود إنجليزي.
  if (hay.contains('provider is not enabled') ||
      hay.contains('unsupported provider') ||
      hay.contains('provider_not_enabled')) {
    return f(l10n?.authEProviderOff ?? AuthStrings.eProviderOff, AuthErrorSlot.none);
  }
  if (error is SocketException ||
      hay.contains('socketexception') ||
      hay.contains('clientexception') ||
      hay.contains('timed out') ||
      hay.contains('failed host lookup')) {
    return f(l10n?.authEOffline ?? AuthStrings.eOffline, AuthErrorSlot.none);
  }
  return f(l10n?.authEUnknown ?? AuthStrings.eUnknown, AuthErrorSlot.none);
}
