/// Compact SOS Packet model (Offline Mesh + API).
/// Mirrors backend/schemas.py SosPacket per Section 4B.
class SosPacket {
  const SosPacket({
    required this.sosId,
    this.buildingId,
    required this.lat,
    required this.lng,
    this.floor = 0,
    this.headcount = 1,
    this.requestType = 'evacuation',
    this.supplies = const <String>[],
    this.vulnerabilities = const <String>[],
    this.batteryPct = 100,
    this.isLastGasp = false,
    this.hopCount = 0,
    this.source = 'app',
    this.rawText,
    required this.createdAt,
  });

  final String sosId;
  final String? buildingId;
  final double lat;
  final double lng;
  final int floor;
  final int headcount;
  final String requestType;
  final List<String> supplies;
  final List<String> vulnerabilities;
  final int batteryPct;
  final bool isLastGasp;
  final int hopCount;
  final String source;
  final String? rawText;
  final DateTime createdAt;

  /// Compressed <= 70 char 2G SMS fallback format per Section 4B.
  String toSmsString() {
    final String typeCode = switch (requestType) {
      'medical' => 'MED',
      'supplies' => 'SUP',
      _ => supplies.isNotEmpty ? 'EVAC,MED' : 'EVAC',
    };
    final String bId = buildingId ?? 'UNK';
    return 'EG|${lat.toStringAsFixed(4)},${lng.toStringAsFixed(4)}|F$floor|${headcount}P|$typeCode|$bId';
  }

  factory SosPacket.fromJson(Map<String, dynamic> json) => SosPacket(
        sosId: json['sos_id'] as String,
        buildingId: json['building_id'] as String?,
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
        floor: (json['floor'] as num? ?? 0).toInt(),
        headcount: (json['headcount'] as num? ?? 1).toInt(),
        requestType: (json['request_type'] as String?) ?? 'evacuation',
        supplies: (json['supplies'] as List<dynamic>? ?? <dynamic>[])
            .map((dynamic e) => e.toString())
            .toList(),
        vulnerabilities:
            (json['vulnerabilities'] as List<dynamic>? ?? <dynamic>[])
                .map((dynamic e) => e.toString())
                .toList(),
        batteryPct: (json['battery_pct'] as num? ?? 100).toInt(),
        isLastGasp: (json['is_last_gasp'] as bool?) ?? false,
        hopCount: (json['hop_count'] as num? ?? 0).toInt(),
        source: (json['source'] as String?) ?? 'app',
        rawText: json['raw_text'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'sos_id': sosId,
        'building_id': buildingId,
        'lat': lat,
        'lng': lng,
        'floor': floor,
        'headcount': headcount,
        'request_type': requestType,
        'supplies': supplies,
        'vulnerabilities': vulnerabilities,
        'battery_pct': batteryPct,
        'is_last_gasp': isLastGasp,
        'hop_count': hopCount,
        'source': source,
        if (rawText != null) 'raw_text': rawText,
        'created_at': createdAt.toUtc().toIso8601String(),
      };
}

