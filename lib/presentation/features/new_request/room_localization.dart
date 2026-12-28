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

/// Room name as it reads inside an English sentence: lowercase, with "the".
/// Arabic keeps the stored name, exactly as before.
String localizedRoomInSentence(
  AppLocalizations l10n, {
  required String roomKey,
  required String nameAr,
  required bool isArabic,
}) {
  if (isArabic) return nameAr;
  return switch (roomKey) {
    'kitchen' => 'the kitchen',
    'bedroom' => 'the bedroom',
    'dressing' => 'the dressing room',
    'kids' => "the kids' room",
    'sofa' => 'the sofa or salon set',
    'dining' => 'the dining room',
    'tv' => 'the TV unit',
    'other' => 'your space',
    _ => 'the room',
  };
}
