import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/full_furnishing.dart';
import '../theme/app_sections.dart';
import '../theme/app_tokens.dart';

class FullFurnishingController extends Notifier<FullFurnishingDraft> {
  int _nextRoom = 1;

  @override
  FullFurnishingDraft build() => const FullFurnishingDraft();

  OmranSection _section(String sectionId) {
    for (final s in omranSections) {
      if (s.id == sectionId) return s;
    }
    throw ArgumentError('unknown section $sectionId');
  }

  /// «أوضة نوم ١» — counted among rooms of the same section only, so adding a
  /// sofa does not turn bedroom 2 into bedroom 3.
  String _displayName(String sectionId) {
    final title = _section(sectionId).title;
    final sameSection = state.rooms.where((r) => r.sectionId == sectionId).length;
    return '$title ${arDigits(sameSection + 1)}';
  }

  RoomDraft addRoom(String sectionId) {
    if (sectionId == 'full_furnishing') {
      throw ArgumentError('a room cannot be a full-furnishing request');
    }
    final room = RoomDraft(
      id: 'room-${_nextRoom++}',
      sectionId: sectionId,
      displayName: _displayName(sectionId),
    );
    state = state.copyWith(rooms: <RoomDraft>[...state.rooms, room]);
    return room;
  }

  /// Single-section requests write one entry on selection; full furnishing
  /// calls addRoom per room. From then on both share the same review list.
  void addSection(String sectionId) {
    if (state.rooms.any((r) => r.sectionId == sectionId && r.done)) return;
    addRoom(sectionId);
  }

  void removeRoom(String roomId) {
    state = state.copyWith(
      rooms: state.rooms.where((r) => r.id != roomId).toList(),
    );
  }

  void updateRoom(String roomId, RoomDraft Function(RoomDraft) change) {
    state = state.copyWith(
      rooms: <RoomDraft>[
        for (final r in state.rooms) if (r.id == roomId) change(r) else r,
      ],
    );
  }

  void setDimensions(String roomId, Map<String, String> values, Map<String, String> sources) {
    updateRoom(roomId, (r) => r.copyWith(dimensions: values, dimensionSources: sources));
  }

  void setStyle(String roomId, String styleId) {
    updateRoom(roomId, (r) => r.copyWith(styleId: styleId));
  }

  void setLevel(String roomId, String levelId) {
    updateRoom(roomId, (r) => r.copyWith(levelId: levelId));
  }

  void setPriorities(String roomId, Set<String> priorities) {
    updateRoom(roomId, (r) => r.copyWith(priorities: priorities));
  }

  void setDoorSwing(String roomId, String doorSwingId) {
    updateRoom(roomId, (r) => r.copyWith(doorSwingId: doorSwingId));
  }

  void markRoomDone(String roomId) {
    updateRoom(roomId, (r) => r.copyWith(done: true));
  }

  void setNotes(String notes) => state = state.copyWith(notes: notes);

  /// What the review lists, in the order the customer picked.
  List<RoomDraft> get entries => state.rooms;

  int get doneCount => state.rooms.where((r) => r.done).length;

  /// The next room that still needs answers, in pick order. Null means the loop
  /// is finished and the review is next.
  RoomDraft? get nextUnfinishedRoom {
    for (final room in state.rooms) {
      if (!room.done) return room;
    }
    return null;
  }

  void reset() {
    _nextRoom = 1;
    state = const FullFurnishingDraft();
  }
}

final fullFurnishingProvider =
    NotifierProvider<FullFurnishingController, FullFurnishingDraft>(
  FullFurnishingController.new,
);
