import 'package:flutter/foundation.dart';

/// One room inside a full-furnishing request.
@immutable
class RoomDraft {
  const RoomDraft({
    required this.id,
    required this.sectionId,
    required this.displayName,
    this.dimensions = const <String, String>{},
    this.dimensionSources = const <String, String>{},
    this.styleId,
    this.levelId,
    this.priorities = const <String>{},
    this.doorSwingId,
    this.done = false,
  });

  /// Stable local id: 'room-1', 'room-2'… Assigned once, never reused, never a
  /// list index — removing a room must not renumber the others.
  final String id;

  /// The section this room belongs to: 'bedroom', 'kids', 'sofa', 'dining',
  /// 'tv', 'dressing'. Never 'full_furnishing'.
  final String sectionId;

  /// What the customer sees: «أوضة نوم ١», «أوضة نوم ٢». Built from the section
  /// title and the room's place among rooms of the same section.
  final String displayName;

  /// Measurement label → value, in centimetres as typed.
  final Map<String, String> dimensions;

  /// Measurement label → 'measured' | 'estimated' | 'unknown'.
  final Map<String, String> dimensionSources;

  final String? styleId;
  final String? levelId;
  final Set<String> priorities;

  /// Only for sections that have doors. Null everywhere else.
  final String? doorSwingId;

  /// True when every question of this room has an answer or an explicit skip.
  final bool done;

  RoomDraft copyWith({
    String? displayName,
    Map<String, String>? dimensions,
    Map<String, String>? dimensionSources,
    String? styleId,
    String? levelId,
    Set<String>? priorities,
    String? doorSwingId,
    bool? done,
  }) {
    return RoomDraft(
      id: id,
      sectionId: sectionId,
      displayName: displayName ?? this.displayName,
      dimensions: dimensions ?? this.dimensions,
      dimensionSources: dimensionSources ?? this.dimensionSources,
      styleId: styleId ?? this.styleId,
      levelId: levelId ?? this.levelId,
      priorities: priorities ?? this.priorities,
      doorSwingId: doorSwingId ?? this.doorSwingId,
      done: done ?? this.done,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'room_id': id,
        'section_id': sectionId,
        'display_name': displayName,
        'dimensions': dimensions,
        'dimension_sources': dimensionSources,
        'style_id': styleId,
        'level_id': levelId,
        'priorities': priorities.toList(),
        'door_swing_id': doorSwingId,
      };
}

/// The whole request while it is being built.
@immutable
class FullFurnishingDraft {
  const FullFurnishingDraft({
    this.rooms = const <RoomDraft>[],
    this.notes = '',
    this.appointmentSlotId,
  });

  final List<RoomDraft> rooms;
  final String notes;
  final String? appointmentSlotId;

  bool get isEmpty => rooms.isEmpty;

  bool get allRoomsDone => rooms.isNotEmpty && rooms.every((r) => r.done);

  /// Rooms grouped by section, in pick order. The room picker and the review both
  /// read this, so the two can never disagree about how many bedrooms there are.
  Map<String, List<RoomDraft>> get bySection {
    final out = <String, List<RoomDraft>>{};
    for (final room in rooms) {
      out.putIfAbsent(room.sectionId, () => <RoomDraft>[]).add(room);
    }
    return out;
  }

  FullFurnishingDraft copyWith({
    List<RoomDraft>? rooms,
    String? notes,
    String? appointmentSlotId,
  }) {
    return FullFurnishingDraft(
      rooms: rooms ?? this.rooms,
      notes: notes ?? this.notes,
      appointmentSlotId: appointmentSlotId ?? this.appointmentSlotId,
    );
  }

  Map<String, dynamic> toRequestJson() => <String, dynamic>{
        'notes': notes,
        'appointment_slot_id': appointmentSlotId,
        'rooms': rooms.map((r) => r.toJson()).toList(),
      };
}
