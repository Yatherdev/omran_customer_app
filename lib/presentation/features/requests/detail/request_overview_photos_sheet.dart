part of 'request_overview.dart';

class _PhotosSheet extends ConsumerStatefulWidget {
  const _PhotosSheet({
    required this.requestId,
    required this.rooms,
    required this.singleRoomName,
    required this.photos,
    required this.urls,
    required this.onChanged,
  });

  final String? requestId;
  final List<Map<String, dynamic>> rooms;
  final String? singleRoomName;
  final List<RequestPhoto> photos;
  final Map<String, String> urls;
  final void Function(List<RequestPhoto>) onChanged;

  @override
  ConsumerState<_PhotosSheet> createState() => _PhotosSheetState();
}

class _PhotosSheetState extends ConsumerState<_PhotosSheet> {
  final _picker = ImagePicker();
  late List<RequestPhoto> _photos;
  final Map<String, String> _urls = <String, String>{};
  final int _tab = 0;
  int _page = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _photos = widget.photos;
    _urls.addAll(widget.urls);
  }

  /// الفهارس المعروضة في التابات: أوض الطلب + أي أوضة زيادة فيها صور.
  List<int> get _tabIndexes {
    final out = <int>[];
    final roomCount = widget.rooms.isEmpty ? 1 : widget.rooms.length;
    for (var i = 0; i < roomCount; i++) {
      out.add(i);
    }
    for (final p in _photos) {
      if (p.roomIndex >= roomCount && !out.contains(p.roomIndex)) {
        out.add(p.roomIndex);
      }
    }
    out.sort();
    return out;
  }

  int get _activeIndex => _tabIndexes[_tab.clamp(0, _tabIndexes.length - 1)];

  List<RequestPhoto> get _activePhotos => _photosOf(_activeIndex);

  List<RequestPhoto> _photosOf(int roomIndex) => <RequestPhoto>[
    for (final p in _photos)
      if (p.roomIndex == roomIndex) p,
  ];

  String _roomLabel(int index) {
    if (widget.rooms.isEmpty) return widget.singleRoomName ?? '';
    if (index < widget.rooms.length) {
      return (widget.rooms[index]['name_ar'] as String?) ??
          'أوضة ${arDigits(index + 1)}';
    }
    return 'أخرى';
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    final photos = _activePhotos;
    final id = widget.requestId;
    // الشيت على قد محتواه: المحتوى القليل ميسيبش فراغ كبير تحته،
    // والسقف هو نفس ارتفاع الشيت القديم لو المحتوى كبر.
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: screenH * 0.82),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // الشريط العلوي: قفل الشيت وملاحظات الخبير — الاتنين كانوا في
          // الشيت القديم وبيفضلوا زي ما هما.
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.s8,
              AppSpace.s6,
              AppSpace.s8,
              0,
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.close_rounded,
                      color: AppColors.heading),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                if (id != null)
                  TextButton.icon(
                    onPressed: () =>
                        context.push('/request/$id/expert-notes'),
                    icon: const Icon(Icons.sticky_note_2_outlined, size: 18),
                    label: const Text('ملاحظات الخبير على صورك'),
                    style:
                        TextButton.styleFrom(foregroundColor: AppColors.primary),
                  ),
              ],
            ),
          ),
          Flexible(
            child: PhotoSheetView(
              photos: [
                for (var i = 0; i < photos.length; i++)
                  OmranSheetPhoto(
                    url: _urls[photos[i].id] ?? '',
                    index: i + 1,
                    note: photos[i].note ?? '',
                  ),
              ],
              countLine: '${arDigits(photos.length)} صور',
              onAdd: _addPhotos,
              onDelete: _deleteCurrent,
              onOpen: (i) => setState(() => _page = i),
              selectedIndex: photos.isEmpty ? null : _page,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _refresh() async {
    final id = widget.requestId;
    if (id == null) return;
    try {
      final repo = ref.read(requestRepositoryProvider);
      final updated = await repo.fetchPhotos(id);
      widget.onChanged(updated);
      if (!mounted) return;
      // حدّث القايمة المحلية وعناوين الصور الجديدة.
      setState(() {
        _photos = updated;
        _page = _page.clamp(0, updated.isEmpty ? 0 : updated.length - 1);
      });
      await _ensureLocalUrls(updated);
    } catch (e) {
      logError('request_overview._refresh', e);
      if (mounted) {
        showOmranToast(context, 'حصلت مشكلة، جرّب تاني.');
      }
    }
  }

  Future<void> _ensureLocalUrls(List<RequestPhoto> photos) async {
    final repo = ref.read(catalogRepositoryProvider);
    final missing = <RequestPhoto>[
      for (final p in photos)
        if (!_urls.containsKey(p.id)) p,
    ];
    if (missing.isEmpty) return;
    final signed = await repo.signedUrls('request-media', <String>[
      for (final p in missing) p.storagePath,
    ]);
    if (!mounted) return;
    setState(() {
      for (final p in missing) {
        _urls[p.id] = signed[p.storagePath] ?? '';
      }
    });
  }

  Future<void> _addPhotos() async {
    final id = widget.requestId;
    if (id == null || _busy) return;
    setState(() => _busy = true);
    try {
      // نفس حد الكاميرا: ٨ صور للطلب.
      const maxPhotos = 8;
      final remaining = maxPhotos - _photos.length;
      if (remaining <= 0) {
        showOmranToast(context, 'الحد ٨ صور للطلب');
        setState(() => _busy = false);
        return;
      }
      final picked = (await _picker.pickMultiImage(
        imageQuality: 85,
        maxWidth: 2000,
      ))
          .take(remaining)
          .toList();
      if (picked.isEmpty || !mounted) return;
      final roomName = _roomLabel(_activeIndex);
      final body = roomName.isEmpty
          ? 'ستضاف إلى صور الطلب.'
          : 'ستضاف إلى صور $roomName.';
      final single = picked.length == 1;
      final confirmed = await showDialog<bool>(
        context: context,
        barrierColor: AppColors.scrim,
        builder: (dialogContext) => OmranDialog(
          title: single ? 'إضافة الصورة' : 'إضافة ${arDigits(picked.length)} صور',
          message: body,
          tone: OmranDialogTone.confirm,
          icon: Icons.add,
          primaryLabel: 'إضافة',
          onPrimary: () => Navigator.pop(dialogContext, true),
          secondaryLabel: 'إلغاء',
          onSecondary: () => Navigator.pop(dialogContext, false),
          child: single
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  child: Image.file(
                    File(picked.first.path),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                )
              : null,
        ),
      );
      if (confirmed != true || !mounted) return;
      final repo = ref.read(requestRepositoryProvider);
      for (final x in picked) {
        final bytes = await x.readAsBytes();
        final ext = x.name.contains('.') ? x.name.split('.').last : 'jpg';
        await repo.addPhoto(
          requestId: id,
          bytes: bytes,
          roomIndex: _activeIndex,
          contentType: _mimeOf(ext),
          ext: ext,
        );
      }
      await _refresh();
    } catch (e) {
      logError('request_overview._addPhotos', e);
      if (mounted) {
        showOmranToast(context, 'مش قادرين نرفع الصور، جرّب تاني.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteCurrent() async {
    final id = widget.requestId;
    final photos = _activePhotos;
    if (id == null || _busy || photos.isEmpty) return;
    final target = photos[_page.clamp(0, photos.length - 1)];
    final confirmed = await showOmranConfirm(
      context,
      title: 'حذف الصورة',
      message: 'سيتم حذف الصورة من الطلب نهائيًا.',
      confirmLabel: 'حذف',
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(requestRepositoryProvider).deletePhoto(target);
      await _refresh();
    } catch (e) {
      logError('request_overview._deleteCurrent', e);
      if (mounted) {
        showOmranToast(context, 'مش قادرين نمسح الصورة، جرّب تاني.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _mimeOf(String ext) => switch (ext.toLowerCase()) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    'heic' || 'heif' => 'image/heic',
    _ => 'image/jpeg',
  };
}