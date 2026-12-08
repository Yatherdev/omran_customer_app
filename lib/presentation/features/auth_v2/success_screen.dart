import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/auth_strings.dart';
import 'auth_ui.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';

/// The account exists and the address is confirmed. The approved screen puts
/// the lockup first, then the walnut check circle, then the headline: the check
/// is the confirmation the screen exists for, so it keeps its place between the
/// mark and the words.
///
/// Nothing here is a placeholder. The address is the one that was verified, and
/// the state row reads the session the verify call produced. If the session
/// cannot prove the address is confirmed, the row is not drawn at all.
class SuccessScreen extends StatelessWidget {
  const SuccessScreen({super.key, this.email});

  /// The address that was just confirmed, passed by the screen that verified
  /// it. Null only if the route was opened without an argument.
  final String? email;

  /// The address to show: the argument first, the session second.
  String? get _address {
    if (email != null && email!.isNotEmpty) return email;
    try {
      return Supabase.instance.client.auth.currentUser?.email;
    } catch (_) {
      return null;
    }
  }

  /// True only when the session says the address is confirmed. Guarded so the
  /// widget still builds in a test harness that overrides the Supabase client
  /// with a local one: an unprovable state is not drawn, never assumed.
  bool get _confirmed {
    try {
      return Supabase.instance.client.auth.currentUser?.emailConfirmedAt !=
          null;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? address = _address;
    final bool confirmed = _confirmed;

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
          const SizedBox(height: 21),
          const AuthHeadline(
            firstLine: AuthStrings.successHeadline1,
            secondLine: AuthStrings.successHeadline2,
            subtitle: AuthStrings.successSubtitle,
            centered: true,
          ),
          const SizedBox(height: 22),
          if (address != null && address.isNotEmpty)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: AppSpacing.x4, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.cardTop,
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        AuthStrings.successEmailLabel,
                        style: const TextStyle(
                          fontFamily: AppText.sans,
                          fontSize: 13,
                          color: AppColors.fieldLabel,
                        ),
                      ),
                      Flexible(
                        child: Text(
                          address,
                          textDirection: TextDirection.ltr,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AppText.sans,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.heading,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (confirmed) ...<Widget>[
                    const SizedBox(height: 10),
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppColors.inputBorder,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          AuthStrings.successStateLabel,
                          style: const TextStyle(
                            fontFamily: AppText.sans,
                            fontSize: 13,
                            color: AppColors.fieldLabel,
                          ),
                        ),
                        Text(
                          AuthStrings.successStateValue,
                          style: const TextStyle(
                            fontFamily: AppText.sans,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 22),
          AuthPrimaryButton(
            label: AuthStrings.openAppButton,
            onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(
              '/home',
              (Route<dynamic> route) => false,
            ),
          ),
        ],
      ),
    );
  }
}
