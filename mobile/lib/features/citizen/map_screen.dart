import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../providers/app_state_provider.dart';

/// Styled placeholder ready for Milestone 2 (flutter_map + OpenStreetMap + road hazards).
class CitizenMapScreen extends StatelessWidget {
  const CitizenMapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStateProvider appState = context.watch<AppStateProvider>();
    final bool paused = appState.isLowPower;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(Icons.map_rounded, size: 40),
                const SizedBox(height: 12),
                const Text(
                  'Offline-Aware Hazard Map',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  paused
                      ? 'Tile fetching paused by Battery Guard (${appState.batteryPct}%).'
                      : 'Free OpenStreetMap (flutter_map) + crowd-sourced road '
                          'blockages and safe shelters arrive in Milestone 2.',
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 16),
                const Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    Chip(label: Text('Kharghar Sector 3')),
                    Chip(label: Text('OSM Free Tiles')),
                    Chip(label: Text('Milestone 2')),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.location_pin),
            title: const Text(AppConstants.defaultBuildingName),
            subtitle: const Text('19.0473° N, 73.0699° E · Pre-cached anchor'),
            trailing: const Chip(label: Text('Ready')),
          ),
        ),
      ],
    );
  }
}

