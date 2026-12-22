import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/incident_cluster.dart';
import '../../providers/rescuer_provider.dart';

/// Dark tactical deduplicated mission queue with Claim & Lock and progress controls.
class AssignmentsScreen extends StatelessWidget {
  const AssignmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final RescuerProvider rescuer = context.watch<RescuerProvider>();
    final List<IncidentCluster> clusters = rescuer.filteredClusters;
    const List<String> filters = <String>[
      'All',
      'Open',
      'Evacuation',
      'Medical',
      'Supplies',
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: <Widget>[
        // Summary strip
        Row(
          children: <Widget>[
            Expanded(
              child: _TacticalStatCard(
                label: 'OPEN',
                value: '${rescuer.openCount}',
                accent: EchoTheme.sosRed,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _TacticalStatCard(
                label: 'CLAIMED',
                value: '${rescuer.claimedCount}',
                accent: EchoTheme.tacticalAmber,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _TacticalStatCard(
                label: 'REMAINING',
                value: '${rescuer.totalRemainingPeople}P',
                accent: EchoTheme.tacticalCyan,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Paste Forwarded Chaos modal trigger (stub for Milestone 4)
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: EchoTheme.tacticalAmber,
            side: const BorderSide(color: EchoTheme.tacticalBorder),
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () => _showPasteChaosModal(context),
          icon: const Icon(Icons.content_paste_go_rounded, size: 18),
          label: const Text('Paste Forwarded Chaos (WhatsApp/SMS)'),
        ),
        const SizedBox(height: 12),

        // Filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: filters.map((String f) {
              final bool selected = rescuer.activeFilter == f;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(f),
                  selected: selected,
                  onSelected: (_) => rescuer.setFilter(f),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),

        // Deduplicated mission cards
        ...clusters.map(
          (IncidentCluster c) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _MissionCard(cluster: c),
          ),
        ),
      ],
    );
  }

  void _showPasteChaosModal(BuildContext context) {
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
                'Paste Forwarded Chaos',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Milestone 4 wires this modal to POST /sos/parse-text so raw '
                'WhatsApp/social alerts are parsed into deduplicated clusters.',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              SizedBox(height: 12),
              TextField(
                maxLines: 3,
                decoration: InputDecoration(
                  hintText:
                      'e.g. "4 trapped on 2nd floor Sai Krupa CHS, elderly..."',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TacticalStatCard extends StatelessWidget {
  const _TacticalStatCard({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        child: Column(
          children: <Widget>[
            Text(
              value,
              style: TextStyle(
                color: accent,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MissionCard extends StatelessWidget {
  const _MissionCard({required this.cluster});

  final IncidentCluster cluster;

  @override
  Widget build(BuildContext context) {
    final RescuerProvider rescuer = context.read<RescuerProvider>();
    final Color statusColor = switch (cluster.status) {
      'open' => EchoTheme.sosRed,
      'claimed' => EchoTheme.tacticalAmber,
      'partial' => EchoTheme.tacticalCyan,
      _ => EchoTheme.safeGreen,
    };
    final bool isUnlocked = cluster.status == 'claimed' ||
        cluster.status == 'partial' ||
        cluster.status == 'resolved';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: statusColor),
                  ),
                  child: Text(
                    cluster.status.toUpperCase(),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'P${cluster.priorityScore}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                Text(
                  '${cluster.reportCount} merged reports',
                  style: const TextStyle(color: Colors.white60, fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              cluster.buildingName ?? cluster.buildingId ?? 'Unknown Location',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '${cluster.buildingId ?? "-"} · Floor ${cluster.floor} · '
              '${cluster.requestType.toUpperCase()}',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                Chip(
                  label: Text(
                    'Evacuated ${cluster.evacuatedCount}/${cluster.totalHeadcount}',
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                if (isUnlocked)
                  ...cluster.vulnerabilities.map(
                    (String v) => Chip(
                      label: Text(v.toUpperCase()),
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                else
                  const Chip(
                    label: Text('Unit details unlock on claim'),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            if (cluster.claimedByTeam != null) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                'Locked by ${cluster.claimedByTeam}',
                style: const TextStyle(
                  color: EchoTheme.tacticalCyan,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                if (cluster.status == 'open')
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: EchoTheme.tacticalCyan,
                        foregroundColor: Colors.black,
                      ),
                      onPressed: () => rescuer.claimCluster(cluster.id),
                      icon: const Icon(Icons.lock_rounded, size: 16),
                      label: const Text('Claim & Lock'),
                    ),
                  )
                else if (cluster.status != 'resolved') ...<Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => rescuer.evacuateOne(cluster.id),
                      icon: const Icon(Icons.person_remove_rounded, size: 16),
                      label: const Text('Evac -1'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: EchoTheme.safeGreen,
                        foregroundColor: Colors.black,
                      ),
                      onPressed: () => rescuer.markResolved(cluster.id),
                      icon: const Icon(Icons.check_rounded, size: 16),
                      label: const Text('Resolve'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

