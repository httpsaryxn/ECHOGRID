import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'dot_matrix_text.dart';

/// Matte obsidian card with hairline border and subtle ambient glow
/// bleeding upward from the bottom edge (inspired by dark biometric UI).
class AmbientGlowCard extends StatelessWidget {
  const AmbientGlowCard({
    super.key,
    required this.child,
    required this.glowColor,
    this.glowOpacity = 0.28,
    this.borderColor = const Color(0xFF23252A),
    this.backgroundColor = const Color(0xFF0E0F12),
    this.padding = const EdgeInsets.all(18),
    this.radius = 24,
  });

  final Widget child;
  final Color glowColor;
  final double glowOpacity;
  final Color borderColor;
  final Color backgroundColor;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: 1),
        gradient: RadialGradient(
          center: const Alignment(0.0, 1.35),
          radius: 1.25,
          colors: <Color>[
            glowColor.withValues(alpha: glowOpacity),
            backgroundColor.withValues(alpha: 0.96),
            backgroundColor,
          ],
          stops: const <double>[0.0, 0.58, 1.0],
        ),
      ),
      padding: padding,
      child: child,
    );
  }
}

/// Circular radial tick gauge displaying a 0-100 score with center dot-matrix
/// numerals and a subtle status pill.
class RadialTickGauge extends StatelessWidget {
  const RadialTickGauge({
    super.key,
    required this.value,
    required this.label,
    required this.statusLabel,
    required this.accentColor,
    this.size = 188,
  });

  final int value;
  final String label;
  final String statusLabel;
  final Color accentColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final int clamped = value.clamp(0, 100);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          CustomPaint(
            size: Size.square(size),
            painter: _RadialTickPainter(
              progress: clamped / 100.0,
              accentColor: accentColor,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DotMatrixText(
                '$clamped',
                dotSize: 3.9,
                spacing: 1.4,
                charSpacing: 5,
                color: Colors.white,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFFB4B9C4),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                  border:
                      Border.all(color: accentColor.withValues(alpha: 0.45)),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: accentColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RadialTickPainter extends CustomPainter {
  const _RadialTickPainter({
    required this.progress,
    required this.accentColor,
  });

  final double progress;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    const int tickCount = 36;
    final Offset center = size.center(Offset.zero);
    final double outerR = size.width * 0.49;
    final double innerR = size.width * 0.37;
    final int activeTicks = (tickCount * progress).round();

    for (int i = 0; i < tickCount; i++) {
      final double angle = -math.pi / 2 + (i / tickCount) * math.pi * 2;
      final bool active = i < activeTicks;
      final Paint paint = Paint()
        ..strokeWidth = active ? 2.4 : 1.6
        ..strokeCap = StrokeCap.round
        ..color = active
            ? accentColor.withValues(alpha: 0.92)
            : Colors.white.withValues(alpha: 0.18);

      final Offset p1 = Offset(
        center.dx + math.cos(angle) * innerR,
        center.dy + math.sin(angle) * innerR,
      );
      final Offset p2 = Offset(
        center.dx + math.cos(angle) * outerR,
        center.dy + math.sin(angle) * outerR,
      );
      canvas.drawLine(p1, p2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RadialTickPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.accentColor != accentColor;
  }
}

/// Crisp stepped forecast chart with vertical peak marker & soft gradient fill.
class SteppedForecastChart extends StatelessWidget {
  const SteppedForecastChart({
    super.key,
    required this.values,
    required this.accentColor,
    required this.peakLabel,
    this.labels = const <String>['NOW', '+1H', '+2H', '+3H', '+4H', '+5H'],
  });

  final List<double> values;
  final Color accentColor;
  final String peakLabel;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        SizedBox(
          height: 112,
          width: double.infinity,
          child: CustomPaint(
            painter: _SteppedChartPainter(
              values: values,
              accentColor: accentColor,
              peakLabel: peakLabel,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: labels
              .map(
                (String l) => Text(
                  l,
                  style: const TextStyle(
                    color: Color(0xFFC4CAD4),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _SteppedChartPainter extends CustomPainter {
  const _SteppedChartPainter({
    required this.values,
    required this.accentColor,
    required this.peakLabel,
  });

  final List<double> values;
  final Color accentColor;
  final String peakLabel;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    const double topPad = 24;
    final double usableH = size.height - topPad - 6;
    final double segW = size.width / values.length;

    // Subtle horizontal guide line
    final Paint gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, topPad + usableH * 0.5),
      Offset(size.width, topPad + usableH * 0.5),
      gridPaint,
    );

    final Path linePath = Path();
    int peakIdx = 0;
    double peakVal = -1;

    for (int i = 0; i < values.length; i++) {
      final double v = values[i].clamp(0.05, 1.0);
      if (v > peakVal) {
        peakVal = v;
        peakIdx = i;
      }
      final double x0 = i * segW;
      final double x1 = (i + 1) * segW;
      final double y = topPad + usableH * (1 - v);
      if (i == 0) {
        linePath.moveTo(x0, y);
      } else {
        linePath.lineTo(x0, y);
      }
      linePath.lineTo(x1, y);
    }

    // Soft area fill beneath stepped curve
    final Path fillPath = Path.from(linePath)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            accentColor.withValues(alpha: 0.28),
            accentColor.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size),
    );

    // Crisp stepped line stroke
    canvas.drawPath(
      linePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = accentColor,
    );

    // Highlighted vertical peak marker + dot + label
    final double px = (peakIdx + 0.5) * segW;
    final double py = topPad + usableH * (1 - peakVal);
    canvas.drawLine(
      Offset(px, py),
      Offset(px, size.height),
      Paint()
        ..color = accentColor.withValues(alpha: 0.55)
        ..strokeWidth = 1.2,
    );
    canvas.drawCircle(
      Offset(px, py),
      4.5,
      Paint()..color = accentColor,
    );
    canvas.drawCircle(
      Offset(px, py),
      2.0,
      Paint()..color = Colors.white,
    );

    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: peakLabel,
        style: TextStyle(
          color: accentColor,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final double labelX = (px - tp.width / 2).clamp(0, size.width - tp.width);
    tp.paint(canvas, Offset(labelX, math.max(0, py - 18)));
  }

  @override
  bool shouldRepaint(covariant _SteppedChartPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.peakLabel != peakLabel;
  }
}

/// Minimal 2x2 hairline bento metric tile.
class BentoMetricTile extends StatelessWidget {
  const BentoMetricTile({
    super.key,
    required this.value,
    required this.unit,
    required this.label,
    required this.icon,
    this.accentColor = Colors.white,
    this.onTap,
  });

  final String value;
  final String unit;
  final String label;
  final IconData icon;
  final Color accentColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        decoration: BoxDecoration(
          color: const Color(0xFF0E0F12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF23252A)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: RichText(
                    overflow: TextOverflow.ellipsis,
                    text: TextSpan(
                      children: <InlineSpan>[
                        TextSpan(
                          text: value,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.4,
                          ),
                        ),
                        if (unit.isNotEmpty)
                          TextSpan(
                            text: ' $unit',
                            style: const TextStyle(
                              color: Color(0xFFD1D5DB),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Icon(icon, size: 16, color: accentColor.withValues(alpha: 0.88)),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFD1D5DB),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

