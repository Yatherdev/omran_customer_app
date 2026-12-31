import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/auth_repository.dart';
import 'account_scaffold.dart';
import '../../../core/theme/theme.dart';
import '../../../core/locale_controller.dart';
import '../../../../l10n/app_localizations.dart';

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
                  onTap: () => _pick(ref, 'ar'),
                ),
                _LangRow(
                  title: l10n.english,
                  sub: l10n.appLanguage,
                  selected: locale.languageCode == 'en',
                  onTap: () => _pick(ref, 'en'),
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

  Future<void> _pick(WidgetRef ref, String lang) async {
    // الحفظ على الجهاز وفي البروفايل بقى في LocaleController نفسه، عشان كل
    // مسارات تغيير اللغة تتحفظ بنفس الطريقة.
    await ref.read(localeControllerProvider.notifier).setLanguage(lang);
    ref.invalidate(profileProvider);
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
