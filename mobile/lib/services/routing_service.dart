import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../models/map_models.dart';

/// Free, key-less routing service:
/// - Online: fetches real walking/road polyline via OSRM public server.
/// - Offline / Low Power / Timeout: builds a smooth hazard-aware fallback
///   waypoint route immediately so navigation never blocks or crashes.
class RoutingService {
  const RoutingService._();

  static const Distance _distance = Distance();

  static Future<WaypointRoute> computeRoute({
    required LatLng origin,
    required LatLng destination,
    required String destinationName,
    required String destinationSubtitle,
    required List<RoadHazardReport> hazards,
    required bool allowNetwork,
  }) async {
    List<LatLng>? polyline;
    double? totalMeters;
    bool isOffline = true;

    if (allowNetwork) {
      try {
        final Uri uri = Uri.parse(
          'https://router.project-osrm.org/route/v1/foot/'
          '${origin.longitude},${origin.latitude};'
          '${destination.longitude},${destination.latitude}'
          '?overview=full&geometries=geojson',
        );
        final http.Response res =
            await http.get(uri).timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          final Map<String, dynamic> data =
              jsonDecode(res.body) as Map<String, dynamic>;
          final List<dynamic> routes =
              (data['routes'] as List<dynamic>?) ?? <dynamic>[];
          if (routes.isNotEmpty) {
            final Map<String, dynamic> first =
                routes.first as Map<String, dynamic>;
            final Map<String, dynamic> geom =
                first['geometry'] as Map<String, dynamic>;
            final List<dynamic> coords =
                (geom['coordinates'] as List<dynamic>?) ?? <dynamic>[];
            final List<LatLng> parsed = coords
                .map((dynamic c) {
                  final List<dynamic> pair = c as List<dynamic>;
                  return LatLng(
                    (pair[1] as num).toDouble(),
                    (pair[0] as num).toDouble(),
                  );
                })
                .toList();
            if (parsed.length >= 2) {
              polyline = parsed;
              totalMeters = (first['distance'] as num?)?.toDouble();
              isOffline = false;
            }
          }
        }
      } catch (_) {
        // Fallback silently to offline route generation below.
      }
    }

    final List<LatLng> finalPoints =
        polyline ?? _buildOfflineWaypointCurve(origin, destination, hazards);
    final double meters = totalMeters ?? _polylineLengthMeters(finalPoints);

    // Conservative monsoon walking pace (~3.8 km/h ≈ 63 m/min).
    final int etaMins = math.max(1, (meters / 63.0).ceil());
    final int nearbyHazards =
        _countHazardsNearPolyline(finalPoints, hazards, thresholdMeters: 110);

    return WaypointRoute(
      points: finalPoints,
      distanceMeters: meters,
      etaMinutes: etaMins,
      destinationName: destinationName,
      destinationSubtitle: destinationSubtitle,
      destinationPoint: destination,
      isOfflineFallback: isOffline,
      nearbyHazardCount: nearbyHazards,
    );
  }

  /// Generates a gentle road-like curved path that deflects slightly away
  /// from any impassable hazard located close to the midpoint.
  static List<LatLng> _buildOfflineWaypointCurve(
    LatLng origin,
    LatLng destination,
    List<RoadHazardReport> hazards,
  ) {
    final LatLng mid = LatLng(
      (origin.latitude + destination.latitude) / 2,
      (origin.longitude + destination.longitude) / 2,
    );
    double dLat = destination.latitude - origin.latitude;
    double dLng = destination.longitude - origin.longitude;
    final double len = math.sqrt(dLat * dLat + dLng * dLng);
    if (len < 1e-6) return <LatLng>[origin, destination];

    // Unit perpendicular vector.
    double pLat = -dLng / len;
    double pLng = dLat / len;
    double bend = math.min(0.0012, len * 0.16);

    for (final RoadHazardReport h in hazards) {
      if (!h.isImpassable) continue;
      final double dMid = _distance.as(LengthUnit.Meter, mid, h.point);
      if (dMid < 180) {
        // Deflect away from the hazard side.
        final double dot =
            (h.lat - mid.latitude) * pLat + (h.lng - mid.longitude) * pLng;
        if (dot > 0) {
          pLat = -pLat;
          pLng = -pLng;
        }
        bend = math.max(bend, 0.0016);
        break;
      }
    }

    final LatLng control = LatLng(
      mid.latitude + pLat * bend,
      mid.longitude + pLng * bend,
    );

    final List<LatLng> curve = <LatLng>[];
    const int steps = 16;
    for (int i = 0; i <= steps; i++) {
      final double t = i / steps;
      final double inv = 1 - t;
      final double lat = inv * inv * origin.latitude +
          2 * inv * t * control.latitude +
          t * t * destination.latitude;
      final double lng = inv * inv * origin.longitude +
          2 * inv * t * control.longitude +
          t * t * destination.longitude;
      curve.add(LatLng(lat, lng));
    }
    return curve;
  }

  static double _polylineLengthMeters(List<LatLng> points) {
    double sum = 0;
    for (int i = 1; i < points.length; i++) {
      sum += _distance.as(LengthUnit.Meter, points[i - 1], points[i]);
    }
    return sum;
  }

  static int _countHazardsNearPolyline(
    List<LatLng> points,
    List<RoadHazardReport> hazards, {
    required double thresholdMeters,
  }) {
    int count = 0;
    for (final RoadHazardReport h in hazards) {
      for (final LatLng pt in points) {
        if (_distance.as(LengthUnit.Meter, pt, h.point) <= thresholdMeters) {
          count++;
          break;
        }
      }
    }
    return count;
  }
}

