/// أسئلة رحلة الطلب زي ما الورقة بتعرضها: كل سؤال وكل اختياراته، واللي
/// العميل اختاره معلَّم.
///
/// الملف ده هو اللي بيعرف إيه الأسئلة اللي بتتسأل لكل أوضة (نفس المصدر اللي
/// شاشة الأسئلة بتقرا منه)، والورقة بترسم اللي بيطلع منه بس.
library;

import '../../../../core/formatters.dart';
import '../../../../data/order_pdf.dart';
import '../../../../data/share_sheet.dart';
import '../../../../l10n/app_localizations.dart';
import 'room_localization.dart';
import 'section_content.dart';
import 'section_localization.dart';

/// مقاسات أوضة: كل مقاس سطر لوحده بالاسم والقيمة.
PdfSpecItem _sizeItem(
  AppLocalizations l10n,
  AppFormats formats,
  bool isArabic,
  ShareField field,
) {
  final v = field.valueCm;
  final text = v == null
      ? '—'
      : l10n.orderPdfSizeValue(formats.digits(
          (v - v.roundToDouble()).abs() < 0.01
              ? v.roundToDouble().toInt().toString()
              : v.toStringAsFixed(1),
        ));
  return PdfSpecItem.value(
    label: isArabic ? field.label : englishLabel(field.label),
    value: text,
  );
}

/// أوضة كاملة على الورقة: اسمها بالإنجليزي لو التطبيق إنجليزي، وأقسامها
/// بالترتيب اللي الرحلة بتمشي بيه.
/// أسئلة الطلب كله: الأولويات، والميزانية، والمبلغ لو كتبه. بتظهر على
/// الورقة مرة واحدة بعد الأوض، ولو العميل ما جاوبش بتتكتب «من غير إجابة».
PdfRoomSpec requestSheetProject({
  required AppLocalizations l10n,
  required AppFormats formats,
  required bool isArabic,
  required ShareSheet sheet,
}) {
  String label(String ar) => isArabic ? ar : englishLabel(ar);
  final picked = sheet.priorities.map((e) => e.trim()).toSet();

  String amount(int? v) => v == null ? '—' : formats.egp(v);
  final hasRange = sheet.budgetMin != null || sheet.budgetMax != null;

  return PdfRoomSpec(
    title: l10n.orderPdfWholeOrder,
    sections: <PdfSpecSection>[
      PdfSpecSection(
        title: l10n.orderPdfWholeOrder,
        items: <PdfSpecItem>[
          PdfSpecItem.options(
            label: l10n.whatMattersMost,
            multi: true,
            options: <PdfSpecOption>[
              for (final p in kPriorities)
                PdfSpecOption(label: label(p), chosen: picked.contains(p)),
            ],
          ),
          PdfSpecItem.options(
            label: l10n.roughBudget,
            options: <PdfSpecOption>[
              for (final b in kBudgets)
                PdfSpecOption(
                  label: label(b.label),
                  chosen: sheet.budgetBand.trim() == b.key,
                ),
            ],
          ),
          PdfSpecItem.value(
            label: l10n.orEnterExactAmount,
            value: hasRange
                ? l10n.budgetFromTo(amount(sheet.budgetMin), amount(sheet.budgetMax))
                : l10n.orderPdfNotAnswered,
          ),
        ],
      ),
    ],
  );
}

PdfRoomSpec requestSheetRoom({
  required AppLocalizations l10n,
  required AppFormats formats,
  required bool isArabic,
  required ShareRoom room,
  required String roomNameAr,
}) {
  String label(String ar) => isArabic ? ar : englishLabel(ar);

  List<PdfSpecOption> options(List<String> all, Iterable<String> chosen) {
    final picked = chosen.map((e) => e.trim()).toSet();
    return <PdfSpecOption>[
      for (final o in all) PdfSpecOption(label: label(o), chosen: picked.contains(o)),
    ];
  }

  // ---- المقاسات ----
  final sizeItems = <PdfSpecItem>[
    if (room.fields.isEmpty)
      PdfSpecItem.value(label: l10n.orderPdfSizes, value: '—')
    else
      for (final f in room.fields) _sizeItem(l10n, formats, isArabic, f),
  ];

  // ---- اختيارات العميل: نفس أسئلة الشاشة، واللي اتفضل معلَّم ----
  final choiceItems = <PdfSpecItem>[
    PdfSpecItem.options(
      label: l10n.questionStyle,
      options: options(kStyles, <String>[room.style]),
    ),
    PdfSpecItem.options(
      label: l10n.questionLevel,
      options: options(kLevels, <String>[room.level]),
    ),
    if (roomHasDoors(roomNameAr))
      PdfSpecItem.options(
        label: l10n.questionDoors,
        options: options(kDoorOptions, <String>[room.doors]),
      ),
    if (roomNameAr == kKitchenRoom) ...[
      PdfSpecItem.options(
        label: l10n.questionStorage,
        options: options(kKitchenStorageOptions, room.storage),
        multi: true,
      ),
      PdfSpecItem.options(
        label: l10n.questionAppliances,
        options: options(kKitchenApplianceOptions, room.appliances),
        multi: true,
      ),
    ],
    if (needsForRoom(roomNameAr).isNotEmpty)
      PdfSpecItem.options(
        label: l10n.questionNeeds,
        options: options(needsForRoom(roomNameAr), room.needs),
        multi: true,
      ),
    if (roomNameAr == kChairsRoom)
      PdfSpecItem.value(
        label: l10n.questionChairs,
        value: formats.digits(room.chairs),
      ),
  ];

  // ---- حالة المكان: أربع اختيارات، واللي اتقال معلَّم ----
  final placeCodes = <String>[
    'ready',
    'finishing',
    'under_construction',
    'design_only',
  ];
  final placeLabels = <String>[
    isArabic ? sharePlaceReadyLabel('ready') : l10n.sharePlaceReady,
    isArabic ? sharePlaceReadyLabel('finishing') : l10n.sharePlaceFinishing,
    isArabic
        ? sharePlaceReadyLabel('under_construction')
        : l10n.sharePlaceUnderConstruction,
    isArabic ? sharePlaceReadyLabel('design_only') : l10n.sharePlaceDesignOnly,
  ];
  final placeItems = <PdfSpecItem>[
    PdfSpecItem.options(
      label: l10n.stepPlace,
      options: <PdfSpecOption>[
        for (var i = 0; i < placeCodes.length; i++)
          PdfSpecOption(
            label: placeLabels[i],
            chosen: room.placeReadyCode.trim() == placeCodes[i],
          ),
      ],
    ),
  ];

  return PdfRoomSpec(
    title: isArabic
        ? roomNameAr
        : localizedRoomNameFromArabic(l10n, roomNameAr, isArabic: false),
    sections: <PdfSpecSection>[
      PdfSpecSection(title: l10n.orderPdfSizes, items: sizeItems),
      PdfSpecSection(
        title: l10n.orderPdfChoices,
        items: <PdfSpecItem>[...choiceItems, ...placeItems],
      ),
    ],
  );
}
