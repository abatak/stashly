import 'package:flutter/material.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/widgets/icon_tile.dart';

/// Rooms offered as one-tap starting points on the Places tab.
enum RoomTemplate {
  bedroom(Icons.bed_outlined, AppTone.violet),
  livingRoom(Icons.weekend_outlined, AppTone.primary),
  kitchen(Icons.kitchen_outlined, AppTone.error),
  garage(Icons.garage_outlined, AppTone.warning),
  office(Icons.work_outline_rounded, AppTone.success),
  storage(Icons.inventory_2_outlined, AppTone.neutral);

  const RoomTemplate(this.icon, this.tone);

  final IconData icon;
  final AppTone tone;

  String label(AppLocalizations l10n) => switch (this) {
    bedroom => l10n.roomBedroom,
    livingRoom => l10n.roomLivingRoom,
    kitchen => l10n.roomKitchen,
    garage => l10n.roomGarage,
    office => l10n.roomOffice,
    storage => l10n.roomStorage,
  };

  /// The template a location named [name] was probably made from.
  static RoomTemplate? match(String name, AppLocalizations l10n) {
    final key = name.trim().toLowerCase();
    for (final room in values) {
      if (room.label(l10n).toLowerCase() == key) return room;
    }
    return null;
  }
}

/// Icon and color for a place card: its room's, or a rotating accent.
(IconData, AppTone) placeStyle(String name, AppLocalizations l10n, int index) {
  final room = RoomTemplate.match(name, l10n);
  if (room != null) return (room.icon, room.tone);
  const tones = [
    AppTone.primary,
    AppTone.violet,
    AppTone.warning,
    AppTone.success,
    AppTone.error,
  ];
  return (Icons.place_outlined, tones[index % tones.length]);
}
