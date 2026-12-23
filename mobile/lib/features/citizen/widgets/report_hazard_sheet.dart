import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme.dart';
import 'map_3d_markers.dart';

/// Crowdsourced hazard report bottom sheet allowing citizens to report
/// flooded roads, live wires, fallen trees, or dead ends offline-first.
class ReportHazardSheet extends StatefulWidget {
  const ReportHazardSheet({
    super.key,
    required this.initialPoint,
    required this.onSubmit,
    required this.onPickOnMap,
  });

  final LatLng initialPoint;
  final Future<void> Function({
    required String title,
    required String hazardType,
    required String severity,
    required LatLng point,
    required String note,
  }) onSubmit;
  final VoidCallback onPickOnMap;

  @override
  State<ReportHazardSheet> createState() => _ReportHazardSheetState();
}

class _ReportHazardSheetState extends State<ReportHazardSheet> {
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();

  String _hazardType = 'flooded_road';
  String _severity = 'impassable';
  bool _submitting = false;

  static const List<({String id, String label, IconData icon})> _types =
      <({String id, String label, IconData icon})>[
    (id: 'flooded_road', label: 'Flooded', icon: Icons.water_rounded),
    (id: 'live_wire', label: 'Live Wire', icon: Icons.electric_bolt_rounded),
    (id: 'fallen_tree', label: 'Fallen Tree', icon: Icons.park_rounded),
    (id: 'dead_end', label: 'Dead End', icon: Icons.block_rounded),
  ];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final String rawTitle = _titleCtrl.text.trim();
    final String fallbackLabel =
        _types.firstWhere((t) => t.id == _hazardType).label;
    setState(() => _submitting = true);
    await widget.onSubmit(
      title: rawTitle.isEmpty ? '$fallbackLabel near Sector 3' : rawTitle,
      hazardType: _hazardType,
      severity: _severity,
      point: widget.initialPoint,
      note: _noteCtrl.text.trim(),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final double bottomPad = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, bottomPad + 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.add_location_alt_rounded,
                    color: MapPalette.routeAccent,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Report Road Hazard',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: MapPalette.routeAccent,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onPickOnMap();
                    },
                    icon: const Icon(Icons.touch_app_rounded, size: 15),
                    label: const Text('Pick on map',
                        style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Pin: ${widget.initialPoint.latitude.toStringAsFixed(4)}, '
                '${widget.initialPoint.longitude.toStringAsFixed(4)} · Saved offline first',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.62),
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'HAZARD TYPE',
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _types.map((t) {
                  final bool selected = _hazardType == t.id;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => _hazardType = t.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: selected
                            ? MapPalette.routeAccent.withValues(alpha: 0.2)
                            : const Color(0x14FFFFFF),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? MapPalette.routeAccent
                              : const Color(0x28FFFFFF),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            t.icon,
                            size: 15,
                            color:
                                selected ? MapPalette.routeAccent : Colors.white,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            t.label,
                            style: TextStyle(
                              color: selected ? Colors.white : Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              const Text(
                'SEVERITY',
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _SeverityOption(
                      label: 'Knee-Deep',
                      selected: _severity == 'knee_deep',
                      color: EchoTheme.stormAmber,
                      onTap: () => setState(() => _severity = 'knee_deep'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SeverityOption(
                      label: 'Impassable',
                      selected: _severity == 'impassable',
                      color: EchoTheme.sosRed,
                      onTap: () => setState(() => _severity = 'impassable'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _titleCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Landmark (e.g. Near Sector 3 Bus Stop)',
                  hintStyle: const TextStyle(color: Colors.white38),
                  filled: true,
                  fillColor: const Color(0x14FFFFFF),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0x28FFFFFF)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _noteCtrl,
                maxLines: 2,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Optional detail for neighbors & rescuers...',
                  hintStyle: const TextStyle(color: Colors.white38),
                  filled: true,
                  fillColor: const Color(0x14FFFFFF),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0x28FFFFFF)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: MapPalette.routeAccent,
                    foregroundColor: const Color(0xFF0A0F0C),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  onPressed: _submitting ? null : _submit,
                  icon: const Icon(Icons.publish_rounded, size: 18),
                  label: Text(
                    _submitting ? 'Saving...' : 'Publish Alert to Map',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SeverityOption extends StatelessWidget {
  const _SeverityOption({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.22)
              : const Color(0x14FFFFFF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color : const Color(0x28FFFFFF),
            width: selected ? 1.5 : 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white70,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

