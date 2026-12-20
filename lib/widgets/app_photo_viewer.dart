import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme/theme.dart';
import 'app_image.dart';

/// عارض صور كامل الشاشة — واحد لكل التطبيق.
///
/// خلفية غامقة، سحب بين الصور، عدّاد «٢ من ٣» فوق، زرار إغلاق، وزوم
/// بإصبعين. بيقفل بالضغط على الخلفية أو بزر الرجوع.
Future<void> openPhotoViewer(
  BuildContext context, {
  required List<String> urls,
  int initial = 0,
}) {
  final photos = <String>[for (final u in urls) if (u.isNotEmpty) u];
  if (photos.isEmpty) return Future<void>.value();
  final start = initial < 0 || initial >= photos.length ? 0 : initial;
  return Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      opaque: true,
      barrierColor: AppColors.heading,
      transitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (_, __, ___) =>
          AppPhotoViewer(urls: photos, initial: start),
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

class AppPhotoViewer extends StatefulWidget {
  const AppPhotoViewer({super.key, required this.urls, this.initial = 0});

  final List<String> urls;
  final int initial;

  @override
  State<AppPhotoViewer> createState() => _AppPhotoViewerState();
}

class _AppPhotoViewerState extends State<AppPhotoViewer> {
  late final PageController _pages = PageController(initialPage: widget.initial);
  final TransformationController _zoom = TransformationController();
  late int _index = widget.initial;

  @override
  void dispose() {
    _pages.dispose();
    _zoom.dispose();
    super.dispose();
  }

  /// الصورة مكبّرة؟ ساعتها الضغط مش بيقفل — العميل بيبص على تفصيلة.
  bool get _zoomed => _zoom.value.getMaxScaleOnAxis() > 1.01;

  void _close() {
    if (_zoomed) {
      _zoom.value = Matrix4.identity();
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final single = widget.urls.length == 1;
    return Scaffold(
      backgroundColor: AppColors.heading,
      body: SafeArea(
        child: Stack(
          children: [
            PageView.builder(
              controller: _pages,
              itemCount: widget.urls.length,
              onPageChanged: (i) {
                _zoom.value = Matrix4.identity();
                setState(() => _index = i);
              },
              itemBuilder: (context, i) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _close,
                child: InteractiveViewer(
                  transformationController: i == _index ? _zoom : null,
                  minScale: 1,
                  maxScale: 4,
                  child: Center(
                    child: AppImage(
                      url: widget.urls[i],
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              top: 0,
              start: 0,
              end: 0,
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    tooltip: 'إغلاق',
                    icon: const Icon(Icons.close, color: AppColors.white),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        single
                            ? ''
                            : '${formatCountAr(_index + 1)} من '
                                '${formatCountAr(widget.urls.length)}',
                        style: AppText.of(context)
                            .caption
                            .copyWith(color: AppColors.white),
                      ),
                    ),
                  ),
                  // نفس عرض زرار الإغلاق، فالعدّاد في نص الشاشة بالظبط.
                  const SizedBox(width: 48),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
