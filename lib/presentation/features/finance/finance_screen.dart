import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters.dart';
import '../../../widgets/app_glyphs.dart';
import '../../../widgets/app_icons.dart';
import '../../../core/theme/theme.dart';
import '../../../data/finance_repository.dart';
import '../../../widgets/app_loading_bar.dart';
import '../../../widgets/app_refresh.dart';
import '../../../widgets/app_feedback.dart';
import '../../../widgets/glass_kit.dart';
import '../../../widgets/dashed_border.dart';
import '../../../widgets/paid_progress_bar.dart';
import '../../../widgets/omran_back_button.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/ui_copy.dart';
import '../../../core/payment_names.dart';
import '../new_request/room_localization.dart';
import '../../../core/app_failure.dart';

part 'finance_body.dart';
part 'finance_rows.dart';

/// حسابي المالي: إجمالي المتعاقد عليه، طلباتي، آخر المدفوعات.
class FinanceScreen extends ConsumerWidget {
  const FinanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(financeProvider);
    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsetsDirectional.only(start: 12),
          child: OmranBackButton(),
        ),
        leadingWidth: 56,
        toolbarHeight: 56,
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.heading,
        title: Text(AppLocalizations.of(context).finances),
        centerTitle: true,
      ),
      body: AppRefresh(
        onRefresh: () => refreshAll(ref, [financeProvider]),
        child: async.when(
          loading: () => const AppLoadingBar(),
          error: (e, __) => AppErrorState(
            failure: failureFrom(e, operation: 'load_finance'),
            title: uiCopy(
              AppLocalizations.of(context),
              ar: 'مش قادرين نحمّل حسابك',
              en: 'We could not load your account',
            ),
            onRetry: () => ref.invalidate(financeProvider),
          ),
          data: (snapshot) => snapshot.isEmpty
              ? AppEmptyState(
                  title: uiCopy(
                    AppLocalizations.of(context),
                    ar: 'مفيش حسابات لسه',
                    en: 'No finances yet',
                  ),
                  message: uiCopy(
                    AppLocalizations.of(context),
                    ar: 'لما يبدأ طلب، هتلاقي دفعاتك ومتبقيها هنا.',
                    en:
                        'Once a request starts, your payments and what is left '
                        'will show here.',
                  ),
                  iconPaths: OmranIcons.money,
                )
              : _FinanceBody(snapshot: snapshot),
        ),
      ),
    );
  }
}
