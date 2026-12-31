import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Translates the React Bits `<BorderGlow />` effect into a Flutter widget:
/// tracks pointer/touch angle via `atan2`, runs an intro sweep on mount,
/// and falls back to a static border when [reduceMotion] is true.
class BorderGlow extends StatefulWidget {
  const BorderGlow({
    super.key,
    required this.child,
    this.borderRadius = 30,
    this.borderWidth = 1.4,
    this.coneSpread = 0.25,
    this.glowRadius = 18,
    this.animated = true,
    this.reduceMotion = false,
    this.colors = const <Color>[
      Color(0xFFFF3B30),
      Color(0xFFFF6B6B),
      Color(0xFFDC2626),
    ],
  });

  final Widget child;
  final double borderRadius;
  final double borderWidth;
  final double coneSpread;
  final double glowRadius;
  final bool animated;
  final bool reduceMotion;
  final List<Color> colors;

  @override
  State<BorderGlow> createState() => _BorderGlowState();
}

class _BorderGlowState extends State<BorderGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _introController;
  late final Animation<double> _introAngle;
  late final Animation<double> _introOpacity;

  double? _pointerAngle;
  double _edgeProximity = 0.0;

  @override
  void initState() {
    super.initState();
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _introAngle = Tween<double>(
      begin: -math.pi * 0.75,
      end: math.pi * 1.25,
    ).animate(
      CurvedAnimation(parent: _introController, curve: Curves.easeOutCubic),
    );
    _introOpacity = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 0.0, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInCubic)),
        weight: 25,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1.0, end: 0.35)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 75,
      ),
    ]).animate(_introController);

    if (widget.animated && !widget.reduceMotion) {
      _introController.forward();
    }
  }

  @override
  void didUpdateWidget(covariant BorderGlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion && _introController.isAnimating) {
      _introController.stop();
    } else if (!widget.reduceMotion &&
        oldWidget.reduceMotion &&
        widget.animated) {
      _introController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _introController.dispose();
    super.dispose();
  }

  void _updatePointer(Offset localPosition, Size size) {
    if (widget.reduceMotion || size.isEmpty) return;
    final Offset center = Offset(size.width / 2, size.height / 2);
    final Offset delta = localPosition - center;
    final double angle = math.atan2(delta.dy, delta.dx);

    final double normX = (delta.dx.abs() / (size.width / 2)).clamp(0.0, 1.0);
    final double normY = (delta.dy.abs() / (size.height / 2)).clamp(0.0, 1.0);
    final double proximity = math.max(normX, normY).clamp(0.45, 1.0);

    setState(() {
      _pointerAngle = angle;
      _edgeProximity = proximity;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.reduceMotion) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(
            color: widget.colors.first,
            width: widget.borderWidth,
          ),
        ),
        child: widget.child,
      );
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerHover: (PointerEvent e) {
            final RenderBox? box = context.findRenderObject() as RenderBox?;
            if (box != null) {
              _updatePointer(box.globalToLocal(e.position), box.size);
            }
          },
          onPointerMove: (PointerEvent e) {
            final RenderBox? box = context.findRenderObject() as RenderBox?;
            if (box != null) {
              _updatePointer(box.globalToLocal(e.position), box.size);
            }
          },
          onPointerDown: (PointerEvent e) {
            final RenderBox? box = context.findRenderObject() as RenderBox?;
            if (box != null) {
              _updatePointer(box.globalToLocal(e.position), box.size);
            }
          },
          child: AnimatedBuilder(
            animation: _introController,
            builder: (BuildContext context, Widget? child) {
              final double activeAngle = _pointerAngle ?? _introAngle.value;
              final double activeIntensity = _pointerAngle != null
                  ? _edgeProximity
                  : _introOpacity.value;

              return DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: widget.colors.first.withValues(
                        alpha: 0.24 + (0.20 * activeIntensity),
                      ),
                      blurRadius: widget.glowRadius,
                      spreadRadius: 0.5,
                    ),
                    BoxShadow(
                      color: widget.colors.last.withValues(alpha: 0.18),
                      blurRadius: widget.glowRadius * 1.6,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: CustomPaint(
                  foregroundPainter: _BorderGlowPainter(
                    borderRadius: widget.borderRadius,
                    borderWidth: widget.borderWidth,
                    angle: activeAngle,
                    coneSpread: widget.coneSpread,
                    intensity: activeIntensity,
                    colors: widget.colors,
                  ),
                  child: child,
                ),
              );
            },
            child: widget.child,
          ),
        );
      },
    );
  }
}

class _BorderGlowPainter extends CustomPainter {
  const _BorderGlowPainter({
    required this.borderRadius,
    required this.borderWidth,
    required this.angle,
    required this.coneSpread,
    required this.intensity,
    required this.colors,
  });

  final double borderRadius;
  final double borderWidth;
  final double angle;
  final double coneSpread;
  final double intensity;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final Rect rect = Offset.zero & size;
    final RRect rrect = RRect.fromRectAndRadius(
      rect.deflate(borderWidth / 2),
      Radius.circular(borderRadius),
    );

    // Base crisp red border
    final Paint basePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth
      ..color = colors.first.withValues(alpha: 0.62);
    canvas.drawRRect(rrect, basePaint);

    // Sweeping cone gradient highlight along the border
    final double spread = coneSpread.clamp(0.08, 0.5);
    final SweepGradient sweep = SweepGradient(
      center: Alignment.center,
      transform: GradientRotation(angle - math.pi * spread),
      colors: <Color>[
        Colors.transparent,
        colors.last.withValues(alpha: 0.45 * intensity),
        colors[1 % colors.length].withValues(alpha: 0.95 * intensity),
        colors.first.withValues(alpha: 0.95 * intensity),
        Colors.transparent,
      ],
      stops: <double>[
        0.0,
        spread * 0.35,
        spread * 0.7,
        spread,
        spread * 1.35,
      ],
    );

    final Paint glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth + 0.6
      ..shader = sweep.createShader(rect);
    canvas.drawRRect(rrect, glowPaint);
  }

  @override
  bool shouldRepaint(covariant _BorderGlowPainter oldDelegate) {
    return oldDelegate.angle != angle ||
        oldDelegate.intensity != intensity ||
        oldDelegate.borderWidth != borderWidth ||
        oldDelegate.borderRadius != borderRadius;
  }
}
