import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/auth_repository.dart';
import 'account_scaffold.dart';
import '../../../core/app_failure.dart';
import '../../../core/error_log.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../core/theme/theme.dart';
import '../../../core/locale_controller.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/ui_copy.dart';

class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = ref.watch(localeControllerProvider);
    return AccountScaffold(
      title: l10n.language,
      child: ListView(
        padding: const EdgeInsets.all(AppSpace.screenPadding),
        children: [
          AccountCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _LangRow(
                  title: l10n.arabic,
                  sub: l10n.appLanguage,
                  selected: locale.languageCode == 'ar',
                  onTap: () => _pick(context, ref, 'ar'),
                ),
                _LangRow(
                  title: l10n.english,
                  sub: l10n.appLanguage,
                  selected: locale.languageCode == 'en',
                  onTap: () => _pick(context, ref, 'en'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.x4),
          AccountCard(
            child: Text(
              l10n.languageChangeRestartSafe,
              style: AppText.of(
                context,
              ).caption.copyWith(color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pick(BuildContext context, WidgetRef ref, String lang) async {
    await ref.read(localeControllerProvider.notifier).setLanguage(lang);
    try {
      await ref.read(authRepositoryProvider).savePreferences(language: lang);
      ref.invalidate(profileProvider);
    } catch (e) {
      logError('language_screen._pick', e);
      if (!context.mounted) return;
      // اللغة ماتغيرتش فعلاً — بنقولها للعميل بدل ما يسيب الشاشة فاكر إنها اتغيرت.
      final failure = failureFrom(e, operation: 'save_language');
      showOmranToast(
        context,
        uiCopy(
          AppLocalizations.of(context),
          ar: 'اللغة ماتغيرتش. ${failure.message}',
          en: 'The language was not changed. ${failure.message}',
        ),
        tone: OmranDialogTone.danger,
        actionLabel: AppLocalizations.of(context).retry,
        onAction: () => _pick(context, ref, lang),
      );
    }
  }
}

class _LangRow extends StatelessWidget {
  const _LangRow({
    required this.title,
    required this.sub,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String sub;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.x4,
          vertical: AppSpace.x3,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppText.of(
                      context,
                    ).body.copyWith(color: AppColors.body),
                  ),
                  Text(
                    sub,
                    style: AppText.of(
                      context,
                    ).caption.copyWith(color: AppColors.muted),
                  ),
                ],
              ),
            ),
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? AppColors.textBrown : AppColors.oak400,
            ),
          ],
        ),
      ),
    );
  }
}
