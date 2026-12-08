/// Compile-time configuration injected with the dart-define-from-file flag.
/// Never put secrets here; the anon key is public by design.
abstract final class Env {
  static const String flavor = String.fromEnvironment(
    'FLAVOR',
    defaultValue: 'dev',
  );
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://clmrgubicedylcdreqpc.supabase.co',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_F7ucDFeULCxSoyXSfIoGTQ__nejgaKT',
  );

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  // TEMP dev bypass: phone provider is not configured on the dev project
  // yet, so this number+code signs in through a pre-made email account.
  // Remove once SMS auth works. Never compiled into prod (flavor check).
  static const String devBypassPhone = '+201507116315';
  static const String devBypassEmail = 'omran.dev.test@gmail.com';
  static const String devBypassPassword = '123456';

  static bool get isDev => flavor == 'dev';
  static bool get devBypassEnabled =>
      isDev && devBypassPhone.isNotEmpty && devBypassEmail.isNotEmpty;
}
