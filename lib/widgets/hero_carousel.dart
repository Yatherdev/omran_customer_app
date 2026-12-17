import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

/// صور الغرف اللي بتلف في كارت الهيرو.
/// الترتيب هنا ترتيب الملفات بس؛ اللي بيتعرض بيتلغبط عشوائي.
const List<String> kHeroImages = <String>[
  'assets/images/hero/omran-card-01.webp',
  'assets/images/hero/omran-card-02.webp',
  'assets/images/hero/omran-card-03.webp',
  'assets/images/hero/omran-card-04.webp',
  'assets/images/hero/omran-card-05.webp',
  'assets/images/hero/omran-card-06.webp',
  'assets/images/hero/omran-card-07.webp',
  'assets/images/hero/omran-card-08.webp',
  'assets/images/hero/omran-card-09.webp',
  'assets/images/hero/omran-card-10.webp',
  'assets/images/hero/omran-card-11.webp',
  'assets/images/hero/omran-card-12.webp',
  'assets/images/hero/omran-card-13.webp',
  'assets/images/hero/omran-card-14.webp',
  'assets/images/hero/omran-card-15.webp',
  'assets/images/hero/omran-card-16.webp',
  'assets/images/hero/omran-card-17.webp',
  'assets/images/hero/omran-card-18.webp',
  'assets/images/hero/omran-card-19.webp',
];

/// أنواع التبديل بين الصور. بيلف عليهم بالترتيب، فمفيش اتنين ورا
/// بعض بنفس الحركة، وكلهم ناعمين.
enum _Transition { zoom, slide, fade, reveal }

/// صورة غرفة واحدة في المرة، كل صورة بتقف ثابتة ثانيتين، وبعدها زوم هادي
/// نص ثانية للصورة اللي بعدها.
///
/// الترتيب عشوائي، ونفس الصورة مابتتكررش ورا بعضها، وكل الصور بتتعرض مرة
/// قبل ما الدورة تبدأ من الأول.
class HeroCarousel extends StatefulWidget {
  const HeroCarousel({super.key});

  @override
  State<HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<HeroCarousel>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  /// وقفة ثابتة: الصورة مابتتحركش خالص.
  static const Duration _hold = Duration(seconds: 4);

  /// مدة الزوم من صورة لصورة.
  static const Duration _move = Duration(milliseconds: 800);

  /// قد إيه الصورة الخارجة بتكبر وهي بتختفي.
  static const double _outScale = 0.035;

  /// قد إيه الصورة الداخلة بتبدأ أكبر وهي بتستقر.
  static const double _inScale = 0.050;

  final Random _random = Random();
  final List<int> _bag = <int>[];

  late final AnimationController _zoom;
  Timer? _timer;

  /// الصورة الظاهرة دلوقتي.
  int _index = 0;

  /// الصورة اللي بتختفي، أو null لو مفيش زوم شغال.
  int? _previous;

  /// الترتيب الثابت للحركات.
  static const List<_Transition> _transitions = <_Transition>[
    _Transition.zoom,
    _Transition.slide,
    _Transition.fade,
    _Transition.reveal,
  ];

  /// الحركة الحالية.
  int _transitionIndex = 0;

  /// مقاس الكارت، بيتحدث في كل build، ومحتاجه حركة التزحلق.
  double _screenWidth = 360;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _zoom = AnimationController(vsync: this, duration: _move)
      ..addStatusListener(_onZoomStatus);
    _index = _random.nextInt(kHeroImages.length);
    _refillBag();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _zoom.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onZoomStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      // الزوم خلص: نشيل الصورة القديمة من الشجرة.
      setState(() => _previous = null);
    }
  }

  /// نوقف اللف لما التطبيق يروح في الخلفية، ونرجع نكمل لما يرجع.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) {
      return;
    }
    if (state == AppLifecycleState.resumed) {
      _startTimer();
    } else {
      _timer?.cancel();
      _zoom.stop();
      if (_previous != null) {
        setState(() => _previous = null);
      }
    }
  }

  void _startTimer() {
    _timer?.cancel();
    // الوقفة + الزوم = دورة الصورة.
    _timer = Timer.periodic(_hold + _move, (_) => _showNext());
  }

  void _refillBag() {
    _bag
      ..clear()
      ..addAll(List<int>.generate(kHeroImages.length, (int i) => i));
    _bag.shuffle(_random);
  }

  int _pickNextIndex() {
    if (_bag.isEmpty) {
      _refillBag();
    }
    // نفس الصورة مابتتكررش ورا بعضها.
    if (_bag.first == _index && _bag.length > 1) {
      final int swapWith = 1 + _random.nextInt(_bag.length - 1);
      final int first = _bag[0];
      _bag[0] = _bag[swapWith];
      _bag[swapWith] = first;
    }
    return _bag.removeAt(0);
  }

  Future<void> _showNext() async {
    if (!mounted || _previous != null) {
      return;
    }
    final int next = _pickNextIndex();
    // نحمّل الصورة قبل الزوم، فالكارت مابيفضاش ولا لحظة.
    await precacheImage(AssetImage(kHeroImages[next]), context);
    if (!mounted) {
      return;
    }
    // لو المستخدم طالب تقليل الحركة، نغيّر الصورة على طول بدون زوم.
    final bool reduced = MediaQuery.of(context).disableAnimations;
    _transitionIndex = (_transitionIndex + 1) % _transitions.length;
    setState(() {
      _previous = reduced ? null : _index;
      _index = next;
    });
    if (!reduced) {
      _zoom.forward(from: 0);
    }
  }

  /// طبقة صورة واحدة: تحويل، وشفافية، وكشف ناعم لو الحركة كشف.
  Widget _layer({
    required int index,
    required int? decodeWidth,
    required double opacity,
    required Matrix4 transform,
    double? maskStart,
  }) {
    final Widget image = Transform(
      alignment: Alignment.center,
      transform: transform,
      child: Image.asset(
        kHeroImages[index],
        key: ValueKey<int>(index),
        fit: BoxFit.cover,
        gaplessPlayback: true,
        cacheWidth: decodeWidth,
      ),
    );
    if (maskStart == null) {
      return Opacity(
        opacity: opacity.clamp(0.0, 1.0).toDouble(),
        child: image,
      );
    }
    // كشف بحافة ناعمة: تدرّج بيمشي على الكارت، مش خط حاد.
    final double p = maskStart.clamp(0.0, 1.0).toDouble();
    if (p >= 0.999) {
      return image;
    }
    final double a = (p - 0.16).clamp(0.0, 1.0).toDouble();
    final double b = (p + 0.16).clamp(0.0, 1.0).toDouble();
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (Rect bounds) {
        return LinearGradient(
          begin: const Alignment(-1.4, -1.0),
          end: const Alignment(1.4, 1.0),
          colors: const <Color>[
            Colors.white,
            Colors.white,
            Colors.transparent,
            Colors.transparent,
          ],
          stops: <double>[0.0, a, b, 1.0],
        ).createShader(bounds);
      },
      child: image,
    );
  }

  /// شفافية الصورة الخارجة.
  double _outOpacity(_Transition kind, double s) {
    switch (kind) {
      case _Transition.zoom:
        return 1 - s;
      case _Transition.slide:
        return 1.0;
      case _Transition.fade:
        return 1 - s;
      case _Transition.reveal:
        return 1.0;
    }
  }

  /// شفافية الصورة الداخلة.
  double _inOpacity(_Transition kind, double s) {
    switch (kind) {
      case _Transition.zoom:
        return s;
      case _Transition.slide:
        // تزحلق وفيه تداخل بسيط في النص، فمفيش خط حاد بين الصورتين.
        return (s * 1.6).clamp(0.0, 1.0).toDouble();
      case _Transition.fade:
        return s;
      case _Transition.reveal:
        return 1.0;
    }
  }

  /// تحويل الصورة الخارجة.
  Matrix4 _outTransform(_Transition kind, double s) {
    switch (kind) {
      case _Transition.zoom:
        return Matrix4.identity()..scale(1 + _outScale * s);
      case _Transition.slide:
        return Matrix4.identity()..translate(-0.14 * s * _screenWidth);
      case _Transition.fade:
        return Matrix4.identity();
      case _Transition.reveal:
        return Matrix4.identity();
    }
  }

  /// تحويل الصورة الداخلة.
  Matrix4 _inTransform(_Transition kind, double s) {
    switch (kind) {
      case _Transition.zoom:
        return Matrix4.identity()..scale(1 + _inScale - _inScale * s);
      case _Transition.slide:
        return Matrix4.identity()..translate(0.14 * (1 - s) * _screenWidth);
      case _Transition.fade:
        // بترتفع ٤ بكسل وهي بتظهر.
        return Matrix4.identity()..translate(0.0, 4 * (1 - s));
      case _Transition.reveal:
        return Matrix4.identity();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double devicePixelRatio = MediaQuery.of(context).devicePixelRatio;
        // نفك تشفير الصورة بمقاس الكارت اللي بتترسم بيه، مش ١٦٠٠ بكسل.
        final int? decodeWidth = constraints.maxWidth.isFinite
            ? (constraints.maxWidth * devicePixelRatio).round()
            : null;
        return AnimatedBuilder(
          animation: _zoom,
          builder: (BuildContext context, Widget? child) {
            _screenWidth = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : 360;
            final int? prev = _previous;
            final bool moving = prev != null;
            // smoothstep: ناعم من الطرفين ومفيش أي زيادة في النص.
            final double t = moving ? _zoom.value : 0.0;
            final double s = t * t * (3 - 2 * t);
            final _Transition kind = _transitions[_transitionIndex];
            final Widget outgoing = prev == null
                ? const SizedBox.shrink()
                : _layer(
                    index: prev,
                    decodeWidth: decodeWidth,
                    opacity: _outOpacity(kind, s),
                    transform: _outTransform(kind, s),
                  );
            final Widget incoming = _layer(
              index: _index,
              decodeWidth: decodeWidth,
              opacity: moving ? _inOpacity(kind, s) : 1.0,
              transform:
                  moving ? _inTransform(kind, s) : Matrix4.identity(),
              maskStart: kind == _Transition.reveal && moving ? s : null,
            );
            return ClipRect(
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  outgoing,
                  incoming,
                ],
              ),
            );
          },
        );
      },
    );
  }
}
