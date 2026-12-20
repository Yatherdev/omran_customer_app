import 'package:flutter/material.dart';
import 'app_card.dart';
import 'app_skeleton.dart';
import '../core/formatters.dart';
import '../core/theme/theme.dart';

/// Non-interactive preview of the shareable paper (A4 request summary).
/// Purely visual: it must never load data or allow taps.
class AppPaperMock extends StatelessWidget {
  const AppPaperMock({
    super.key,
    required this.orderNumber,
    required this.sectionName,
    required this.fieldsSummary,
    required this.levelLabel,
    required this.notesCount,
  });

  final String orderNumber;
  final String sectionName;
  final String fieldsSummary;
  final String levelLabel;
  final int notesCount;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.paper,
          borderRadius: BorderRadius.circular(AppRadius.banner),
          border: Border.all(color: AppColors.inputBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text('عمران · طلب تصميم', style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.primary)),
                const Spacer(),
                Text(orderNumber, style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.ink3)),
              ],
            ),
            const AppDivider(verticalPadding: AppSpace.x2),
            AppKeyValueRow(label: 'القسم', value: sectionName),
            AppKeyValueRow(label: 'المقاسات', value: fieldsSummary),
            const AppSkeleton(height: 5, radius: 3),
            const SizedBox(height: 6),
            const AppSkeleton(height: 5, width: 200, radius: 3),
            const SizedBox(height: AppSpace.x2),
            AppKeyValueRow(label: 'الخامات', value: levelLabel),
            AppKeyValueRow(label: 'ملاحظاتك', value: _photosLabel(notesCount)),
          ],
        ),
      ),
    );
  }
}

/// عدد الصور في المعاينة: أرقام عربي وصيغة جمع مظبوطة.
String _photosLabel(int n) => switch (n) {
      0 => 'مفيش صور',
      1 => 'صورة واحدة',
      2 => 'صورتين',
      _ => '${formatCountAr(n)} صور',
    };
