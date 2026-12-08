import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/env.dart';
import 'data/auth_repository.dart';
import 'presentation/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabaseAnonKey,
  );

  // Email confirmation / recovery links land here as omran://auth/* URIs.
  // They carry token_hash — verify it so signup/reset work without the
  // 6-digit screen. OAuth callbacks are handled by supabase_flutter itself.
  final appLinks = AppLinks();
  void handle(Uri? uri) {
    if (uri == null || uri.scheme != 'omran') return;
    final q = uri.queryParameters;
    final hash = q['token_hash'];
    final type = q['type'];
    if (hash == null || type == null) return;
    final repo = AuthRepository(Supabase.instance.client);
    if (type == 'signup' || type == 'email') {
      repo.verifyEmailLink(type: OtpType.signup, tokenHash: hash);
    } else if (type == 'recovery') {
      repo.verifyEmailLink(type: OtpType.recovery, tokenHash: hash);
    }
  }

  final initial = await appLinks.getInitialLink();
  handle(initial);
  appLinks.uriLinkStream.listen(handle);

  runApp(const ProviderScope(child: OmranCustomerApp()));
}
