import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/map_models.dart';
import '../../providers/app_state_provider.dart';
import '../../providers/citizen_map_provider.dart';
import 'widgets/map_3d_markers.dart';
import 'widgets/map_3d_webview.dart';
import 'widgets/map_bottom_sheet.dart';
import 'widgets/report_hazard_sheet.dart';

/// Full-bleed Citizen 3D Hazard & Shelter Map:
/// - Online: Real WebGL 3D extruded buildings + 3D elevation terrain (AWS DEM)
///   + real-world place/landmark names (OpenFreeMap Liberty) + natural Esri
///   World Imagery satellite layer via `webview_flutter` (ZERO paid API keys).
/// - Offline / Battery Guard (<15%) / Disaster Mode: Fast local `flutter_map`
///   dark grid showing cached SQLite hazards & shelters cleanly.
class CitizenMapScreen extends StatefulWidget {
  const CitizenMapScreen({super.key, this.isActive = true});

  final bool isActive;

  @override
  State<CitizenMapScreen> createState() => _CitizenMapScreenState();
}

class _CitizenMapScreenState extends State<CitizenMapScreen> {
  final MapController _offlineMapController = MapController();
  Map3dBridgeHandle? _map3dHandle;
  bool _permissionAskedOnce = false;

  @override
  void initState() {
    super.initState();
    if (widget.isActive) {
      _scheduleInitialLocate();
    }
  }

  @override
  void didUpdateWidget(covariant CitizenMapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive && !_permissionAskedOnce) {
      _scheduleInitialLocate();
    }
  }

  void _scheduleInitialLocate() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _permissionAskedOnce) return;
      _permissionAskedOnce = true;
      _locateUser(moveCamera: true);
    });
  }

  Future<void> _locateUser({required bool moveCamera}) async {
    final CitizenMapProvider map = context.read<CitizenMapProvider>();
    final bool ok = await map.requestAndFetchLocation();
    if (!mounted) return;
    if (ok && moveCamera) {
      _map3dHandle?.flyToUser(map.userLocation);
      try {
        _offlineMapController.move(map.userLocation, 15.8);
      } catch (_) {}
    }
  }

  void _openReportSheet({LatLng? overridePoint}) {
    final CitizenMapProvider map = context.read<CitizenMapProvider>();
    final LatLng target = overridePoint ?? map.userLocation;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: const Color(0xF2101216),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        side: BorderSide(color: MapPalette.cardBorder),
      ),
      builder: (_) => ReportHazardSheet(
        initialPoint: target,
        onSubmit: ({
          required String title,
          required String hazardType,
          required String severity,
          required LatLng point,
          required String note,
        }) async {
          await map.addHazardReport(
            title: title,
            hazardType: hazardType,
            severity: severity,
            point: point,
            note: note,
          );
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Alert published & saved to offline map vault.'),
            ),
          );
        },
        onPickOnMap: () {
          map.setPickingHazardLocation(true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Tap anywhere on the 3D map to pin the hazard.'),
              duration: Duration(seconds: 3),
            ),
          );
        },
      ),
    );
  }

  Future<void> _routeTo(
    LatLng point, {
    required String name,
    required String subtitle,
  }) async {
    final AppStateProvider appState = context.read<AppStateProvider>();
    final CitizenMapProvider map = context.read<CitizenMapProvider>();
    await map.routeToDestination(
      destination: point,
      name: name,
      subtitle: subtitle,
      allowNetwork: !appState.isLowPower,
    );
    if (!mounted) return;

    final LatLng origin = map.userLocation;
    _map3dHandle?.fitRoute(origin, point);
    try {
      const Distance dist = Distance();
      if (dist.as(LengthUnit.Meter, origin, point) > 25) {
        _offlineMapController.fitCamera(
          CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(<LatLng>[origin, point]),
            padding: const EdgeInsets.fromLTRB(56, 128, 56, 220),
            maxZoom: 16.5,
          ),
        );
      }
    } catch (_) {}
  }

  void _handleMapTap(LatLng point) {
    final CitizenMapProvider map = context.read<CitizenMapProvider>();
    if (map.isPickingHazardLocation) {
      map.setPickedHazardPoint(point);
      map.setPickingHazardLocation(false);
      _openReportSheet(overridePoint: point);
      return;
    }

    _routeTo(
      point,
      name: 'Pinned Waypoint',
      subtitle:
          '${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)}',
    );
  }

  void _handleHazardTapById(String id) {
    final CitizenMapProvider map = context.read<CitizenMapProvider>();
    final RoadHazardReport? match = map.allHazards
        .cast<RoadHazardReport?>()
        .firstWhere((RoadHazardReport? h) => h?.id == id, orElse: () => null);
    if (match == null) return;
    _routeTo(
      match.point,
      name: match.title,
      subtitle:
          '${match.typeLabel} · ${match.isImpassable ? "Impassable" : "Knee-deep"}',
    );
  }

  void _handlePlaceTapById(String id) {
    final CitizenMapProvider map = context.read<CitizenMapProvider>();
    final SafePlace? match = map.allSafePlaces
        .cast<SafePlace?>()
        .firstWhere((SafePlace? p) => p?.id == id, orElse: () => null);
    if (match == null) return;
    _routeTo(
      match.point,
      name: match.name,
      subtitle: match.badgeLabel,
    );
  }

  void _showFilterMenu(BuildContext context) {
    final CitizenMapProvider map = context.read<CitizenMapProvider>();
    const List<String> options = <String>[
      'All',
      'Impassable',
      'Shelters',
      'Flooded',
      'Live Wire',
      'Tree',
      'Dead End',
    ];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: const Color(0xF2101216),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Filter Map Layers',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: options.map((String opt) {
                  final bool selected = map.activeFilter == opt;
                  return ChoiceChip(
                    label: Text(opt),
                    selected: selected,
                    onSelected: (_) {
                      map.setFilter(opt);
                      Navigator.of(context).pop();
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStateProvider appState = context.watch<AppStateProvider>();
    final CitizenMapProvider map = context.watch<CitizenMapProvider>();
    final bool isDisaster = appState.appMode == AppMode.disaster;
    final bool enableBlur = !appState.shouldDisableAnimations;
    final bool useReal3dWebView = !appState.isLowPower && !isDisaster;
    final double topInset = MediaQuery.paddingOf(context).top;
    final double bottomInset = MediaQuery.paddingOf(context).bottom;

    final WaypointRoute? route = map.activeRoute;
    final List<RoadHazardReport> hazards = map.filteredHazards;
    final List<SafePlace> places = map.filteredSafePlaces;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        ColoredBox(
          color: isDisaster ? EchoTheme.oledBlack : const Color(0xFF0D1014),
        ),

        // 1. Real 3D WebGL Map (buildings + DEM terrain + real place names)
        //    OR fast offline fallback grid in Disaster Mode / Battery Guard (<15%)
        if (useReal3dWebView)
          Map3dWebView(
            userLocation: map.userLocation,
            is3d: map.is3dMode,
            baseLayer: map.baseLayer,
            hazards: hazards,
            places: places,
            activeRoute: route,
            onMapTap: _handleMapTap,
            onHazardTap: _handleHazardTapById,
            onPlaceTap: _handlePlaceTapById,
            controllerRef: (Map3dBridgeHandle handle) => _map3dHandle = handle,
          )
        else
          FlutterMap(
            mapController: _offlineMapController,
            options: MapOptions(
              initialCenter: map.userLocation,
              initialZoom: 15.6,
              backgroundColor:
                  isDisaster ? EchoTheme.oledBlack : const Color(0xFF0F1115),
              onTap: (_, LatLng pt) => _handleMapTap(pt),
            ),
            children: <Widget>[
              OfflineTopoGridLayer(oledMode: isDisaster),
              if (route != null && route.points.length >= 2)
                PolylineLayer(
                  polylines: <Polyline>[
                    Polyline(
                      points: route.points,
                      color: MapPalette.routeAccent,
                      strokeWidth: 3.6,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: <Marker>[
                  ...places.map(
                    (SafePlace p) => Marker(
                      point: p.point,
                      width: 68,
                      height: 70,
                      child: ExtrudedBuildingMarker(
                        place: p,
                        isSelected: false,
                        is3d: false,
                        onTap: () => _routeTo(
                          p.point,
                          name: p.name,
                          subtitle: p.badgeLabel,
                        ),
                      ),
                    ),
                  ),
                  ...hazards.map(
                    (RoadHazardReport h) => Marker(
                      point: h.point,
                      width: 40,
                      height: 40,
                      child: HazardPinMarker(
                        hazard: h,
                        isSelected: false,
                        onTap: () => _routeTo(
                          h.point,
                          name: h.title,
                          subtitle: h.typeLabel,
                        ),
                      ),
                    ),
                  ),
                  if (route != null)
                    Marker(
                      point: route.destinationPoint,
                      width: 44,
                      height: 50,
                      child: const DestinationPinMarker(),
                    ),
                  Marker(
                    point: map.userLocation,
                    width: 48,
                    height: 52,
                    child: const UserLocationBeacon(),
                  ),
                ],
              ),
            ],
          ),

        // 2. Subtle neutral top vignette for readable floating controls
        const IgnorePointer(
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              height: 112,
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[Color(0x88000000), Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
        ),

        // 3. Top Floating Controls
        Positioned(
          top: topInset + 10,
          left: 16,
          right: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Row(
                children: <Widget>[
                  _RoundGlassButton(
                    icon: map.hasLiveGps
                        ? Icons.my_location_rounded
                        : Icons.gps_not_fixed_rounded,
                    tooltip: 'Center on my GPS location',
                    enableBlur: enableBlur,
                    accent:
                        map.hasLiveGps ? MapPalette.userBlue : Colors.white,
                    onTap: () => _locateUser(moveCamera: true),
                  ),
                  const SizedBox(width: 8),
                  _RoundGlassButton(
                    label: map.is3dMode ? '3D' : '2D',
                    tooltip: 'Toggle 3D buildings & terrain',
                    enableBlur: enableBlur,
                    accent:
                        map.is3dMode ? MapPalette.routeAccent : Colors.white,
                    onTap: map.toggle3dMode,
                  ),
                  const Spacer(),
                  _RoundGlassButton(
                    icon: map.baseLayer == MapBaseLayer.satellite
                        ? Icons.map_outlined
                        : Icons.satellite_alt_rounded,
                    tooltip: 'Switch satellite / street 3D map',
                    enableBlur: enableBlur,
                    onTap: map.toggleBaseLayer,
                  ),
                  const SizedBox(width: 8),
                  _RoundGlassButton(
                    icon: Icons.add_alert_rounded,
                    tooltip: 'Contribute crowdsourced hazard alert',
                    enableBlur: enableBlur,
                    showRedDot: true,
                    onTap: _openReportSheet,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  if (map.isPickingHazardLocation)
                    _StatusChipPill(
                      label: 'Tap map to place pin · Cancel',
                      color: EchoTheme.stormAmber,
                      onTap: () => map.setPickingHazardLocation(false),
                    )
                  else ...<Widget>[
                    if (!useReal3dWebView)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _StatusChipPill(
                          label:
                              isDisaster ? 'OLED Mode' : 'Offline Fallback',
                          color: EchoTheme.sosRed,
                        ),
                      ),
                    _FilterDropdownPill(
                      label: map.activeFilter == 'All'
                          ? '${map.allHazards.length} hazards nearby'
                          : '${map.activeFilter} · ${hazards.length + places.length}',
                      enableBlur: enableBlur,
                      onTap: () => _showFilterMenu(context),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),

        // 4. Draggable Bottom Sheet (no center-screen blocker box)
        MapBottomSheet(
          enableBlur: enableBlur,
          isDisaster: isDisaster,
          bottomInset: bottomInset,
          onOpenReport: _openReportSheet,
          onSelectHazard: (RoadHazardReport h) => _routeTo(
            h.point,
            name: h.title,
            subtitle:
                '${h.typeLabel} · ${h.isImpassable ? "Impassable" : "Knee-deep"}',
          ),
          onSelectPlace: (SafePlace p) => _routeTo(
            p.point,
            name: p.name,
            subtitle: p.badgeLabel,
          ),
        ),
      ],
    );
  }
}

class _RoundGlassButton extends StatelessWidget {
  const _RoundGlassButton({
    this.icon,
    this.label,
    required this.tooltip,
    required this.enableBlur,
    required this.onTap,
    this.accent = Colors.white,
    this.showRedDot = false,
  });

  final IconData? icon;
  final String? label;
  final String tooltip;
  final bool enableBlur;
  final VoidCallback onTap;
  final Color accent;
  final bool showRedDot;

  @override
  Widget build(BuildContext context) {
    final Widget body = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: MapPalette.glassSurface,
        shape: BoxShape.circle,
        border: Border.all(color: MapPalette.cardBorder, width: 0.8),
      ),
      alignment: Alignment.center,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          if (label != null)
            Text(
              label!,
              style: TextStyle(
                color: accent,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            )
          else
            Icon(icon, color: accent, size: 19),
          if (showRedDot)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: EchoTheme.sosRed,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );

    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: enableBlur
            ? ClipOval(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: body,
                ),
              )
            : body,
      ),
    );
  }
}

class _FilterDropdownPill extends StatelessWidget {
  const _FilterDropdownPill({
    required this.label,
    required this.enableBlur,
    required this.onTap,
  });

  final String label;
  final bool enableBlur;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Widget pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: MapPalette.glassSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MapPalette.cardBorder, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Colors.white70,
            size: 16,
          ),
        ],
      ),
    );

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: enableBlur
          ? ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: pill,
              ),
            )
          : pill,
    );
  }
}

class _StatusChipPill extends StatelessWidget {
  const _StatusChipPill({
    required this.label,
    required this.color,
    this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
