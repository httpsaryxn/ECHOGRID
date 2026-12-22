import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/building_blueprint.dart';
import '../../providers/citizen_provider.dart';

/// Styled placeholder ready for Milestone 3 (CustomPainter 2D floorplan from blueprint JSON).
class Building2dScreen extends StatelessWidget {
  const Building2dScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final BuildingBlueprint bp = context.watch<CitizenProvider>().blueprint;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(Icons.apartment_rounded, size: 40),
                const SizedBox(height: 12),
                Text(
                  bp.name,
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  '${bp.buildingId} · ${bp.floors} Floors · '
                  '${bp.footprint.widthFt.toInt()}×${bp.footprint.depthFt.toInt()} ft',
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Interactive 2D floorplan (CustomPainter) powered by this '
                  'exact 2 KB blueprint JSON will be wired in Milestone 3.',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 14),
                const Chip(label: Text('Milestone 3 · 2D Blueprint')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: <Widget>[
              const ListTile(
                title: Text(
                  'Seeded Entrances (Offline)',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              ...bp.entrances.map(
                (Entrance e) => ListTile(
                  leading: const Icon(Icons.door_front_door_outlined),
                  title: Text(e.label),
                  subtitle: Text(
                    'Floor ${e.floor} · ${e.side} · Elev ${e.elevationFt} ft',
                  ),
                  trailing: Chip(label: Text(e.status.toUpperCase())),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: <Widget>[
              const ListTile(
                title: Text(
                  'Known Building Hazards',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              ...bp.hazards.map(
                (BuildingHazard h) => ListTile(
                  leading: const Icon(Icons.warning_amber_rounded),
                  title: Text(h.label),
                  subtitle: Text('Floor ${h.floor} · ${h.side} side'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

