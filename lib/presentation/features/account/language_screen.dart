import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/auth_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import 'account_scaffold.dart';
import '../../../core/error_log.dart';

/// اللغة [spec 12c]: عربي بس.
///
/// التطبيق مفيهوش ترجمة إنجليزية (مفيش ARB ولا نصوص en)، والخيار الإنجليزي
/// كان بيقلب الواجهة لـLTR ويسيب النصوص عربي — واجهة مكسورة. الخيار اتشال
/// من الشاشة، واللغة المحفوظة في البروفايل بتتصحّح لعربي. الترجمة الكاملة
/// قرار في «محتاجة قرار» مش شغل الشاشة دي.

class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                  sub: 'لغة التطبيق',
                  // عربي هو اللغة الوحيدة، فالصف مختار دايماً — حتى لو
                  // البروفايل لسه فيه en من قبل.
                  selected: true,
                  onTap: () => _pick(ref, 'ar'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.x4),
          AccountCard(
            child: Text(
              'التطبيق عربي دلوقتي. لو احتجت نسخة إنجليزية، ده محتاج ترجمة كاملة '
              'لكل الشاشات قبل ما الخيار يظهر تاني.',
              style: AppText.caption,
            ),
          ),
        ],
      ),
    );
  }

  /// عربي بس: أي قيمة تانية بتتصحّح لعربي، عشان البروفايل مايفضلش على en.
  Future<void> _pick(WidgetRef ref, String lang) async {
    final value = lang == 'en' ? 'ar' : lang;
    try {
      await ref.read(authRepositoryProvider).savePreferences(language: value);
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
