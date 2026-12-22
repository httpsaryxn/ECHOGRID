import 'package:flutter/material.dart';

/// Crisp 5x7 dot-matrix numeric & glyph renderer inspired by matte dark
/// biometric dashboards (no external fonts or packages required).
class DotMatrixText extends StatelessWidget {
  const DotMatrixText(
    this.text, {
    super.key,
    this.dotSize = 4.2,
    this.spacing = 1.6,
    this.charSpacing = 6.0,
    this.color = Colors.white,
    this.dimColor,
  });

  final String text;
  final double dotSize;
  final double spacing;
  final double charSpacing;
  final Color color;
  final Color? dimColor;

  @override
  Widget build(BuildContext context) {
    final double charW = 5 * dotSize + 4 * spacing;
    final double charH = 7 * dotSize + 6 * spacing;
    final int len = text.length;
    final double totalW =
        len == 0 ? 0 : len * charW + (len - 1) * charSpacing;

    return Semantics(
      label: text,
      child: CustomPaint(
        size: Size(totalW, charH),
        painter: _DotMatrixPainter(
          text: text,
          dotSize: dotSize,
          spacing: spacing,
          charSpacing: charSpacing,
          color: color,
          dimColor: dimColor,
        ),
      ),
    );
  }
}

class _DotMatrixPainter extends CustomPainter {
  const _DotMatrixPainter({
    required this.text,
    required this.dotSize,
    required this.spacing,
    required this.charSpacing,
    required this.color,
    this.dimColor,
  });

  final String text;
  final double dotSize;
  final double spacing;
  final double charSpacing;
  final Color color;
  final Color? dimColor;

  static const Map<String, List<String>> _glyphs = <String, List<String>>{
    '0': <String>[
      '01110',
      '10001',
      '10011',
      '10101',
      '11001',
      '10001',
      '01110',
    ],
    '1': <String>[
      '00100',
      '01100',
      '00100',
      '00100',
      '00100',
      '00100',
      '01110',
    ],
    '2': <String>[
      '01110',
      '10001',
      '00001',
      '00110',
      '01000',
      '10000',
      '11111',
    ],
    '3': <String>[
      '11110',
      '00001',
      '00001',
      '01110',
      '00001',
      '00001',
      '11110',
    ],
    '4': <String>[
      '00010',
      '00110',
      '01010',
      '10010',
      '11111',
      '00010',
      '00010',
    ],
    '5': <String>[
      '11111',
      '10000',
      '11110',
      '00001',
      '00001',
      '10001',
      '01110',
    ],
    '6': <String>[
      '01110',
      '10000',
      '11110',
      '10001',
      '10001',
      '10001',
      '01110',
    ],
    '7': <String>[
      '11111',
      '00001',
      '00010',
      '00100',
      '01000',
      '01000',
      '01000',
    ],
    '8': <String>[
      '01110',
      '10001',
      '10001',
      '01110',
      '10001',
      '10001',
      '01110',
    ],
    '9': <String>[
      '01110',
      '10001',
      '10001',
      '01111',
      '00001',
      '00010',
      '01100',
    ],
    '%': <String>[
      '11001',
      '11010',
      '00010',
      '00100',
      '01000',
      '01011',
      '10011',
    ],
    '°': <String>[
      '01100',
      '10010',
      '10010',
      '01100',
      '00000',
      '00000',
      '00000',
    ],
    'F': <String>[
      '11111',
      '10000',
      '10000',
      '11110',
      '10000',
      '10000',
      '10000',
    ],
    'P': <String>[
      '11110',
      '10001',
      '10001',
      '11110',
      '10000',
      '10000',
      '10000',
    ],
    '-': <String>[
      '00000',
      '00000',
      '00000',
      '11111',
      '00000',
      '00000',
      '00000',
    ],
    ' ': <String>[
      '00000',
      '00000',
      '00000',
      '00000',
      '00000',
      '00000',
      '00000',
    ],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final Paint activePaint = Paint()..color = color;
    final Paint? offPaint = dimColor != null ? (Paint()..color = dimColor!) : null;
    final double step = dotSize + spacing;
    final double charW = 5 * dotSize + 4 * spacing;
    final double r = dotSize / 2;

    for (int i = 0; i < text.length; i++) {
      final List<String> rows =
          _glyphs[text[i].toUpperCase()] ?? _glyphs[' ']!;
      final double ox = i * (charW + charSpacing);
      for (int row = 0; row < 7; row++) {
        for (int col = 0; col < 5; col++) {
          final bool on = rows[row][col] == '1';
          if (on) {
            canvas.drawCircle(
              Offset(ox + col * step + r, row * step + r),
              r,
              activePaint,
            );
          } else if (offPaint != null) {
            canvas.drawCircle(
              Offset(ox + col * step + r, row * step + r),
              r * 0.72,
              offPaint,
            );
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotMatrixPainter oldDelegate) {
    return oldDelegate.text != text ||
        oldDelegate.color != color ||
        oldDelegate.dotSize != dotSize;
  }
}

