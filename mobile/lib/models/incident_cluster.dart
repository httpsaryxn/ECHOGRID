/// Deduplicated PostGIS Incident Cluster / Rescue Mission model.
/// Mirrors backend/schemas.py IncidentCluster per Section 5.
class IncidentCluster {
  const IncidentCluster({
    required this.id,
    this.buildingId,
    this.buildingName,
    required this.lat,
    required this.lng,
    this.floor = 0,
    required this.requestType,
    this.totalHeadcount = 1,
    this.remainingHeadcount = 1,
    this.vulnerabilities = const <String>[],
    this.suppliesNeeded = const <String>[],
    this.reportCount = 1,
    this.priorityScore = 50,
    this.status = 'open',
    this.claimedByTeam,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String? buildingId;
  final String? buildingName;
  final double lat;
  final double lng;
  final int floor;
  final String requestType;
  final int totalHeadcount;
  final int remainingHeadcount;
  final List<String> vulnerabilities;
  final List<String> suppliesNeeded;
  final int reportCount;
  final int priorityScore;
  final String status;
  final String? claimedByTeam;
  final DateTime createdAt;
  final DateTime updatedAt;

  int get evacuatedCount =>
      (totalHeadcount - remainingHeadcount).clamp(0, totalHeadcount);

  IncidentCluster copyWith({
    int? remainingHeadcount,
    String? status,
    String? claimedByTeam,
    DateTime? updatedAt,
  }) =>
      IncidentCluster(
        id: id,
        buildingId: buildingId,
        buildingName: buildingName,
        lat: lat,
        lng: lng,
        floor: floor,
        requestType: requestType,
        totalHeadcount: totalHeadcount,
        remainingHeadcount: remainingHeadcount ?? this.remainingHeadcount,
        vulnerabilities: vulnerabilities,
        suppliesNeeded: suppliesNeeded,
        reportCount: reportCount,
        priorityScore: priorityScore,
        status: status ?? this.status,
        claimedByTeam: claimedByTeam ?? this.claimedByTeam,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  factory IncidentCluster.fromJson(Map<String, dynamic> json) =>
      IncidentCluster(
        id: json['id'] as String,
        buildingId: json['building_id'] as String?,
        buildingName: json['building_name'] as String?,
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
        floor: (json['floor'] as num? ?? 0).toInt(),
        requestType: json['request_type'] as String,
        totalHeadcount: (json['total_headcount'] as num? ?? 1).toInt(),
        remainingHeadcount: (json['remaining_headcount'] as num? ?? 1).toInt(),
        vulnerabilities:
            (json['vulnerabilities'] as List<dynamic>? ?? <dynamic>[])
                .map((dynamic e) => e.toString())
                .toList(),
        suppliesNeeded:
            (json['supplies_needed'] as List<dynamic>? ?? <dynamic>[])
                .map((dynamic e) => e.toString())
                .toList(),
        reportCount: (json['report_count'] as num? ?? 1).toInt(),
        priorityScore: (json['priority_score'] as num? ?? 50).toInt(),
        status: (json['status'] as String?) ?? 'open',
        claimedByTeam: json['claimed_by_team'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'building_id': buildingId,
        'building_name': buildingName,
        'lat': lat,
        'lng': lng,
        'floor': floor,
        'request_type': requestType,
        'total_headcount': totalHeadcount,
        'remaining_headcount': remainingHeadcount,
        'vulnerabilities': vulnerabilities,
        'supplies_needed': suppliesNeeded,
        'report_count': reportCount,
        'priority_score': priorityScore,
        'status': status,
        'claimed_by_team': claimedByTeam,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };
}

