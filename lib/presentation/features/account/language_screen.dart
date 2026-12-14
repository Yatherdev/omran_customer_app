import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/auth_repository.dart';
import '../../../presentation/app.dart' show localeProvider;
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import 'account_scaffold.dart';
import '../../../core/error_log.dart';

/// بياناتي [spec 12c]: name, phone (OTP-gated change), email, birth date.

class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final current = (profile?['language'] as String?) ?? 'ar';
    final locale = ref.watch(localeProvider);

    return AccountScaffold(
      title: 'اللغة',
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          AccountCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _LangRow(
                  title: 'عربي',
                  sub: 'لغة التطبيق الافتراضية',
                  selected: current == 'ar' || locale.languageCode == 'ar',
                  onTap: () => _pick(context, ref, 'ar'),
                ),
                const Divider(height: 1, color: kAccountHairline),
                _LangRow(
                  title: 'English',
                  sub: 'English (US)',
                  selected: current == 'en' || locale.languageCode == 'en',
                  onTap: () => _pick(context, ref, 'en'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.x4),
          AccountCard(
            child: Text(
              'لما تغيّر اللغة التطبيق هيعيد التشغيل لوحده عشان يتطبق التغيير.',
              style: AppText.caption,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    String lang,
  ) async {
    ref.read(localeProvider.notifier).state = Locale(lang);
    try {
      await ref.read(authRepositoryProvider).savePreferences(language: lang);
      ref.invalidate(profileProvider);
    } catch (e) {
      logError('language_screen._pick', e);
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
          horizontal: AppSpacing.x4,
          vertical: AppSpacing.x3,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.bodyMedium),
                  Text(sub, style: AppText.caption),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              color: selected ? AppColors.textBrown : AppColors.oak400,
            ),
          ],
        ),
      ),
    );
  }
}
