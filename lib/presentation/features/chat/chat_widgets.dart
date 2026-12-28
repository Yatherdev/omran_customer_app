import 'package:flutter/material.dart';

import '../../../core/config_numbers.dart';
import '../../../core/formatters.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/theme/theme.dart';

/// وسم حالة المحادثة: النص واللون في مكان واحد.
(String, Color) chatStatusLabel(String? status) => switch (status) {
      'waiting_customer' => ('مستنيين ردك', AppColors.brandOrange),
      'waiting_staff' => ('مع الفريق', AppColors.accent),
      'resolved' => ('اتحلّت', AppColors.success),
      'closed' => ('المحادثة اتقفلت', AppColors.disabledText),
      _ => ('مفتوحة', AppColors.accent),
    };

/// سطر الحالة تحت الهيدر: نقطة + الحالة + مدة الرد المتوقعة من إعدادات
/// الورشة (ولو مش متظبطة، السطر بيختفي).
class ChatStatusLine extends StatelessWidget {
  const ChatStatusLine({super.key, this.status, this.responseHours});

  final String? status;
  final int? responseHours;

  @override
  Widget build(BuildContext context) {
    final (label, color) = chatStatusLabel(status);
    final hours = responseHours;
    final l10n = AppLocalizations.of(context);
    final response = hours == null
        ? null
        : l10n.chatReplyWithin(hours == 1
            ? l10n.chatHourOne
            : hoursPhraseFor(AppFormats.of(l10n.localeName), hours));

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.x2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpace.x1 + 2),
          Text(
            label,
            style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(
              color: color),
          ),
          if (response != null) ...[
            Text(' · ', style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted)),
            Flexible(
              child: Text(
                response,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: AppColors.muted),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
