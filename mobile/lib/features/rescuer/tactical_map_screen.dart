import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../providers/rescuer_provider.dart';

/// Dark tactical map placeholder ready for Milestone 2 (flutter_map) and
/// Milestone 3 (tap building -> offline Three.js 3D cutaway sheet).
class TacticalMapScreen extends StatelessWidget {
  const TacticalMapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final RescuerProvider rescuer = context.watch<RescuerProvider>();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Row(
                  children: <Widget>[
                    Icon(Icons.radar_rounded,
                        color: EchoTheme.tacticalCyan, size: 28),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Sector 3 Tactical Map (Preview)',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Live OpenStreetMap pins, crowd-sourced blocked road overlays, '
                  'and the tap-to-open 3D Building Cutaway Sheet (Three.js '
                  'WebView + Water-Level Slider) connect in Milestones 2 & 3.',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: EchoTheme.tacticalAmber,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: () => _show3dPreviewNotice(context),
                    icon: const Icon(Icons.view_in_ar_rounded),
                    label: const Text(
                      'Inspect ${AppConstants.defaultBuildingId} (3D Sheet in M3)',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'CROWD-REPORTED ROAD BLOCKAGES (MOCK)',
          style: TextStyle(
            color: Colors.white60,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 8),
        ...rescuer.hazards.map(
          (MockRoadHazard h) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: ListTile(
                leading: Icon(
                  Icons.warning_rounded,
                  color: h.severity == 'impassable'
                      ? EchoTheme.sosRed
                      : EchoTheme.tacticalAmber,
                ),
                title: Text(
                  h.title,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${h.hazardType} · ${h.severity} · ${h.reportedAgo}',
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _show3dPreviewNotice(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: EchoTheme.tacticalSurface,
      builder: (_) => const SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '3D Building Cutaway (Milestone 3)',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Building KHG-SEC3-B14 (Sai Krupa CHS) blueprint is already '
                'seeded locally in SQLite. In Milestone 3 this sheet opens the '
                'offline Three.js WebView with a 0–20 ft Water-Level Slider.',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

