import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../models/family_profile.dart';
import '../../providers/citizen_provider.dart';

/// Local SQLite-backed household profile form for offline SOS enrichment.
class FamilyScreen extends StatefulWidget {
  const FamilyScreen({super.key});

  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen> {
  final TextEditingController _unitCtrl = TextEditingController();
  final TextEditingController _medsCtrl = TextEditingController();

  int _headcount = 4;
  int _floor = 2;
  String _bloodGroup = 'O+';
  Set<String> _vulnerabilities = <String>{'Elderly', 'Wheelchair'};
  bool _hydrated = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final CitizenProvider citizen = context.watch<CitizenProvider>();
    if (!_hydrated && !citizen.isLoading) {
      final FamilyProfile p = citizen.profile;
      _unitCtrl.text = p.unit;
      _medsCtrl.text = p.criticalMeds;
      _headcount = p.headcount;
      _floor = p.floor;
      _bloodGroup = AppConstants.bloodGroups.contains(p.bloodGroup)
          ? p.bloodGroup
          : 'Unknown';
      _vulnerabilities = p.vulnerabilities.toSet();
      _hydrated = true;
    }
  }

  @override
  void dispose() {
    _unitCtrl.dispose();
    _medsCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final CitizenProvider citizen = context.read<CitizenProvider>();
    final FamilyProfile updated = FamilyProfile(
      buildingId: citizen.profile.buildingId,
      unit: _unitCtrl.text.trim(),
      headcount: _headcount,
      floor: _floor,
      bloodGroup: _bloodGroup,
      criticalMeds: _medsCtrl.text.trim(),
      vulnerabilities: _vulnerabilities.toList(),
    );
    final bool ok = await citizen.saveFamilyProfile(updated);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Saved offline to local SQLite vault.'
              : 'Could not save locally (${citizen.dbError ?? "unknown error"}).',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final CitizenProvider citizen = context.watch<CitizenProvider>();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: <Widget>[
                const Icon(Icons.lock_outline_rounded, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Stored only on this device (${citizen.profile.buildingId}). '
                    'Exposed solely inside a claimed rescue mission.',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Household headcount & floor steppers
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _StepperRow(
                  label: 'Household Headcount',
                  valueText: '$_headcount',
                  onDecrement: _headcount > 1
                      ? () => setState(() => _headcount--)
                      : null,
                  onIncrement: _headcount < 20
                      ? () => setState(() => _headcount++)
                      : null,
                ),
                const Divider(height: 24),
                _StepperRow(
                  label: 'Floor Number (manual)',
                  valueText: 'Floor $_floor',
                  onDecrement:
                      _floor > 0 ? () => setState(() => _floor--) : null,
                  onIncrement:
                      _floor < 15 ? () => setState(() => _floor++) : null,
                ),
                const Divider(height: 24),
                TextField(
                  controller: _unitCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Flat / Unit Number',
                    hintText: 'e.g. 204',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Medical info
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                DropdownButtonFormField<String>(
                  initialValue: _bloodGroup,
                  decoration: const InputDecoration(
                    labelText: 'Primary Blood Group',
                    border: OutlineInputBorder(),
                  ),
                  items: AppConstants.bloodGroups
                      .map(
                        (String bg) => DropdownMenuItem<String>(
                          value: bg,
                          child: Text(bg),
                        ),
                      )
                      .toList(),
                  onChanged: (String? value) {
                    if (value != null) setState(() => _bloodGroup = value);
                  },
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _medsCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Critical Medications',
                    hintText: 'e.g. Insulin, Blood pressure tablets',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Vulnerability tags
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Vulnerability Tags',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppConstants.vulnerabilityOptions.map((String tag) {
                    final bool selected = _vulnerabilities.contains(tag);
                    return FilterChip(
                      label: Text(tag),
                      selected: selected,
                      onSelected: (bool on) {
                        setState(() {
                          if (on) {
                            _vulnerabilities.add(tag);
                          } else {
                            _vulnerabilities.remove(tag);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        FilledButton.icon(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 15),
          ),
          onPressed: citizen.isSaving ? null : _save,
          icon: const Icon(Icons.save_rounded),
          label: Text(
            citizen.isSaving ? 'Saving...' : 'Save to Offline Vault',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.valueText,
    this.onDecrement,
    this.onIncrement,
  });

  final String label;
  final String valueText;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
        IconButton.outlined(
          onPressed: onDecrement,
          icon: const Icon(Icons.remove_rounded, size: 18),
        ),
        SizedBox(
          width: 72,
          child: Text(
            valueText,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
        ),
        IconButton.outlined(
          onPressed: onIncrement,
          icon: const Icon(Icons.add_rounded, size: 18),
        ),
      ],
    );
  }
}

