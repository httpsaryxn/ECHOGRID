import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/rescuer_provider.dart';

/// Dark tactical supplies tally & offline data-mule sync placeholder.
class SuppliesSyncScreen extends StatelessWidget {
  const SuppliesSyncScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final RescuerProvider rescuer = context.watch<RescuerProvider>();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: <Widget>[
        const Card(
          child: ListTile(
            leading: Icon(Icons.cloud_off_rounded, color: EchoTheme.tacticalAmber),
            title: Text(
              'Offline Data-Mule Relay',
              style: TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              'Nearby Connections mesh relay + Supabase background sync '
              'will activate in Milestone 2.',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Priority Supply Demand (Seeded)',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 12),
                _SupplyRow(label: 'Drinking Water (20L cans)', count: '14'),
                SizedBox(height: 8),
                _SupplyRow(label: 'Ready-to-Eat Food Packs', count: '22'),
                SizedBox(height: 8),
                _SupplyRow(label: 'Insulin / Critical Med Kits', count: '3'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.groups_rounded,
                color: EchoTheme.tacticalCyan),
            title: Text(
              'Active Team: ${RescuerProvider.activeTeamName}',
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              'Tracking ${rescuer.allClusters.length} clusters · '
              '${rescuer.totalRemainingPeople} residents pending evacuation',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }
}

class _SupplyRow extends StatelessWidget {
  const _SupplyRow({required this.label, required this.count});

  final String label;
  final String count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(label, style: const TextStyle(color: Colors.white70)),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: EchoTheme.tacticalCyan.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            count,
            style: const TextStyle(
              color: EchoTheme.tacticalCyan,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

