import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/request_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';

/// C16 Guided camera [p24]: charcoal camera UI, guide frame, three shots
/// (wall / corner / tape), auto upload as kind=place.
class GuidedCameraScreen extends ConsumerStatefulWidget {
  const GuidedCameraScreen({super.key, required this.requestId});

  final String requestId;

  @override
  ConsumerState<GuidedCameraScreen> createState() =>
      _GuidedCameraScreenState();
}

class _GuidedCameraScreenState extends ConsumerState<GuidedCameraScreen>
    with WidgetsBindingObserver {
  static const _shotKeys = ['wall', 'corner', 'tape'];
  static const _shotLabels = ['الحيطة كاملة', 'الزاوية', 'شريط القياس'];

  CameraController? _controller;
  int _shotIndex = 0;
  int _placeCount = 0;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  Future<void> _init() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw StateError('no camera');
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      if (mounted) setState(() => _controller = controller);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'مش قادرين نشغّل الكاميرا');
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      c.dispose();
      _controller = null;
    } else if (state == AppLifecycleState.resumed) {
      _init();
    }
  }

  String get _currentShot =>
      _shotIndex < _shotKeys.length
          ? '${_shotIndex + 1} · ${_shotLabels[_shotIndex]}'
          : 'لقطة إضافية';

  Future<void> _capture() async {
    final c = _controller;
    if (c == null || _busy || !c.value.isInitialized) return;
    setState(() => _busy = true);
    try {
      final file = await c.takePicture();
      final bytes = await file.readAsBytes();
      final slot = _shotIndex < _shotKeys.length
          ? _shotKeys[_shotIndex]
          : 'extra$_placeCount';
      await ref.read(requestRepositoryProvider).addPhoto(
            requestId: widget.requestId,
            slotKey: slot,
            kind: 'place',
            bytes: bytes,
          );
      if (mounted) {
        setState(() {
          _shotIndex++;
          _placeCount++;
          _busy = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('الصورة مترفعتش، حاول تاني')),
        );
      }
    }
  }

  Future<void> _fromGallery() async {
    final picked = await ImagePicker().pickMultiImage(
      maxWidth: 1920,
      imageQuality: 85,
    );
    if (picked.isEmpty || !mounted) return;
    setState(() => _busy = true);
    var failures = 0;
    for (final f in picked) {
      try {
        final bytes = await f.readAsBytes();
        final slot = _shotIndex < _shotKeys.length
            ? _shotKeys[_shotIndex]
            : 'extra$_placeCount';
        await ref.read(requestRepositoryProvider).addPhoto(
              requestId: widget.requestId,
              slotKey: slot,
              kind: 'place',
              bytes: bytes,
            );
        _shotIndex++;
        _placeCount++;
      } catch (_) {
        failures++;
      }
    }
    if (mounted) {
      setState(() => _busy = false);
      if (failures > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('بعض الصور مترفعتش')),
        );
      }
    }
  }

  String _hint() {
    if (_shotIndex == 0) return 'قف قدام الحيطة وخلي الأرضية والسقف ظاهرين';
    if (_shotIndex == 1) return 'صوّر زاوية المكان اللي هيتحط فيه الشكل';
    if (_shotIndex == 2) return 'حط شريط القياس في مكان واضح';
    return 'صوّر أي تفصيلة تانية مهمة';
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return Scaffold(
      backgroundColor: AppColors.cameraSurface,
      appBar: AppBar(
        backgroundColor: AppColors.cameraSurface,
        foregroundColor: AppColors.white,
        title: Text('صوّر المكان · $_placeCount'),
      ),
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.x6),
                child: Text(_error!,
                    style: AppText.body.copyWith(color: AppColors.white)),
              ),
            )
          : c == null || !c.value.isInitialized
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                Positioned.fill(
                  child: CameraPreview(c),
                ),
                // Guide frame + shot labels.
                Center(
                  child: Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.x8,
                    ),
                    height: MediaQuery.of(context).size.height * 0.45,
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.accentGold, width: 2),
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                  ),
                ),
                Positioned(
                  top: AppSpacing.x4,
                  left: 0,
                  right: 0,
                  child: Column(
                    children: [
                      Text(_currentShot,
                          style: AppText.section.copyWith(
                              color: AppColors.white)),
                      const SizedBox(height: AppSpacing.x1),
                      Text(_hint(),
                          style: AppText.caption.copyWith(
                              color: AppColors.oak200)),
                      const SizedBox(height: AppSpacing.x1),
                      Text(
                        'الصور ترفع تلقائي · 3 صور على الأقل',
                        style: AppText.tiny.copyWith(color: AppColors.oak300),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.x6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          IconButton(
                            iconSize: 32,
                            icon: const Icon(Icons.photo_library_outlined,
                                color: AppColors.white),
                            onPressed: _busy ? null : _fromGallery,
                          ),
                          GestureDetector(
                            onTap: _busy ? null : _capture,
                            child: Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.accentGold,
                                  width: 4,
                                ),
                              ),
                              child: Center(
                                child: _busy
                                    ? const SizedBox(
                                        width: 28,
                                        height: 28,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppColors.accentGold),
                                      )
                                    : Container(
                                        width: 56,
                                        height: 56,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: AppColors.white,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                          IconButton(
                            iconSize: 28,
                            icon: const Icon(Icons.check,
                                color: AppColors.white),
                            onPressed: () =>
                                context.push('/request/${widget.requestId}/review'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
