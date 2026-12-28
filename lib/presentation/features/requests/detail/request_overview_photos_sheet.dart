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
  int _tab = 0;
  int _page = 0;
  bool _busy = false;

  /// حد الطلب كله — صور التصميم وصور المكان مع بعض.
  static const int _maxPhotos = 8;

  /// حد صور المكان، نفس حد بلوك «صور المكان» في نفس الشاشة
  /// (space_photos_block) عشان الرقم يبقى واحد في المكانين.
  static const int _maxPlacePhotos = 4;

  @override
  void initState() {
    super.initState();
    _photos = widget.photos;
    _urls.addAll(widget.urls);
  }

  /// تبويبين: صور التصميم وصور المكان. مش بالأوض — النوع هو اللي بيفرق.
  static const int _designTab = 0;
  static const int _placeTab = 1;

  bool get _onPlaceTab => _tab == _placeTab;

  int get _activeIndex => _tab.clamp(_designTab, _placeTab);

  List<RequestPhoto> get _activePhotos => _photosOf(_activeIndex);

  List<RequestPhoto> _photosOf(int tab) {
    if (tab == _placeTab) {
      return <RequestPhoto>[
        for (final p in _photos)
          if (p.kind == 'place') p,
      ];
    }
    return <RequestPhoto>[
      for (final p in _photos)
        if (p.kind != 'place') p,
    ];
  }

  String _tabLabel(int tab, AppLocalizations l10n) =>
      tab == _placeTab ? l10n.placePhotos : l10n.designPhotos;

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    final photos = _activePhotos;
    final id = widget.requestId;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: screenH * 0.82),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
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
                    label: Text(AppLocalizations.of(context)
                        .expertNotesOnPhotos),
                    style:
                        TextButton.styleFrom(foregroundColor: AppColors.primary),
                  ),
              ],
            ),
          ),
          Flexible(
            child: PhotoSheetView(
              header: PhotosKindTabs(
                labels: <String>[
                  _tabLabel(_designTab, AppLocalizations.of(context)),
                  _tabLabel(_placeTab, AppLocalizations.of(context)),
                ],
                selectedIndex: _activeIndex,
                onChanged: (i) => setState(() {
                  _tab = i;
                  _page = 0;
                }),
              ),
              photos: [
                for (var i = 0; i < photos.length; i++)
                  OmranSheetPhoto(
                    url: _urls[photos[i].id] ?? '',
                    index: i + 1,
                    note: photos[i].note ?? '',
                  ),
              ],
              countLine: AppLocalizations.of(context).photosCountValue(
                  AppFormats.of(AppLocalizations.of(context).localeName)
                      .digits(photos.length)),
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
      setState(() {
        _photos = updated;
        _page = _page.clamp(0, updated.isEmpty ? 0 : updated.length - 1);
      });
      await _ensureLocalUrls(updated);
    } catch (e) {
      logError('request_overview._refresh', e);
      if (mounted) {
        showOmranToast(
          context,
          failureFrom(e, operation: 'refresh_photos').message,
          tone: OmranDialogTone.danger,
        );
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
      final isPlace = _onPlaceTab;
      final remaining = isPlace
          ? _maxPlacePhotos - _photosOf(_placeTab).length
          : _maxPhotos - _photos.length;
      if (remaining <= 0) {
        showOmranToast(
          context,
          isPlace
              ? AppLocalizations.of(context).photoLimitPlace(
                  AppFormats.of(AppLocalizations.of(context).localeName)
                      .digits(_maxPlacePhotos))
              : AppLocalizations.of(context).photoLimitRequest(
                  AppFormats.of(AppLocalizations.of(context).localeName)
                      .digits(_maxPhotos)),
        );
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
      final body = isPlace
          ? AppLocalizations.of(context).addedToPlacePhotos
          : AppLocalizations.of(context).addedToDesignPhotos;
      final single = picked.length == 1;
      final confirmed = await showDialog<bool>(
        context: context,
        barrierColor: AppColors.scrim,
        builder: (dialogContext) => OmranDialog(
          title: single
              ? AppLocalizations.of(context).addPhotoTitle
              : AppLocalizations.of(context).addPhotosCount(
                  AppFormats.of(AppLocalizations.of(context).localeName)
                      .digits(picked.length)),
          message: body,
          tone: OmranDialogTone.confirm,
          icon: Icons.add,
          primaryLabel: AppLocalizations.of(context).addPhotoAction,
          onPrimary: () => Navigator.pop(dialogContext, true),
          secondaryLabel: AppLocalizations.of(context).cancel,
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
          kind: isPlace ? 'place' : 'reference',
          folder: isPlace ? 'place' : null,
          linkRoom: !isPlace,
          contentType: _mimeOf(ext),
          ext: ext,
        );
      }
      await _refresh();
    } catch (e) {
      logError('request_overview._addPhotos', e);
      if (mounted) {
        showOmranToast(context, AppLocalizations.of(context).uploadPhotosFailed);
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
      title: AppLocalizations.of(context).deletePhotoTitle,
      message: AppLocalizations.of(context).deletePhotoMessage,
      confirmLabel: AppLocalizations.of(context).deleteAction,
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
        showOmranToast(context, AppLocalizations.of(context).deletePhotoFailed);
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