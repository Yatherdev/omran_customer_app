// طبقة حالة الرحلة: مصدر واحد للطلب كله.
//
// قبل كده كل شاشة كانت بتمسك نسخة كاملة من الطلب وتحفظ نسخة كاملة، فآخر
// شاشة بتحفظ كانت بتمسح شغل اللي قبلها. هنا الطلب كله في مكان واحد:
// الشاشات بتقرا منه وبتكتب فيه، والحفظ بيتم بعد تغيير قصير أو فورًا عند
// الرجوع والخروج.
//
// الـpayload اللي بيتبعت للسيرفر هو نفسه اللي `save_journey_rooms` بتستقبله
// النهاردة — مفيش ميجريشن ولا تغيير في شكل البيانات.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/catalog_repository.dart';
import '../../../data/models.dart';
import 'room_journey.dart' show PickedRoom, roomsOf;
import 'journey_models.dart';
import 'journey_store.dart';

export 'journey_models.dart';
export 'journey_store.dart';

// ---------------------------------------------------------------------------
// الكنترولر.
// ---------------------------------------------------------------------------

class JourneyController extends FamilyNotifier<JourneyState, String> {
  /// الحفظ التلقائي بعد آخر تغيير.
  static const Duration saveDelay = Duration(milliseconds: 600);

  /// إعادة المحاولة لو الحفظ فشل — من غير ما نمنع العميل من أي حاجة.
  static const Duration retryDelay = Duration(seconds: 5);

  Timer? _timer;
  Timer? _retry;
  bool _saving = false;
  bool _again = false;

  /// القراءة الشغّالة دلوقتي. كل اللي بيستنى القراءة بيستنى نفس الـFuture —
  /// مش بيرجع على طول ويشوف الحالة لسه فاضية فيفتكر إن الطلب مش موجود.
  Future<void>? _reading;
  bool _roomsDirty = false;
  bool _projectDirty = false;
  final Set<String> _photoNotesDirty = <String>{};

  JourneyStore get _store => ref.read(journeyStoreProvider);

  bool _disposed = false;

  @override
  JourneyState build(String requestId) {
    ref.onDispose(() {
      _disposed = true;
      _timer?.cancel();
      _retry?.cancel();
    });
    Future<void>.microtask(load);
    return JourneyState(requestId: requestId);
  }

  // --- قراءة -------------------------------------------------------------

  /// الطلب لسه ما اتعملش: الاختيار بيعيش في الحالة، ومفيش شبكة.
  bool get _noDraft => arg.isEmpty || arg == 'new';

  Future<void> load() {
    final running = _reading;
    if (running != null) return running;
    if (state.loaded) return Future<void>.value();
    return _read();
  }

  /// قراءة تانية من السيرفر — بعد رفع صور مثلًا، عشان الشاشة تشوفها.
  Future<void> reload() => _read();

  /// اللي الشاشات بتناديه قبل ما ترسم: بتستنى القراءة، ولو كانت فشلت
  /// بتحاول تاني — عشان «جرّب تاني» يقرا تاني فعلًا.
  Future<void> ensureRead() async {
    if (state.readFailed) return reload();
    await load();
  }

  /// القراءة نفسها. لو فيه قراءة شغّالة بترجّعها بدل ما تبدأ واحدة تانية،
  /// فاللي بينتظرها بيستنى قراءة حقيقية.
  Future<void> _read() {
    final running = _reading;
    if (running != null) return running;
    final read = _fetch().whenComplete(() => _reading = null);
    _reading = read;
    return read;
  }

  Future<void> _fetch() async {
    if (_noDraft) {
      // اختيار أوض قبل وجود مسودة — مفيش حاجة تتقري.
      state = state.copyWith(loaded: true);
      return;
    }
    // مفيش أي تعديل على الحالة قبل أول await: الشاشات بتنادي ensureRead من
    // initState، وأي setState للبروفايدر جوه البناء بيرمي في Riverpod.
    try {
      // القراءتين مع بعض مش ورا بعض: الطلب والصور حاجتين مستقلتين،
      // فاستناهم بالتوازي بيوفّر رحلة شبكة كاملة في كل قراءة.
      final read = await Future.wait<Object?>(
        <Future<Object?>>[
          _store.fetchRequest(arg),
          _store.fetchPhotos(arg),
        ],
        // أول خطأ بيرجع على طول، مش بيستنى القراءة التانية تخلص.
        eagerError: true,
      );
      final request = read[0] as Map<String, dynamic>?;
      final photos = read[1] as List<RequestPhoto>;
      final saved = <RoomDraft>[
        for (final row in roomsOf(request)) RoomDraft.fromJson(row),
      ];
      // الأوض اللي العميل اختارها قبل ما القراءة ترجع لسه مش على السيرفر.
      // مسحها من الحالة معناه إن العميل يرجع خطوة لورا («الأوضة مش موجودة»)،
      // فبتفضل في مكانها وبتتحفظ بعد القراءة.
      final pending = <RoomDraft>[
        for (final room in state.rooms)
          if (room.roomKey.isNotEmpty &&
              !saved.any((s) => s.roomKey == room.roomKey))
            room,
      ];
      final rooms = <RoomDraft>[...saved, ...pending];
      if (pending.isNotEmpty) _roomsDirty = true;
      state = JourneyState(
        requestId: arg,
        rooms: rooms,
        project:
            _projectDirty ? state.project : ProjectDraft.fromRequest(request),
        photos: photos,
        categoryId: _categoryOf(request, rooms),
        // الحفظ اللي كان شغّال بيخلص على الحالة الجديدة، فمش بنسيب
        // «بيتحفظ…» معلّقة لو القراءة رجعت وهو شغّال.
        save: state.save == JourneySave.saving
            ? JourneySave.pending
            : state.save,
        loaded: true,
        readFailed: false,
      );
      if (pending.isNotEmpty) _schedule();
    } catch (e) {
      state = state.copyWith(
        loaded: true,
        readFailed: true,
        error: 'مش قادرين نقرا الطلب، جرّب تاني.',
        errorEn: 'We cannot read the request right now. Try again.',
      );
    }
  }

  String _categoryOf(Map<String, dynamic>? request, List<RoomDraft> rooms) {
    final own = request?['category_id'];
    if (own is String && own.trim().isNotEmpty) return own.trim();
    for (final room in rooms) {
      if (room.categoryId.trim().isNotEmpty) return room.categoryId.trim();
    }
    return '';
  }

  // --- الأوض -------------------------------------------------------------

  /// بتضيف أوضة من الاختيار. لو موجودة بنفس المفتاح، مفيش حاجة بتتغير.
  void pickRoom(PickedRoom room) {
    if (state.rooms.any((r) => r.roomKey == room.roomKey)) return;
    final rooms = <RoomDraft>[...state.rooms, RoomDraft.fromPicked(room)];
    _update(
      state.copyWith(
        rooms: rooms,
        categoryId: state.categoryId.isEmpty
            ? room.categoryId
            : state.categoryId,
      ),
      rooms: true,
    );
  }

  /// الأوض اللي العميل شالها بإيده — السيرفر بيمسح دي بس.
  /// أوضة مش موجودة في الحمولة لسبب تاني بتفضل محفوظة.
  final Set<String> _removedKeys = <String>{};

  /// بتشيل أوضة بقرار صريح من العميل بس.
  void removeRoom(String roomKey) {
    final rooms = <RoomDraft>[
      for (final r in state.rooms)
        if (r.roomKey != roomKey) r,
    ];
    if (rooms.length == state.rooms.length) return;
    _removedKeys.add(roomKey);
    _update(state.copyWith(rooms: rooms), rooms: true);
  }

  void _patchRoom(int index, RoomDraft Function(RoomDraft) change) {
    if (index < 0 || index >= state.rooms.length) return;
    final rooms = <RoomDraft>[...state.rooms];
    rooms[index] = change(rooms[index]);
    _update(state.copyWith(rooms: rooms), rooms: true);
  }

  // --- الصور -------------------------------------------------------------

  void addPhoto(RequestPhoto photo) {
    if (state.photos.any((p) => p.id == photo.id)) return;
    state = state.copyWith(photos: <RequestPhoto>[...state.photos, photo]);
  }

  /// قسم الأوضة اتحدد من الكتالوج بعد الاختيار — الحفظ بيرفض أوضة من
  /// غير قسم، فبنكتبه على الأوضة قبل أي حفظ.
  void setRoomCategory(int index, String categoryId) {
    if (categoryId.trim().isEmpty) return;
    _patchRoom(
      index,
      (room) => room.categoryId == categoryId.trim()
          ? room
          : room.copyWith(categoryId: categoryId.trim()),
    );
  }

  void addPhotoIds(int index, List<String> ids) {
    if (ids.isEmpty) return;
    _patchRoom(index, (room) {
      final merged = <String>[...room.photoIds];
      for (final id in ids) {
        if (!merged.contains(id)) merged.add(id);
      }
      return room.copyWith(photoIds: merged);
    });
  }

  void removePhotoId(int index, String photoId) {
    _patchRoom(index, (room) => room.copyWith(
          photoIds: <String>[
            for (final id in room.photoIds)
              if (id != photoId) id,
          ],
        ));
    state = state.copyWith(
      photos: <RequestPhoto>[
        for (final p in state.photos)
          if (p.id != photoId) p,
      ],
    );
  }

  void setPhotoNote(String photoId, String note) {
    final text = note.trim();
    state = state.copyWith(
      photos: <RequestPhoto>[
        for (final p in state.photos)
          if (p.id == photoId)
            RequestPhoto(
              id: p.id,
              requestId: p.requestId,
              slotKey: p.slotKey,
              kind: p.kind,
              storagePath: p.storagePath,
              thumbPath: p.thumbPath,
              note: text.isEmpty ? null : text,
              sort: p.sort,
              roomIndex: p.roomIndex,
            )
          else
            p,
      ],
    );
    _photoNotesDirty.add(photoId);
    _schedule();
  }

  // --- المكان ------------------------------------------------------------

  void setPlaceReady(int index, String value) =>
      _patchRoom(index, (room) => room.copyWith(placeReady: value));

  /// null = شيل صورة المكان (مش «سيب اللي كان»).
  void setPlacePhoto(int index, String? photoId) => _patchRoom(
        index,
        (room) => room.copyWith(placePhotoId: photoId, clearPlacePhoto: true),
      );

  // --- الأسئلة -----------------------------------------------------------

  void toggleNeed(int index, String value) => _patchRoom(index, (room) {
        final needs = <String>[...room.needs];
        if (needs.contains(value)) {
          needs.remove(value);
        } else {
          needs.add(value);
        }
        return room.copyWith(needs: needs);
      });

  void setNeeds(int index, List<String> values) =>
      _patchRoom(index, (room) => room.copyWith(needs: values));

  void setStyle(int index, String? value) =>
      _patchRoom(index, (room) => room.copyWith(style: value));

  void setLevel(int index, String? value) =>
      _patchRoom(index, (room) => room.copyWith(level: value));

  void setDoors(int index, String? value) =>
      _patchRoom(index, (room) => room.copyWith(doors: value));

  void setChairs(int index, String? value) =>
      _patchRoom(index, (room) => room.copyWith(chairs: value));

  void setKitchen(int index, Map<String, dynamic> value) =>
      _patchRoom(index, (room) => room.copyWith(kitchen: value));

  /// إجابة سؤال من أسئلة الكتالوج الجديدة: الاختيارات بمفاتيحها.
  /// لستة فاضية = السؤال اتلغى، فالمفتاح بيتشال من الحمولة.
  void setRoomAnswer(int index, String key, List<String> optionKeys) =>
      _patchRoom(index, (room) {
        final answers = <String, List<String>>{...room.answers};
        if (optionKeys.isEmpty) {
          answers.remove(key);
        } else {
          answers[key] = <String>[...optionKeys];
        }
        return room.copyWith(answers: answers);
      });

  // --- المقاسات والملاحظات -----------------------------------------------

  void setField(int index, String key, num? valueCm, String source) =>
      _patchRoom(index, (room) {
        final fields = <String, dynamic>{
          ...room.fields,
          key: <String, dynamic>{
            'label': (room.fields[key] is Map)
                ? (room.fields[key] as Map)['label']
                : null,
            'value_cm': valueCm,
            'source': source,
          },
        };
        return room.copyWith(fields: fields);
      });

  void setRoomNotes(int index, String text) =>
      _patchRoom(index, (room) => room.copyWith(notes: text));

  // --- الطلب -------------------------------------------------------------

  void setPriorities(List<String> values) => _update(
        state.copyWith(project: state.project.copyWith(priorities: values)),
        project: true,
      );

  /// «محتاج الشغل إمتى؟» — سؤال على الطلب كله، وnull = مفيش اختيار.
  void setFinishTime(String? value) => _update(
        state.copyWith(
          project: state.project.copyWith(
            finishTime: value,
            clearFinishTime: true,
          ),
        ),
        project: true,
      );

  /// الميزانية زي ما هي على الشاشة دلوقتي: القيمة الفاضية بتمسح المحفوظ،
  /// مش بتسيب المبلغ القديم.
  void setBudget({String? band, int? min, int? max}) => _update(
        state.copyWith(
          project: state.project.copyWith(
            budgetBand: band,
            budgetMin: min,
            budgetMax: max,
            clearBudgetRange: true,
          ),
        ),
        project: true,
      );

  // --- بوابة الانتقال -----------------------------------------------------

  /// روابط الصور الموقّعة اللي اتجهّزت قبل الانتقال — الشاشة الجاية
  /// بتقرا منها على طول، فبتفتح مليانة بدل ما تستنى الشبكة.
  final Map<String, String> _photoUrls = <String, String>{};
  Map<String, String> get photoUrls => _photoUrls;

  /// بتوقّع روابط الصور قبل ما الشاشة اللي هتعرضها تتفتح.
  Future<void> warmPhotos(Iterable<RequestPhoto> photos) async {
    final missing = <RequestPhoto>[
      for (final p in photos)
        if (p.storagePath.isNotEmpty && !_photoUrls.containsKey(p.id)) p,
    ];
    if (missing.isEmpty) return;
    final catalog = ref.read(catalogRepositoryProvider);
    final signed = await catalog.signedUrls(
      'request-media',
      missing.map((p) => p.storagePath),
    );
    for (final p in missing) {
      final url = signed[p.storagePath] ?? '';
      if (url.isNotEmpty) _photoUrls[p.id] = url;
    }
  }


  /// بتجهّز الخطوة الجاية والشاشة الحالية في مكانها.
  ///
  /// الشريط بيظهر طول ما التحضير شغال، والانتقال بيحصل بعد ما البيانات
  /// تبقى جاهزة — فالشاشة الجاية بتتفتح مليانة على طول، مش فاضية.
  Future<void> prepareStep(Future<void> Function() work) async {
    if (state.preparing) return;
    state = state.copyWith(preparing: true);
    try {
      await work();
    } catch (_) {
      // التحضير اللي يفشل مابيمنعش الانتقال: الشاشة الجاية عندها
      // حالتها ورسالة الخطأ بتاعتها.
    } finally {
      if (!_disposed) state = state.copyWith(preparing: false);
    }
  }

  // --- الحفظ -------------------------------------------------------------

  void _update(JourneyState next, {bool rooms = false, bool project = false}) {
    _roomsDirty = _roomsDirty || rooms;
    _projectDirty = _projectDirty || project;
    state = next.copyWith(save: JourneySave.pending);
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(saveDelay, flush);
  }

  /// حفظ فوري. بيرجع true لو الحفظ نجح — بس **مش** شرط للخروج:
  /// البيانات بتفضل في الذاكرة وإعادة المحاولة بتكمل لوحدها.
  /// آخر رسالة خطأ من الحفظ — للشاشات اللي عايزة تقولها للعميل من غير ما
  /// تقرا state (اللي هو protected).
  String? get lastError => state.error;

  Future<bool> flush() async {
    _timer?.cancel();
    if (_noDraft) {
      // مفيش مسودة: الاختيار محفوظ في الحالة وبس، ويتحفظ وقت «كمّل».
      state = state.copyWith(save: JourneySave.idle, clearError: true);
      return true;
    }
    // الكتابة قبل القراءة بتمسح اللي على السيرفر: بنستنى القراءة الأول.
    if (state.readFailed) {
      await reload();
      if (_disposed) return false;
      if (state.readFailed) return false;
    } else {
      await load();
      if (_disposed) return false;
    }
    if (!state.loaded) return true;
    if (_saving) {
      // فيه حفظ شغّال: بنسجّل إن فيه نسخة أحدث تتكتب بعده.
      _again = true;
      return true;
    }
    _saving = true;
    final snapshot = state;
    final roomsDirty = _roomsDirty;
    final projectDirty = _projectDirty;
    final notesDirty = <String>[..._photoNotesDirty];
    _roomsDirty = false;
    _projectDirty = false;
    _photoNotesDirty.clear();
    state = state.copyWith(save: JourneySave.saving, clearError: true);
    try {
      if (roomsDirty) {
        final removed = _removedKeys.toList();
        await _store.saveRooms(
          arg,
          <Map<String, dynamic>>[for (final r in snapshot.rooms) r.toJson()],
          categoryId:
              snapshot.categoryId.isEmpty ? null : snapshot.categoryId,
          removedRoomKeys: removed,
        );
        _removedKeys.removeAll(removed);
      }
      if (projectDirty) {
        await _store.saveProject(
          arg,
          priorities: snapshot.project.priorities,
          budgetBand: snapshot.project.budgetBand,
          budgetMin: snapshot.project.budgetMin,
          budgetMax: snapshot.project.budgetMax,
          finishTime: snapshot.project.finishTime,
        );
      }
      for (final id in notesDirty) {
        final photo = snapshot.photos.where((p) => p.id == id);
        if (photo.isEmpty) continue;
        await _store.savePhotoNote(id, photo.first.note);
      }
      // الشاشة قفلت والحفظ خلص: مفيش حالة تتكتب، والحفظ نجح فعلًا.
      if (_disposed) return true;
      state = state.copyWith(save: JourneySave.saved, clearError: true);
      return true;
    } catch (e) {
      // الحفظ فشل: الحالة زي ما هي في الذاكرة، ومفيش خروج بيتقفل.
      _roomsDirty = _roomsDirty || roomsDirty;
      _projectDirty = _projectDirty || projectDirty;
      _photoNotesDirty.addAll(notesDirty);
      final text = e.toString();
      if (text.contains('category_required')) {
        // السيرفر مالقاش القسم: إعادة المحاولة مش هتحل حاجة، بنقول للعميل.
        _retry?.cancel();
        if (!_disposed) {
          state = state.copyWith(
            save: JourneySave.failed,
            error: 'مش قادرين نحدد قسم الأوضة دي · كلّمنا وقولنا القسم اللي اخترته',
            errorEn: 'We cannot set the section for this room. Message us and '
                'tell us the section you picked.',
          );
        }
        return false;
      }
      if (text.contains('request_locked') ||
          text.contains('request_already_submitted')) {
        // الطلب اتقفل بعد الإرسال: كل محاولة حفظ هترجع بنفس الرفض، فمفيش
        // مؤقت إعادة محاولة — بنقول للعميل إن التعديل بقى طلب تغيير.
        _retry?.cancel();
        if (!_disposed) {
          state = state.copyWith(
            save: JourneySave.failed,
            error: 'الطلب اتقفل بعد الإرسال · أي تعديل يبقى طلب تغيير من الفريق',
            errorEn: 'The request is locked after sending. Any change becomes a '
                'change request from the team.',
          );
        }
        return false;
      }
      if (!_disposed) {
        state = state.copyWith(
          save: JourneySave.failed,
          error: 'مش قادرين نحفظ دلوقتي · البيانات محفوظة عندك وهنحاول تاني',
          errorEn: 'We cannot save right now. Your data is kept here and we '
              'will try again.',
        );
      }
      _retry?.cancel();
      _retry = Timer(retryDelay, flush);
      return false;
    } finally {
      _saving = false;
      if (_again) {
        _again = false;
        _schedule();
      }
    }
  }

  /// إعادة المحاولة اليدوية من بانر الخطأ.
  Future<bool> retry() {
    _retry?.cancel();
    return flush();
  }
}

final journeyControllerProvider =
    NotifierProvider.family<JourneyController, JourneyState, String>(
  JourneyController.new,
);
