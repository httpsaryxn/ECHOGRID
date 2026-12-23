import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/constants.dart';

/// 100% offline, 60fps animated atmospheric weather canvas inspired by
/// flagship glassmorphic weather apps. Automatically freezes when [animate] is
/// false (Disaster Mode or Battery Guard < 15%).
class WeatherBackdrop extends StatefulWidget {
  const WeatherBackdrop({
    super.key,
    required this.condition,
    this.animate = true,
  });

  final WeatherCondition condition;
  final bool animate;

  @override
  State<WeatherBackdrop> createState() => _WeatherBackdropState();
}

class _WeatherBackdropState extends State<WeatherBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
    if (widget.animate) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant WeatherBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.animate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, _) {
          return CustomPaint(
            painter: _WeatherScenePainter(
              condition: widget.condition,
              t: _controller.value,
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _WeatherScenePainter extends CustomPainter {
  const _WeatherScenePainter({
    required this.condition,
    required this.t,
  });

  final WeatherCondition condition;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    switch (condition) {
      case WeatherCondition.sunny:
        _paintSunny(canvas, size);
      case WeatherCondition.cloudy:
        _paintCloudy(canvas, size);
      case WeatherCondition.rain:
        _paintRain(canvas, size);
      case WeatherCondition.thunderstorm:
        _paintThunderstorm(canvas, size);
      case WeatherCondition.hurricane:
        _paintHurricane(canvas, size);
    }

    // Subtle bottom vignette so hero merges seamlessly into the details panel.
    final Rect full = Offset.zero & size;
    final Paint bottomFade = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: <double>[0.0, 0.58, 1.0],
        colors: <Color>[
          Color(0x28000000),
          Color(0x00000000),
          Color(0xC8050608),
        ],
      ).createShader(full);
    canvas.drawRect(full, bottomFade);
  }

  void _paintSunny(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final Paint sky = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          Color(0xFF0B4F7A),
          Color(0xFF1477A8),
          Color(0xFF0D283A),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, sky);

    final Offset sunCenter = Offset(size.width * 0.78, size.height * 0.22);
    final double pulse = 1.0 + 0.06 * math.sin(t * math.pi * 2);

    // Radiant sun glow
    final Paint halo = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          const Color(0xFFFFF3C4).withValues(alpha: 0.72),
          const Color(0xFFFBBF24).withValues(alpha: 0.28),
          const Color(0xFF38BDF8).withValues(alpha: 0.0),
        ],
        stops: const <double>[0.0, 0.36, 1.0],
      ).createShader(
        Rect.fromCircle(center: sunCenter, radius: size.width * 0.58 * pulse),
      );
    canvas.drawCircle(sunCenter, size.width * 0.58 * pulse, halo);

    // Rotating delicate light beams
    canvas.save();
    canvas.translate(sunCenter.dx, sunCenter.dy);
    canvas.rotate(t * math.pi * 2 * 0.15);
    final Paint rayPaint = Paint()
      ..color = const Color(0xFFFFE59E).withValues(alpha: 0.08);
    for (int i = 0; i < 8; i++) {
      final double a = (i / 8) * math.pi * 2;
      final Path ray = Path()
        ..moveTo(0, 0)
        ..lineTo(math.cos(a - 0.11) * size.width, math.sin(a - 0.11) * size.width)
        ..lineTo(math.cos(a + 0.11) * size.width, math.sin(a + 0.11) * size.width)
        ..close();
      canvas.drawPath(ray, rayPaint);
    }
    canvas.restore();

    // Soft drifting cirrus cloud puffs
    _drawCloudBank(
      canvas,
      size,
      yRatio: 0.68,
      drift: (t * 2.0) % 1.0,
      color: Colors.white.withValues(alpha: 0.12),
      scale: 0.9,
    );
    _drawCloudBank(
      canvas,
      size,
      yRatio: 0.48,
      drift: (t * 1.2 + 0.35) % 1.0,
      color: const Color(0xFFFFF8E1).withValues(alpha: 0.09),
      scale: 0.72,
    );

    // Subtle sunlit atmospheric dust motes
    final Paint mote = Paint()..color = const Color(0xFFFFF3C4).withValues(alpha: 0.28);
    for (int i = 0; i < 18; i++) {
      final double seed = _hash(i * 19 + 3);
      final double x = ((seed + t * 0.08 * (0.4 + _hash(i))) % 1.0) * size.width;
      final double y = (_hash(i * 31 + 7) * 0.85) * size.height +
          math.sin((t + seed) * math.pi * 4) * 6;
      canvas.drawCircle(Offset(x, y), 1.1 + _hash(i + 11) * 1.6, mote);
    }
  }

  void _paintCloudy(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    // Dramatic copper-amber & charcoal dusk inspired by reference image 2 (right).
    final Paint bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: <Color>[
          Color(0xFF4A3122),
          Color(0xFF2B2426),
          Color(0xFF171316),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, bg);

    // Warm sunset cloud highlight glow
    final Offset glowCenter = Offset(size.width * 0.82, size.height * 0.28);
    final Paint amberGlow = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          const Color(0xFFF59E0B).withValues(alpha: 0.56),
          const Color(0xFFC2410C).withValues(alpha: 0.24),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(center: glowCenter, radius: size.width * 0.72),
      );
    canvas.drawCircle(glowCenter, size.width * 0.72, amberGlow);

    // Multi-layer billowing storm clouds
    _drawCloudBank(
      canvas,
      size,
      yRatio: 0.30,
      drift: (t * 0.6) % 1.0,
      color: const Color(0xFF9A5B32).withValues(alpha: 0.34),
      scale: 1.25,
    );
    _drawCloudBank(
      canvas,
      size,
      yRatio: 0.52,
      drift: (t * 0.9 + 0.4) % 1.0,
      color: const Color(0xFF241D21).withValues(alpha: 0.68),
      scale: 1.35,
    );
    _drawCloudBank(
      canvas,
      size,
      yRatio: 0.72,
      drift: (t * 1.1 + 0.2) % 1.0,
      color: const Color(0xFF4F2414).withValues(alpha: 0.38),
      scale: 1.1,
    );
  }

  void _paintRain(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    // Moody wet night glass inspired by reference image 2 (left).
    final Paint bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          Color(0xFF0A1D2C),
          Color(0xFF102535),
          Color(0xFF080D14),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, bg);

    // Soft blurred bokeh lights behind wet glass
    final List<Offset> bokehPositions = <Offset>[
      Offset(size.width * 0.28, size.height * 0.64),
      Offset(size.width * 0.52, size.height * 0.36),
      Offset(size.width * 0.76, size.height * 0.54),
      Offset(size.width * 0.16, size.height * 0.24),
    ];
    final List<Color> bokehColors = <Color>[
      const Color(0xFFF5B76E).withValues(alpha: 0.32),
      const Color(0xFF60A5FA).withValues(alpha: 0.22),
      const Color(0xFFFCD34D).withValues(alpha: 0.16),
      const Color(0xFF38BDF8).withValues(alpha: 0.20),
    ];
    for (int i = 0; i < bokehPositions.length; i++) {
      final double driftY = math.sin((t + i * 0.23) * math.pi * 2) * 8;
      final Offset c = bokehPositions[i].translate(0, driftY);
      final double r = size.width * (i == 0 ? 0.28 : 0.18);
      final Paint p = Paint()
        ..shader = RadialGradient(
          colors: <Color>[bokehColors[i], Colors.transparent],
        ).createShader(Rect.fromCircle(center: c, radius: r));
      canvas.drawCircle(c, r, p);
    }

    // Falling rain streaks
    _drawRainStreaks(
      canvas,
      size,
      count: 64,
      speedMultiplier: 1.0,
      angleRad: 0.12,
      color: const Color(0xFFBFDBFE).withValues(alpha: 0.24),
      strokeWidth: 1.1,
      length: 22,
    );

    // Glass condensation droplets
    for (int i = 0; i < 42; i++) {
      final double x = _hash(i * 17 + 5) * size.width;
      final double baseY = _hash(i * 29 + 11) * size.height;
      final double slide =
          (i % 6 == 0) ? ((t * 0.35 + _hash(i)) % 1.0) * size.height : baseY;
      final double r = 1.4 + _hash(i * 13) * 3.0;
      canvas.drawCircle(
        Offset(x, slide),
        r,
        Paint()..color = const Color(0xFF0A141E).withValues(alpha: 0.42),
      );
      canvas.drawCircle(
        Offset(x - r * 0.28, slide - r * 0.28),
        r * 0.36,
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
    }
  }

  void _paintThunderstorm(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final Paint bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          Color(0xFF0D1021),
          Color(0xFF141826),
          Color(0xFF0A0B0F),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, bg);

    // Rolling storm clouds
    _drawCloudBank(
      canvas,
      size,
      yRatio: 0.26,
      drift: (t * 1.4) % 1.0,
      color: const Color(0xFF1F2638).withValues(alpha: 0.72),
      scale: 1.3,
    );
    _drawCloudBank(
      canvas,
      size,
      yRatio: 0.44,
      drift: (t * 2.0 + 0.5) % 1.0,
      color: const Color(0xFF281920).withValues(alpha: 0.5),
      scale: 1.25,
    );

    // Crimson ambient alert glow at lower horizon
    final Paint crimson = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, 0.85),
        radius: 0.9,
        colors: <Color>[
          const Color(0xFFDC2626).withValues(alpha: 0.32),
          Colors.transparent,
        ],
      ).createShader(rect);
    canvas.drawRect(rect, crimson);

    // Heavy wind-driven diagonal rain (tuned for smooth mobile framerate)
    _drawRainStreaks(
      canvas,
      size,
      count: 48,
      speedMultiplier: 1.8,
      angleRad: 0.30,
      color: const Color(0xFFCBD5E1).withValues(alpha: 0.3),
      strokeWidth: 1.3,
      length: 30,
    );

    // Subtle sheet-lightning flash bursts
    final double flash1 = (t > 0.18 && t < 0.21) ? (1.0 - (t - 0.18) / 0.03) : 0;
    final double flash2 = (t > 0.69 && t < 0.725) ? (1.0 - (t - 0.69) / 0.035) : 0;
    final double flash = math.max(flash1, flash2);
    if (flash > 0) {
      canvas.drawRect(
        rect,
        Paint()..color = const Color(0xFFE0E7FF).withValues(alpha: 0.22 * flash),
      );
      _drawLightningBolt(canvas, size, flash);
    }
  }

  void _paintHurricane(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final Paint bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          Color(0xFF0E091A),
          Color(0xFF190C1C),
          Color(0xFF09070B),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, bg);

    // Rotating cyclonic vortex spiral bands
    final Offset eye = Offset(size.width * 0.64, size.height * 0.34);
    canvas.save();
    canvas.translate(eye.dx, eye.dy);
    canvas.rotate(-t * math.pi * 2 * 1.1);
    for (int band = 0; band < 4; band++) {
      final Paint spiralPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 26 - band * 3.5
        ..color = (band.isEven
                ? const Color(0xFF7C3AED)
                : const Color(0xFFEF4444))
            .withValues(alpha: 0.11 + band * 0.025);
      final double startAngle = band * (math.pi / 2);
      final Path p = Path();
      for (int s = 0; s < 36; s++) {
        final double frac = s / 35;
        final double r = 22 + frac * size.width * 0.68;
        final double a = startAngle + frac * 2.5;
        final Offset pt = Offset(math.cos(a) * r, math.sin(a) * r);
        if (s == 0) {
          p.moveTo(pt.dx, pt.dy);
        } else {
          p.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(p, spiralPaint);
    }
    canvas.restore();

    // Cyclone pressure eye glow
    final Paint eyeGlow = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          const Color(0xFFEF4444).withValues(alpha: 0.36),
          const Color(0xFF6D28D9).withValues(alpha: 0.18),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: eye, radius: size.width * 0.44));
    canvas.drawCircle(eye, size.width * 0.44, eyeGlow);

    // Intense near-horizontal cyclone rain squall (tuned for mobile GPU)
    _drawRainStreaks(
      canvas,
      size,
      count: 60,
      speedMultiplier: 2.5,
      angleRad: 0.58,
      color: const Color(0xFFFCA5A5).withValues(alpha: 0.24),
      strokeWidth: 1.4,
      length: 36,
    );
  }

  void _drawCloudBank(
    Canvas canvas,
    Size size, {
    required double yRatio,
    required double drift,
    required Color color,
    required double scale,
  }) {
    // Soft radial gradient cloud puffs (no expensive MaskFilter.blur per frame)
    final double baseX = (drift * size.width * 1.4) - size.width * 0.3;
    final double y = size.height * yRatio;
    for (int i = 0; i < 5; i++) {
      final double cx = (baseX + i * size.width * 0.30) % (size.width * 1.5) -
          size.width * 0.25;
      final double cy = y + math.sin(i * 1.7) * 18;
      final double r = (56 + (i % 3) * 24) * scale;
      final Offset center = Offset(cx, cy);
      final Paint paint = Paint()
        ..shader = RadialGradient(
          colors: <Color>[color, color.withValues(alpha: 0.0)],
          stops: const <double>[0.25, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: r));
      canvas.drawCircle(center, r, paint);
    }
  }

  void _drawRainStreaks(
    Canvas canvas,
    Size size, {
    required int count,
    required double speedMultiplier,
    required double angleRad,
    required Color color,
    required double strokeWidth,
    required double length,
  }) {
    final Paint p = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final double dx = math.sin(angleRad) * length;
    final double dy = math.cos(angleRad) * length;

    for (int i = 0; i < count; i++) {
      final double seedX = _hash(i * 37 + 1);
      final double seedY = _hash(i * 53 + 9);
      final double speed = 0.75 + _hash(i * 11 + 4) * 0.85;
      final double progress = (seedY + t * 5.0 * speed * speedMultiplier) % 1.0;
      final double x =
          ((seedX + progress * math.sin(angleRad) * 0.55) % 1.0) * size.width;
      final double y = progress * (size.height + length) - length;
      canvas.drawLine(Offset(x, y), Offset(x - dx, y - dy), p);
    }
  }

  void _drawLightningBolt(Canvas canvas, Size size, double intensity) {
    final Path bolt = Path()
      ..moveTo(size.width * 0.62, 0)
      ..lineTo(size.width * 0.56, size.height * 0.22)
      ..lineTo(size.width * 0.61, size.height * 0.24)
      ..lineTo(size.width * 0.51, size.height * 0.52);
    final Paint boltPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = Colors.white.withValues(alpha: 0.78 * intensity)
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(bolt, boltPaint);
  }

  double _hash(int n) {
    final double x = math.sin(n * 12.9898 + 78.233) * 43758.5453;
    return x - x.floorToDouble();
  }

  @override
  bool shouldRepaint(covariant _WeatherScenePainter oldDelegate) {
    return oldDelegate.condition != condition || oldDelegate.t != t;
  }
}

