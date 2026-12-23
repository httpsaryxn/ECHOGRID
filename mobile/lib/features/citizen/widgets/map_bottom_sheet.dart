import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme.dart';
import '../../../models/map_models.dart';
import '../../../providers/citizen_map_provider.dart';
import 'map_3d_markers.dart';

/// Truly draggable dark frosted bottom sheet (`DraggableScrollableSheet`).
/// Starts collapsed (`0.22`) and drags all the way down (`0.14`) so most of
/// the 3D map stays completely unobstructed, or up (`0.72`) to browse/search.
class MapBottomSheet extends StatelessWidget {
  const MapBottomSheet({
    super.key,
    required this.enableBlur,
    required this.isDisaster,
    required this.bottomInset,
    required this.onSelectHazard,
    required this.onSelectPlace,
    required this.onOpenReport,
  });

  final bool enableBlur;
  final bool isDisaster;
  final double bottomInset;
  final ValueChanged<RoadHazardReport> onSelectHazard;
  final ValueChanged<SafePlace> onSelectPlace;
  final VoidCallback onOpenReport;

  static const List<String> _filters = <String>[
    'All',
    'Shelters',
    'Flooded',
    'Live Wire',
    'Tree',
    'Dead End',
  ];

  @override
  Widget build(BuildContext context) {
    final CitizenMapProvider map = context.watch<CitizenMapProvider>();
    final List<SafePlace> places = map.filteredSafePlaces;
    final List<RoadHazardReport> hazards = map.filteredHazards;
    final WaypointRoute? route = map.activeRoute;

    return DraggableScrollableSheet(
      initialChildSize: 0.25,
      minChildSize: 0.14,
      maxChildSize: 0.72,
      snap: true,
      snapSizes: const <double>[0.14, 0.25, 0.46, 0.72],
      builder: (BuildContext context, ScrollController scrollController) {
        final Widget sheetInner = Container(
          decoration: BoxDecoration(
            color: isDisaster ? EchoTheme.oledBlack : MapPalette.sheetSurface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            border: Border(
              top: BorderSide(
                color: isDisaster ? EchoTheme.oledBorder : MapPalette.cardBorder,
                width: 0.9,
              ),
            ),
          ),
          child: ListView(
            controller: scrollController,
            padding: EdgeInsets.fromLTRB(16, 10, 16, bottomInset + 92),
            children: <Widget>[
              // Drag handle
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),

              // Compact inline route summary (replaces middle-of-screen blocker box)
              if (route != null || map.isRouting) ...<Widget>[
                _InlineRouteStrip(
                  route: route,
                  isRouting: map.isRouting,
                  onClear: map.clearRoute,
                ),
                const SizedBox(height: 10),
              ],

              // Search pill + Report button
              Container(
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                    width: 0.7,
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.search_rounded,
                      size: 18,
                      color: Colors.white.withValues(alpha: 0.65),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        onChanged: map.setSearchQuery,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Where to? Search road or shelter',
                          hintStyle: TextStyle(
                            color: Colors.white.withValues(alpha: 0.55),
                            fontSize: 13,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: onOpenReport,
                      child: Tooltip(
                        message: 'Report Road Hazard',
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.add_alert_rounded,
                            size: 19,
                            color: MapPalette.routeAccent.withValues(alpha: 0.94),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Compact horizontal filter chips
              SizedBox(
                height: 30,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _filters.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, int i) {
                    final String f = _filters[i];
                    final bool active = map.activeFilter == f;
                    return GestureDetector(
                      onTap: () => map.setFilter(f),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? MapPalette.routeAccent
                              : Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          f,
                          style: TextStyle(
                            color: active
                                ? const Color(0xFF0A0D10)
                                : Colors.white.withValues(alpha: 0.8),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),

              // Section heading
              Row(
                children: <Widget>[
                  const Text(
                    'Nearby Alerts & Safe Zones',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${hazards.length + places.length} pins',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              if (places.isEmpty && hazards.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'No matching hazards or shelters found.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 12,
                    ),
                  ),
                )
              else ...<Widget>[
                ...hazards.map(
                  (RoadHazardReport h) => _SheetRow(
                    icon: h.icon,
                    iconColor: h.isImpassable
                        ? EchoTheme.sosRed
                        : EchoTheme.stormAmber,
                    title: h.title,
                    subtitle:
                        '${h.typeLabel} · ${h.isImpassable ? "Impassable" : "Knee-deep"} · ${h.relativeAge}'
                        '${h.isUserContributed ? " · You" : ""}',
                    trailing: map.formatDistanceFromUser(h.point),
                    onTap: () => onSelectHazard(h),
                  ),
                ),
                ...places.map(
                  (SafePlace p) => _SheetRow(
                    icon: p.icon,
                    iconColor: p.type == 'registered_building'
                        ? MapPalette.routeAccent
                        : const Color(0xFF34D399),
                    title: p.name,
                    subtitle:
                        '${p.badgeLabel} · Elev ${p.elevationFt.toInt()} ft',
                    trailing: map.formatDistanceFromUser(p.point),
                    onTap: () => onSelectPlace(p),
                  ),
                ),
              ],
            ],
          ),
        );

        if (isDisaster || !enableBlur) return sheetInner;

        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: sheetInner,
          ),
        );
      },
    );
  }
}

/// Sleek single-line active route bar docked cleanly inside the bottom sheet
/// (never blocks the center of the map view).
class _InlineRouteStrip extends StatelessWidget {
  const _InlineRouteStrip({
    required this.route,
    required this.isRouting,
    required this.onClear,
  });

  final WaypointRoute? route;
  final bool isRouting;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final String summary = isRouting
        ? 'Calculating route...'
        : '${route!.etaLabel} · ${route!.formattedDistance} → ${route!.destinationName}';
    final String tag = (!isRouting && route!.nearbyHazardCount > 0)
        ? '${route!.nearbyHazardCount} hazard(s)'
        : (!isRouting && route!.isOfflineFallback)
            ? 'Offline'
            : 'Clear';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: MapPalette.routeAccent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: MapPalette.routeAccent.withValues(alpha: 0.45),
          width: 0.8,
        ),
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.route_rounded,
            size: 16,
            color: MapPalette.routeAccent,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              summary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (!isRouting) ...<Widget>[
            const SizedBox(width: 6),
            Text(
              tag,
              style: const TextStyle(
                color: MapPalette.routeAccent,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onClear,
            child: const Icon(
              Icons.close_rounded,
              size: 16,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetRow extends StatelessWidget {
  const _SheetRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        child: Row(
          children: <Widget>[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.14),
                shape: BoxShape.circle,
                border: Border.all(
                  color: iconColor.withValues(alpha: 0.35),
                  width: 0.8,
                ),
              ),
              child: Icon(icon, size: 17, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.62),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              trailing,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
