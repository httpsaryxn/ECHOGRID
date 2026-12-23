import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../core/local_db.dart';
import '../models/map_models.dart';
import '../services/routing_service.dart';

enum MapBaseLayer { satellite, street }

enum LocationStatus { idle, requesting, granted, denied, serviceDisabled }

/// Offline-first state provider for the Citizen 3D Hazard & Shelter Map.
/// Privacy rule: exposes only public road hazards, relief shelters, and the
/// citizen's own registered building anchor — never private SOS/resident data.
class CitizenMapProvider extends ChangeNotifier {
  CitizenMapProvider() {
    _hydrateHazards();
  }

  static const LatLng defaultAnchor = LatLng(19.0473, 73.0699);
  static const Distance _distance = Distance();

  // Seeded public relief points around Kharghar Sector 3, Navi Mumbai.
  final List<SafePlace> _safePlaces = const <SafePlace>[
    SafePlace(
      id: 'bld-khg-sec3-b14',
      name: 'Sai Krupa CHS',
      subtitle: 'KHG-SEC3-B14 · Registered Building',
      lat: 19.0473,
      lng: 73.0699,
      type: 'registered_building',
      elevationFt: 14,
      capacityLabel: 'Home Anchor',
      floors: 4,
    ),
    SafePlace(
      id: 'shl-sec3-school',
      name: 'Sector 3 Civic Relief Hall',
      subtitle: 'Community Shelter · Open 24×7',
      lat: 19.0499,
      lng: 73.0724,
      type: 'shelter',
      elevationFt: 24,
      capacityLabel: '320 cap',
      floors: 3,
    ),
    SafePlace(
      id: 'shl-utsav-high',
      name: 'Utsav Chowk High Ground',
      subtitle: 'Elevated Staging Zone · Dry Access',
      lat: 19.0442,
      lng: 73.0668,
      type: 'high_ground',
      elevationFt: 32,
      capacityLabel: 'Open Zone',
      floors: 2,
    ),
    SafePlace(
      id: 'med-kharghar-aid',
      name: 'Kharghar Emergency Aid Post',
      subtitle: 'Medical Triage · Ambulance Bay',
      lat: 19.0512,
      lng: 73.0688,
      type: 'medical',
      elevationFt: 22,
      capacityLabel: '24/7 Aid',
      floors: 4,
    ),
  ];

  List<RoadHazardReport> _hazards = <RoadHazardReport>[];
  LatLng _userLocation = defaultAnchor;
  bool _hasLiveGps = false;
  LocationStatus _locationStatus = LocationStatus.idle;
  String? _locationMessage;

  String _activeFilter = 'All';
  String _searchQuery = '';
  bool _is3dMode = true;
  MapBaseLayer _baseLayer = MapBaseLayer.satellite;
  bool _isPickingHazardLocation = false;
  LatLng? _pickedHazardPoint;

  WaypointRoute? _activeRoute;
  bool _isRouting = false;
  int _routeGen = 0;

  // Getters
  List<RoadHazardReport> get allHazards =>
      List<RoadHazardReport>.unmodifiable(_hazards);
  List<SafePlace> get allSafePlaces => _safePlaces;
  LatLng get userLocation => _userLocation;
  bool get hasLiveGps => _hasLiveGps;
  LocationStatus get locationStatus => _locationStatus;
  String? get locationMessage => _locationMessage;
  String get activeFilter => _activeFilter;
  String get searchQuery => _searchQuery;
  bool get is3dMode => _is3dMode;
  MapBaseLayer get baseLayer => _baseLayer;
  bool get isPickingHazardLocation => _isPickingHazardLocation;
  LatLng? get pickedHazardPoint => _pickedHazardPoint;
  WaypointRoute? get activeRoute => _activeRoute;
  bool get isRouting => _isRouting;

  int get impassableCount =>
      _hazards.where((RoadHazardReport h) => h.isImpassable).length;

  List<RoadHazardReport> get filteredHazards {
    final String q = _searchQuery.trim().toLowerCase();
    if (_activeFilter == 'Shelters') return const <RoadHazardReport>[];

    final List<RoadHazardReport> result = _hazards.where((RoadHazardReport h) {
      final bool matchesFilter = switch (_activeFilter) {
        'Flooded' => h.hazardType == 'flooded_road',
        'Live Wire' => h.hazardType == 'live_wire',
        'Tree' => h.hazardType == 'fallen_tree',
        'Dead End' => h.hazardType == 'dead_end',
        'Impassable' => h.isImpassable,
        _ => true,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return h.title.toLowerCase().contains(q) ||
          h.typeLabel.toLowerCase().contains(q) ||
          h.note.toLowerCase().contains(q);
    }).toList();

    result.sort((RoadHazardReport a, RoadHazardReport b) {
      final double da = _distance.as(LengthUnit.Meter, _userLocation, a.point);
      final double db = _distance.as(LengthUnit.Meter, _userLocation, b.point);
      return da.compareTo(db);
    });
    return result;
  }

  List<SafePlace> get filteredSafePlaces {
    final String q = _searchQuery.trim().toLowerCase();
    final bool showPlaces =
        _activeFilter == 'All' || _activeFilter == 'Shelters';
    if (!showPlaces) return const <SafePlace>[];

    final List<SafePlace> result = _safePlaces.where((SafePlace p) {
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          p.subtitle.toLowerCase().contains(q) ||
          p.badgeLabel.toLowerCase().contains(q);
    }).toList();

    result.sort((SafePlace a, SafePlace b) {
      final double da = _distance.as(LengthUnit.Meter, _userLocation, a.point);
      final double db = _distance.as(LengthUnit.Meter, _userLocation, b.point);
      return da.compareTo(db);
    });
    return result;
  }

  double distanceFromUser(LatLng point) =>
      _distance.as(LengthUnit.Meter, _userLocation, point);

  String formatDistanceFromUser(LatLng point) {
    final double meters = distanceFromUser(point);
    if (meters < 1000) return '${meters.round()}m';
    return '${(meters / 1000).toStringAsFixed(1)}km';
  }

  RoadHazardReport? get nearestHazard {
    if (_hazards.isEmpty) return null;
    RoadHazardReport closest = _hazards.first;
    double best = distanceFromUser(closest.point);
    for (final RoadHazardReport h in _hazards.skip(1)) {
      final double d = distanceFromUser(h.point);
      if (d < best) {
        best = d;
        closest = h;
      }
    }
    return closest;
  }

  Future<void> _hydrateHazards() async {
    try {
      _hazards = await LocalDb.instance.loadRoadHazards();
    } catch (_) {
      // Fallback seed for widget-test hosts without SQLite.
      final DateTime now = DateTime.now();
      _hazards = <RoadHazardReport>[
        RoadHazardReport(
          id: 'hz-sec3-circle',
          title: 'Sector 3 Main Circle',
          lat: 19.0484,
          lng: 73.0686,
          hazardType: 'flooded_road',
          severity: 'impassable',
          note: 'Waist-deep waterlogging near bus stop.',
          reportedAt: now.subtract(const Duration(minutes: 4)),
          synced: true,
        ),
        RoadHazardReport(
          id: 'hz-station-underpass',
          title: 'Station Road Underpass',
          lat: 19.0457,
          lng: 73.0715,
          hazardType: 'live_wire',
          severity: 'impassable',
          note: 'Snapped line near wet drainage grate.',
          reportedAt: now.subtract(const Duration(minutes: 11)),
          synced: true,
        ),
        RoadHazardReport(
          id: 'hz-east-lane',
          title: 'Sai Krupa East Lane',
          lat: 19.0470,
          lng: 73.0718,
          hazardType: 'fallen_tree',
          severity: 'knee_deep',
          note: 'Partial branch blockage; passable on foot.',
          reportedAt: now.subtract(const Duration(minutes: 16)),
          synced: true,
        ),
      ];
    }
    notifyListeners();
  }

  /// Requests runtime GPS permission and moves the user's beacon to live location.
  Future<bool> requestAndFetchLocation() async {
    if (_locationStatus == LocationStatus.requesting) return false;
    _locationStatus = LocationStatus.requesting;
    _locationMessage = 'Requesting location access...';
    notifyListeners();

    try {
      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _locationStatus = LocationStatus.serviceDisabled;
        _locationMessage = 'GPS off · showing Sector 3 anchor';
        notifyListeners();
        return false;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _locationStatus = LocationStatus.denied;
        _locationMessage = permission == LocationPermission.deniedForever
            ? 'Location denied in settings · using anchor'
            : 'Location denied · using Sector 3 anchor';
        notifyListeners();
        return false;
      }

      final Position pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );

      _userLocation = LatLng(pos.latitude, pos.longitude);
      _hasLiveGps = true;
      _locationStatus = LocationStatus.granted;
      _locationMessage = null;
      notifyListeners();
      return true;
    } catch (_) {
      _locationStatus = LocationStatus.denied;
      _locationMessage = 'GPS unavailable · using Sector 3 anchor';
      notifyListeners();
      return false;
    }
  }

  void setFilter(String filter) {
    _activeFilter = filter;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void toggle3dMode() {
    _is3dMode = !_is3dMode;
    notifyListeners();
  }

  void toggleBaseLayer() {
    _baseLayer = _baseLayer == MapBaseLayer.satellite
        ? MapBaseLayer.street
        : MapBaseLayer.satellite;
    notifyListeners();
  }

  void setPickingHazardLocation(bool enabled) {
    _isPickingHazardLocation = enabled;
    if (!enabled) _pickedHazardPoint = null;
    notifyListeners();
  }

  void setPickedHazardPoint(LatLng point) {
    _pickedHazardPoint = point;
    notifyListeners();
  }

  Future<void> addHazardReport({
    required String title,
    required String hazardType,
    required String severity,
    required LatLng point,
    String note = '',
  }) async {
    final RoadHazardReport report = RoadHazardReport(
      id: 'usr-${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      lat: point.latitude,
      lng: point.longitude,
      hazardType: hazardType,
      severity: severity,
      note: note.trim(),
      reportedAt: DateTime.now().toUtc(),
      synced: false,
      isUserContributed: true,
    );

    _hazards = <RoadHazardReport>[report, ..._hazards];
    _isPickingHazardLocation = false;
    _pickedHazardPoint = null;
    notifyListeners();

    try {
      await LocalDb.instance.insertRoadHazard(report);
    } catch (_) {
      // Keep in-memory on hosts without SQLite.
    }
  }

  Future<void> routeToDestination({
    required LatLng destination,
    required String name,
    required String subtitle,
    required bool allowNetwork,
  }) async {
    final int gen = ++_routeGen;
    _isRouting = true;
    notifyListeners();

    final WaypointRoute route = await RoutingService.computeRoute(
      origin: _userLocation,
      destination: destination,
      destinationName: name,
      destinationSubtitle: subtitle,
      hazards: _hazards,
      allowNetwork: allowNetwork,
    );

    if (gen != _routeGen) return;
    _activeRoute = route;
    _isRouting = false;
    notifyListeners();
  }

  void clearRoute() {
    _routeGen++;
    _activeRoute = null;
    _isRouting = false;
    notifyListeners();
  }
}

