import '../../../../l10n/app_localizations.dart';

String localizedRoomName(
  AppLocalizations l10n, {
  required String roomKey,
  required String nameAr,
  required bool isArabic,
}) {
  if (isArabic) return nameAr;
  return switch (roomKey) {
    'kitchen' => l10n.roomKitchen,
    'bedroom' => l10n.roomBedroom,
    'dressing' => l10n.roomDressing,
    'kids' => l10n.roomKids,
    'sofa' => l10n.roomSofa,
    'dining' => l10n.roomDining,
    'tv' => l10n.roomTv,
    'other' => l10n.roomOther,
    _ => l10n.roomGeneric,
  };
}
