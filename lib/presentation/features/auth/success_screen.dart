import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/auth_repository.dart';
import 'auth_ui.dart';
import '../../../core/error_log.dart';
import '../../../core/theme/theme.dart';
import '../../../l10n/app_localizations.dart';

/// The account exists and the address is confirmed. The approved screen puts
/// the lockup first, then the walnut check circle, then the headline: the check
/// is the confirmation the screen exists for, so it keeps its place between the
/// mark and the words.
///
/// Nothing here is a placeholder. The address is the one that was verified, and
/// the state row reads the session the verify call produced. If the session
/// cannot prove the address is confirmed, the row is not drawn at all.
class SuccessScreen extends ConsumerWidget {
  const SuccessScreen({super.key, this.email});

  /// The address that was just confirmed, passed by the screen that verified
  /// it. Null only if the route was opened without an argument.
  final String? email;

  /// The address to show: the argument first, the session second.
  String? _address(WidgetRef ref) {
    if (email != null && email!.isNotEmpty) return email;
    try {
      return ref.read(authRepositoryProvider).currentUserEmail;
    } catch (e) {
      logError('success_screen._address', e);
      return null;
    }
  }

  /// True only when the session says the address is confirmed. Guarded so the
  /// widget still builds in a test harness that overrides the Supabase client
  /// with a local one: an unprovable state is not drawn, never assumed.
  bool _confirmed(WidgetRef ref) {
    try {
      return ref.read(authRepositoryProvider).isEmailConfirmed;
    } catch (e) {
      logError('success_screen._confirmed', e);
      return false;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? address = _address(ref);
    final bool confirmed = _confirmed(ref);

    return AuthScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const SizedBox(height: AuthDims.topGapSuccess),
          const AuthLockup(),
          const SizedBox(height: AuthDims.markGapSuccess),
          Center(
            child: Container(
              width: AuthDims.successCircle,
              height: AuthDims.successCircle,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check,
                color: AppColors.onAccent,
                size: AuthDims.successCheckIcon,
              ),
            ),
          ),
          const SizedBox(height: AuthDims.successCheckGap),
          AuthHeadline(
            firstLine: AppLocalizations.of(context).authSuccessHeadline1,
            secondLine: AppLocalizations.of(context).authSuccessHeadline2,
            centered: true,
          ),
          const SizedBox(height: AuthDims.successSectionGap),
          if (address != null && address.isNotEmpty)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: AppSpace.x4, vertical: AppSpace.s14),
              decoration: BoxDecoration(
                color: AppColors.cardTop,
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        AppLocalizations.of(context).authSuccessEmailLabel,
style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.fieldLabel),
                      ),
                      Flexible(
                        child: Text(
                          address,
                          textDirection: TextDirection.ltr,
                          overflow: TextOverflow.ellipsis,
style: AppText.of(context).button.copyWith(color: AppColors.heading),
                        ),
                      ),
                    ],
                  ),
                  if (confirmed) ...<Widget>[
                    const SizedBox(height: AuthDims.gapSm),
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.inputBorder,
                    ),
                    const SizedBox(height: AuthDims.gapSm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          AppLocalizations.of(context).authSuccessStateLabel,
style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.fieldLabel),
                        ),
                        Text(
                          AppLocalizations.of(context).authSuccessStateValue,
style: AppText.of(context).button.copyWith(color: AppColors.heading).copyWith(color: AppColors.success),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: AuthDims.successSectionGap),
          AuthPrimaryButton(
            label: AppLocalizations.of(context).authOpenAppButton,
            onPressed: () => context.go('/home'),
          ),
        ],
      ),
    );
  }
}
