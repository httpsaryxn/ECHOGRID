import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../models/map_models.dart';

/// Neutral dark charcoal & lime-route palette (no green overlay on map tiles).
class MapPalette {
  const MapPalette._();

  static const Color routeAccent = Color(0xFFE4F4B8);
  static const Color routeGlow = Color(0x66E4F4B8);
  static const Color sheetSurface = Color(0xE8101216);
  static const Color glassSurface = Color(0xB8101216);
  static const Color cardBorder = Color(0x28FFFFFF);
  static const Color userBlue = Color(0xFF2F80ED);
}

/// 3D isometric extruded building/shelter block rendered on the map terrain.
class ExtrudedBuildingMarker extends StatelessWidget {
  const ExtrudedBuildingMarker({
    super.key,
    required this.place,
    required this.isSelected,
    required this.is3d,
    required this.onTap,
  });

  final SafePlace place;
  final bool isSelected;
  final bool is3d;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color accent = switch (place.type) {
      'registered_building' => MapPalette.routeAccent,
      'medical' => const Color(0xFF38BDF8),
      'high_ground' => const Color(0xFF34D399),
      _ => const Color(0xFF86EFAC),
    };

    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (is3d)
            SizedBox(
              width: 54,
              height: 54,
              child: CustomPaint(
                painter: _IsometricBuildingPainter(
                  accent: accent,
                  floors: place.floors,
                  isSelected: isSelected,
                ),
                child: Align(
                  alignment: const Alignment(0, -0.25),
                  child: Icon(
                    place.icon,
                    size: 13,
                    color: const Color(0xFF0B0D10),
                  ),
                ),
              ),
            )
          else
            Container(
              width: isSelected ? 40 : 34,
              height: isSelected ? 40 : 34,
              decoration: BoxDecoration(
                color: isSelected ? accent : const Color(0xE6101216),
                shape: BoxShape.circle,
                border: Border.all(
                  color: accent,
                  width: isSelected ? 2.5 : 1.4,
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: accent.withValues(alpha: isSelected ? 0.55 : 0.25),
                    blurRadius: isSelected ? 16 : 8,
                  ),
                ],
              ),
              child: Icon(
                place.icon,
                size: 17,
                color: isSelected ? const Color(0xFF0B0D10) : accent,
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xDD0B0D10),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: accent.withValues(alpha: isSelected ? 0.9 : 0.45),
                width: 0.7,
              ),
            ),
            child: Text(
              place.type == 'registered_building'
                  ? 'Home'
                  : place.name.split(' ').first,
              maxLines: 1,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IsometricBuildingPainter extends CustomPainter {
  const _IsometricBuildingPainter({
    required this.accent,
    required this.floors,
    required this.isSelected,
  });

  final Color accent;
  final int floors;
  final bool isSelected;

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;
    final double baseY = size.height * 0.84;
    final double halfW = isSelected ? 17 : 14;
    final double depthY = isSelected ? 9 : 7;
    final double height = (14 + floors * 4.0).clamp(18, 30);

    // Ground contact shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + 2, baseY + 2),
        width: halfW * 2.4,
        height: depthY * 1.9,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.5),
    );

    // Left shaded face
    final Path leftFace = Path()
      ..moveTo(cx - halfW, baseY - depthY)
      ..lineTo(cx, baseY)
      ..lineTo(cx, baseY - height)
      ..lineTo(cx - halfW, baseY - depthY - height)
      ..close();
    canvas.drawPath(leftFace, Paint()..color = const Color(0xFF1F2329));

    // Right lit face
    final Path rightFace = Path()
      ..moveTo(cx + halfW, baseY - depthY)
      ..lineTo(cx, baseY)
      ..lineTo(cx, baseY - height)
      ..lineTo(cx + halfW, baseY - depthY - height)
      ..close();
    canvas.drawPath(rightFace, Paint()..color = const Color(0xFF323842));

    // Horizontal floor bands
    final Paint floorLine = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..strokeWidth = 0.7;
    for (int f = 1; f < floors; f++) {
      final double dy = height * (f / floors);
      canvas.drawLine(
        Offset(cx - halfW + 1, baseY - depthY - dy),
        Offset(cx, baseY - dy),
        floorLine,
      );
      canvas.drawLine(
        Offset(cx, baseY - dy),
        Offset(cx + halfW - 1, baseY - depthY - dy),
        floorLine,
      );
    }

    // Glowing roof top face
    final Path roof = Path()
      ..moveTo(cx, baseY - depthY * 2 - height)
      ..lineTo(cx + halfW, baseY - depthY - height)
      ..lineTo(cx, baseY - height)
      ..lineTo(cx - halfW, baseY - depthY - height)
      ..close();
    canvas.drawPath(
      roof,
      Paint()..color = accent.withValues(alpha: isSelected ? 0.96 : 0.86),
    );
    canvas.drawPath(
      roof,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = Colors.white.withValues(alpha: 0.65),
    );
  }

  @override
  bool shouldRepaint(covariant _IsometricBuildingPainter oldDelegate) {
    return oldDelegate.isSelected != isSelected ||
        oldDelegate.accent != accent ||
        oldDelegate.floors != floors;
  }
}

/// Semantic circular pin for crowd-sourced road hazards.
class HazardPinMarker extends StatelessWidget {
  const HazardPinMarker({
    super.key,
    required this.hazard,
    required this.isSelected,
    required this.onTap,
  });

  final RoadHazardReport hazard;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color =
        hazard.isImpassable ? EchoTheme.sosRed : EchoTheme.stormAmber;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: isSelected ? 40 : 32,
        height: isSelected ? 40 : 32,
        decoration: BoxDecoration(
          color: const Color(0xEB101114),
          shape: BoxShape.circle,
          border: Border.all(
            color: color,
            width: isSelected ? 2.6 : 1.7,
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: color.withValues(alpha: isSelected ? 0.65 : 0.35),
              blurRadius: isSelected ? 14 : 7,
            ),
          ],
        ),
        child: Icon(hazard.icon, color: color, size: isSelected ? 19 : 16),
      ),
    );
  }
}

/// User's own GPS beacon — strictly stays at the user's location.
class UserLocationBeacon extends StatelessWidget {
  const UserLocationBeacon({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: MapPalette.userBlue.withValues(alpha: 0.28),
            shape: BoxShape.circle,
            border: Border.all(
              color: MapPalette.userBlue.withValues(alpha: 0.65),
              width: 1.4,
            ),
          ),
          alignment: Alignment.center,
          child: Container(
            width: 13,
            height: 13,
            decoration: BoxDecoration(
              color: MapPalette.userBlue,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.2),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: MapPalette.userBlue.withValues(alpha: 0.7),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          decoration: BoxDecoration(
            color: const Color(0xD80A0D12),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: MapPalette.userBlue.withValues(alpha: 0.6),
              width: 0.7,
            ),
          ),
          child: const Text(
            'You',
            style: TextStyle(
              color: Colors.white,
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

/// Distinct destination waypoint pin (teardrop pin icon — never confused with user dot).
class DestinationPinMarker extends StatelessWidget {
  const DestinationPinMarker({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: MapPalette.routeAccent,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: MapPalette.routeAccent.withValues(alpha: 0.65),
                blurRadius: 14,
                spreadRadius: 1,
              ),
            ],
          ),
          child: const Icon(
            Icons.location_on_rounded,
            size: 19,
            color: Color(0xFF0A0D10),
          ),
        ),
        Container(
          width: 6,
          height: 6,
          margin: const EdgeInsets.only(top: 1),
          decoration: BoxDecoration(
            color: MapPalette.routeAccent,
            shape: BoxShape.circle,
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.6),
                blurRadius: 4,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Clean neutral dark grid fallback displayed when offline or Battery Guard <15%.
class OfflineTopoGridLayer extends StatelessWidget {
  const OfflineTopoGridLayer({super.key, this.oledMode = false});

  final bool oledMode;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _TopoGridPainter(oledMode: oledMode),
      child: const SizedBox.expand(),
    );
  }
}

class _TopoGridPainter extends CustomPainter {
  const _TopoGridPainter({required this.oledMode});

  final bool oledMode;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = oledMode ? const Color(0xFF000000) : const Color(0xFF0F1115),
    );
    final Paint grid = Paint()
      ..color = Colors.white.withValues(alpha: oledMode ? 0.08 : 0.05)
      ..strokeWidth = 0.8;
    const double step = 36;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
  }

  @override
  bool shouldRepaint(covariant _TopoGridPainter oldDelegate) =>
      oldDelegate.oledMode != oledMode;
}
