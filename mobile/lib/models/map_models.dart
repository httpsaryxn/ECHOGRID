import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

/// Public crowd-sourced road hazard matching `road_hazards` in supabase_schema.sql.
/// Privacy rule: never stores personal/unit-level vulnerable resident details.
class RoadHazardReport {
  const RoadHazardReport({
    required this.id,
    required this.title,
    required this.lat,
    required this.lng,
    required this.hazardType,
    required this.severity,
    this.note = '',
    required this.reportedAt,
    this.synced = false,
    this.isUserContributed = false,
  });

  final String id;
  final String title;
  final double lat;
  final double lng;

  /// One of: `flooded_road`, `dead_end`, `fallen_tree`, `live_wire`
  final String hazardType;

  /// One of: `knee_deep`, `impassable`
  final String severity;
  final String note;
  final DateTime reportedAt;
  final bool synced;
  final bool isUserContributed;

  LatLng get point => LatLng(lat, lng);

  bool get isImpassable => severity == 'impassable';

  String get typeLabel => switch (hazardType) {
        'flooded_road' => 'Flooded Road',
        'dead_end' => 'Dead End',
        'fallen_tree' => 'Fallen Tree',
        'live_wire' => 'Live Wire',
        _ => 'Hazard',
      };

  IconData get icon => switch (hazardType) {
        'flooded_road' => Icons.water_rounded,
        'dead_end' => Icons.block_rounded,
        'fallen_tree' => Icons.park_rounded,
        'live_wire' => Icons.electric_bolt_rounded,
        _ => Icons.warning_amber_rounded,
      };

  String get relativeAge {
    final Duration diff = DateTime.now().difference(reportedAt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  Map<String, dynamic> toDbMap() => <String, dynamic>{
        'id': id,
        'title': title,
        'lat': lat,
        'lng': lng,
        'hazard_type': hazardType,
        'severity': severity,
        'note': note,
        'reported_at': reportedAt.toUtc().toIso8601String(),
        'synced': synced ? 1 : 0,
        'is_user_contributed': isUserContributed ? 1 : 0,
      };

  factory RoadHazardReport.fromDbMap(Map<String, dynamic> row) =>
      RoadHazardReport(
        id: row['id'] as String,
        title: row['title'] as String,
        lat: (row['lat'] as num).toDouble(),
        lng: (row['lng'] as num).toDouble(),
        hazardType: row['hazard_type'] as String,
        severity: (row['severity'] as String?) ?? 'impassable',
        note: (row['note'] as String?) ?? '',
        reportedAt: DateTime.tryParse((row['reported_at'] as String?) ?? '') ??
            DateTime.now(),
        synced: (row['synced'] as int? ?? 0) == 1,
        isUserContributed: (row['is_user_contributed'] as int? ?? 0) == 1,
      );

  Map<String, dynamic> toApiJson() => <String, dynamic>{
        'lat': lat,
        'lng': lng,
        'hazard_type': hazardType,
        'severity': severity,
        'reported_at': reportedAt.toUtc().toIso8601String(),
      };
}

/// Public safe shelter, medical post, or user's own registered building anchor.
class SafePlace {
  const SafePlace({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.lat,
    required this.lng,
    required this.type,
    required this.elevationFt,
    required this.capacityLabel,
    this.floors = 3,
  });

  final String id;
  final String name;
  final String subtitle;
  final double lat;
  final double lng;

  /// One of: `registered_building`, `shelter`, `medical`, `high_ground`
  final String type;
  final double elevationFt;
  final String capacityLabel;
  final int floors;

  LatLng get point => LatLng(lat, lng);

  IconData get icon => switch (type) {
        'registered_building' => Icons.apartment_rounded,
        'shelter' => Icons.shield_rounded,
        'medical' => Icons.local_hospital_rounded,
        'high_ground' => Icons.terrain_rounded,
        _ => Icons.place_rounded,
      };

  String get badgeLabel => switch (type) {
        'registered_building' => 'Your Building',
        'shelter' => 'Safe Shelter',
        'medical' => 'Medical Aid',
        'high_ground' => 'High Ground',
        _ => 'Safe Point',
      };
}

/// Computed waypoint route from user's location to any selected destination.
class WaypointRoute {
  const WaypointRoute({
    required this.points,
    required this.distanceMeters,
    required this.etaMinutes,
    required this.destinationName,
    required this.destinationSubtitle,
    required this.destinationPoint,
    required this.isOfflineFallback,
    required this.nearbyHazardCount,
  });

  final List<LatLng> points;
  final double distanceMeters;
  final int etaMinutes;
  final String destinationName;
  final String destinationSubtitle;
  final LatLng destinationPoint;
  final bool isOfflineFallback;
  final int nearbyHazardCount;

  String get formattedDistance {
    if (distanceMeters < 1000) {
      return '${distanceMeters.round()} m';
    }
    return '${(distanceMeters / 1000).toStringAsFixed(1)} km';
  }

  String get etaLabel => etaMinutes <= 1 ? '1m' : '${etaMinutes}m';
}

