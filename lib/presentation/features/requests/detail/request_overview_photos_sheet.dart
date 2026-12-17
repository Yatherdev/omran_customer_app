part of 'request_overview.dart';


// -----------------------------------------------------------------------------
// شيت الصور
// -----------------------------------------------------------------------------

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
  static const double _photosChromeH = 282;

  final _picker = ImagePicker();
  late List<RequestPhoto> _photos;
  final Map<String, String> _urls = <String, String>{};
  int _tab = 0;
  int _page = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _photos = widget.photos;
    _urls.addAll(widget.urls);
  }

  bool get _multi => widget.rooms.length > 1;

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
    final sheetH = screenH * 0.82;
    final isSingle = widget.rooms.isEmpty;
    final chrome = _photosChromeH - (isSingle ? 24 : 0);
    final photoH = (sheetH - chrome).clamp(200.0, screenH * 0.62);
    final photos = _activePhotos;
    final current = photos.isEmpty
        ? null
        : photos[_page.clamp(0, photos.length - 1)];
    final totalAll = _photos.length;
    final roomCount = widget.rooms.isEmpty
        ? 1
        : _photos.map((p) => p.roomIndex).toSet().length;

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (context, scroll) {
        return Container(
          decoration: const BoxDecoration(
            color: _cSheet,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: ListView(
            controller: scroll,
            padding: EdgeInsets.zero,
            children: [
              _SheetHandle(),
              _SheetHeader(
                title: 'صور طلبك',
                subtitle: widget.rooms.isEmpty
                    ? '${_photoCountWord(totalAll)} · قسم واحد'
                    : '${arDigits(totalAll)} صور في ${arDigits(roomCount)} أوض',
                onClose: () => Navigator.of(context).pop(),
              ),
              if (widget.requestId != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => context.push(
                      '/request/${widget.requestId}/expert-notes',
                    ),
                    icon: const Icon(Icons.sticky_note_2_outlined, size: 18),
                    label: const Text('ملاحظات الخبير على صورك'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                    ),
                  ),
                ),
              if (_multi) ...[
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: _roomsSubGap),
                  child: _RoomsStrip(
                    rooms: <String>[for (final i in _tabIndexes) _roomLabel(i)],
                    selected: _tab,
                    onSelected: (i) => setState(() {
                      _tab = i;
                      _page = 0;
                    }),
                  ),
                ),
                const SizedBox(height: _roomsStripBottomGap),
              ] else if (_roomLabel(_activeIndex).isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    top: _roomsSubGap,
                    start: 20,
                    end: 20,
                  ),
                  child: Text(
                    _roomLabel(_activeIndex),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: _s(context, 3.1, 10.5, 13),
                      fontWeight: FontWeight.w700,
                      color: _cBrown,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              // الصورة الكبيرة.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: photoH,
                    color: _cPhotoBg,
                    child: photos.isEmpty
                        ? const Center(
                            child: Text(
                              'مفيش صور في الأوضة دي',
                              style: TextStyle(color: _cSub),
                            ),
                          )
                        : PageView.builder(
                            itemCount: photos.length,
                            onPageChanged: (i) => setState(() => _page = i),
                            itemBuilder: (context, i) {
                              final url = _urls[photos[i].id] ?? '';
                              return Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (url.isEmpty)
                                    const ColoredBox(color: _cPhotoBg)
                                  else
                                    Image.network(
                                      url,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          const ColoredBox(color: _cPhotoBg),
                                    ),
                                  if (photos.length > 1)
                                    PositionedDirectional(
                                      start: 12,
                                      bottom: 12,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.ink.withValues(
                                            alpha: 0.55,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Text(
                                          '${arDigits(_page + 1)} من ${arDigits(photos.length)}',
                                          style: TextStyle(
                                            fontSize: _s(context, 2.4, 8, 10),
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // شريط المصغرات + مربع الإضافة.
              SizedBox(
                height: _s(context, 9.8, 32, 42),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    for (var i = 0; i < photos.length; i++) ...[
                      _Thumb(
                        url: _urls[photos[i].id] ?? '',
                        selected: i == _page,
                        onTap: () => setState(() => _page = i),
                      ),
                      const SizedBox(width: 8),
                    ],
                    _AddThumb(onTap: _busy ? null : _addPhotos),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // الزرارين.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    if (current != null)
                      Expanded(
                        child: _SheetAction(
                          label: 'احذف الصورة',
                          filled: false,
                          enabled: !_busy,
                          onTap: _deleteCurrent,
                        ),
                      ),
                    if (current != null) const SizedBox(width: 10),
                    Expanded(
                      child: _SheetAction(
                        label: 'أضف صور',
                        filled: true,
                        enabled: !_busy,
                        onTap: _addPhotos,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'اسحب لتقلّب · واضغط على الصورة الصغيرة للانتقال',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: context.sizes.f(10), color: _cHint),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  String _photoCountWord(int n) {
    if (n == 1) return 'صورة واحدة';
    if (n == 2) return 'صورتان';
    if (n <= 10) return '${arDigits(n)} صور';
    return '${arDigits(n)} صورة';
  }

  /// كارت التأكيد المشترك: أيقونة دائرية فوق + عنوان وسطر + زرارين.
  Widget _confirmCard(
    BuildContext context, {
    required IconData icon,
    required Color iconBg,
    required Color iconFg,
    required Color actionBg,
    required Color actionFg,
    required String title,
    required String body,
    required String confirmLabel,
    Widget? preview,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Dialog(
      backgroundColor: cs.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 21, color: iconFg),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: context.sizes.f(15.5),
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                body,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: context.sizes.f(12),
                  height: 1.6,
                  color: cs.onSurfaceVariant,
                ),
              ),
              if (preview != null) ...[
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(width: 88, height: 88, child: preview),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _dialogButton(
                      context,
                      label: 'إلغاء',
                      bg: cs.surfaceContainerHighest,
                      fg: cs.onSurfaceVariant,
                      onTap: () => Navigator.pop(context, false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _dialogButton(
                      context,
                      label: confirmLabel,
                      bg: actionBg,
                      fg: actionFg,
                      onTap: () => Navigator.pop(context, true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dialogButton(
    BuildContext context, {
    required String label,
    required Color bg,
    required Color fg,
    required VoidCallback onTap,
  }) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: context.sizes.f(13),
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ),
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('حصلت مشكلة — جرّب تاني')));
      }
    }
  }

  Future<void> _ensureLocalUrls(List<RequestPhoto> photos) async {
    final repo = ref.read(catalogRepositoryProvider);
    var changed = false;
    for (final p in photos) {
      if (_urls.containsKey(p.id)) continue;
      try {
        _urls[p.id] = await repo.signedUrl('request-media', p.storagePath);
      } catch (e) {
        logError('request_overview._ensureLocalUrls', e);
        _urls[p.id] = '';
      }
      changed = true;
    }
    if (changed && mounted) setState(() {});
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
        showAppToast(context, 'الحد ٨ صور للطلب');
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
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          final cs = Theme.of(dialogContext).colorScheme;
          final single = picked.length == 1;
          return _confirmCard(
            dialogContext,
            icon: Icons.add,
            iconBg: cs.primaryContainer,
            iconFg: cs.onPrimaryContainer,
            actionBg: cs.primary,
            actionFg: cs.onPrimary,
            title: single
                ? 'إضافة الصورة'
                : 'إضافة ${arDigits(picked.length)} صور',
            body: body,
            confirmLabel: 'إضافة',
            preview: single
                ? Image.file(
                    File(picked.first.path),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  )
                : null,
          );
        },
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('مش قادرين نرفع الصور — جرّب تاني')),
        );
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final cs = Theme.of(dialogContext).colorScheme;
        return _confirmCard(
          dialogContext,
          icon: Icons.delete_outline,
          iconBg: cs.errorContainer,
          iconFg: cs.onErrorContainer,
          actionBg: cs.error,
          actionFg: cs.onError,
          title: 'حذف الصورة',
          body: 'سيتم حذف الصورة من الطلب نهائيًا.',
          confirmLabel: 'حذف',
        );
      },
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(requestRepositoryProvider).deletePhoto(target);
      await _refresh();
    } catch (e) {
      logError('request_overview._deleteCurrent', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('مش قادرين نمسح الصورة — جرّب تاني')),
        );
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