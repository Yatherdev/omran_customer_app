// طبقة البيانات بتاعة رحلة الطلب: الواجهة + تنفيذها على الـrepository.
// الكنترولر في journey_controller.dart، والموديلات في journey_models.dart.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models.dart';
import '../../../data/request_repository.dart';

// ---------------------------------------------------------------------------
// الطبقة اللي تحت: كل اللي الكنترولر محتاجه من السيرفر. واجهة عشان
// الاختبارات تشتغل من غير شبكة.
// ---------------------------------------------------------------------------

abstract class JourneyStore {
  Future<Map<String, dynamic>?> fetchRequest(String requestId);
  Future<List<RequestPhoto>> fetchPhotos(String requestId);

  Future<void> saveRooms(
    String requestId,
    List<Map<String, dynamic>> rooms, {
    String? categoryId,
    List<String> removedRoomKeys = const <String>[],
  });

  Future<void> saveProject(
    String requestId, {
    required List<String> priorities,
    String? budgetBand,
    int? budgetMin,
    int? budgetMax,
    String? finishTime,
  });

  Future<void> savePhotoNote(String photoId, String? note);
}

class RepositoryJourneyStore implements JourneyStore {
  RepositoryJourneyStore(this._repo);

  final RequestRepository _repo;

  @override
  Future<Map<String, dynamic>?> fetchRequest(String requestId) =>
      _repo.fetchRequest(requestId);

  @override
  Future<List<RequestPhoto>> fetchPhotos(String requestId) =>
      _repo.fetchPhotos(requestId);

  @override
  Future<void> saveRooms(
    String requestId,
    List<Map<String, dynamic>> rooms, {
    String? categoryId,
    List<String> removedRoomKeys = const <String>[],
  }) =>
      _repo.saveJourneyRooms(
        requestId,
        rooms,
        categoryId: categoryId,
        removedRoomKeys: removedRoomKeys,
      );

  @override
  Future<void> saveProject(
    String requestId, {
    required List<String> priorities,
    String? budgetBand,
    int? budgetMin,
    int? budgetMax,
    String? finishTime,
  }) =>
      _repo.savePrioritiesAndBudget(
        requestId,
        priorities: priorities,
        budgetBand: budgetBand,
        budgetMin: budgetMin,
        budgetMax: budgetMax,
        finishTime: finishTime,
      );

  @override
  Future<void> savePhotoNote(String photoId, String? note) =>
      _repo.updatePhotoNote(photoId, note);
}

final journeyStoreProvider = Provider<JourneyStore>(
  (ref) => RepositoryJourneyStore(ref.watch(requestRepositoryProvider)),
);
