import 'dart:convert';

/// Local household profile persisted in SQLite.
/// Mirrors backend/schemas.py FamilyProfile.
class FamilyProfile {
  const FamilyProfile({
    this.buildingId = 'KHG-SEC3-B14',
    this.unit = '',
    this.headcount = 1,
    this.floor = 0,
    this.bloodGroup = 'Unknown',
    this.criticalMeds = '',
    this.vulnerabilities = const <String>[],
    this.updatedAt,
  });

  final String buildingId;
  final String unit;
  final int headcount;
  final int floor;
  final String bloodGroup;
  final String criticalMeds;
  final List<String> vulnerabilities;
  final DateTime? updatedAt;

  FamilyProfile copyWith({
    String? buildingId,
    String? unit,
    int? headcount,
    int? floor,
    String? bloodGroup,
    String? criticalMeds,
    List<String>? vulnerabilities,
    DateTime? updatedAt,
  }) =>
      FamilyProfile(
        buildingId: buildingId ?? this.buildingId,
        unit: unit ?? this.unit,
        headcount: headcount ?? this.headcount,
        floor: floor ?? this.floor,
        bloodGroup: bloodGroup ?? this.bloodGroup,
        criticalMeds: criticalMeds ?? this.criticalMeds,
        vulnerabilities: vulnerabilities ?? this.vulnerabilities,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  factory FamilyProfile.fromJson(Map<String, dynamic> json) => FamilyProfile(
        buildingId: (json['building_id'] as String?) ?? 'KHG-SEC3-B14',
        unit: (json['unit'] as String?) ?? '',
        headcount: (json['headcount'] as num? ?? 1).toInt(),
        floor: (json['floor'] as num? ?? 0).toInt(),
        bloodGroup: (json['blood_group'] as String?) ?? 'Unknown',
        criticalMeds: (json['critical_meds'] as String?) ?? '',
        vulnerabilities:
            (json['vulnerabilities'] as List<dynamic>? ?? <dynamic>[])
                .map((dynamic e) => e.toString())
                .toList(),
        updatedAt: json['updated_at'] != null
            ? DateTime.tryParse(json['updated_at'] as String)
            : null,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'building_id': buildingId,
        'unit': unit,
        'headcount': headcount,
        'floor': floor,
        'blood_group': bloodGroup,
        'critical_meds': criticalMeds,
        'vulnerabilities': vulnerabilities,
        'updated_at': updatedAt?.toUtc().toIso8601String(),
      };

  factory FamilyProfile.fromDbMap(Map<String, dynamic> row) {
    final String rawVuln = (row['vulnerabilities'] as String?) ?? '[]';
    final List<String> parsedVuln = (jsonDecode(rawVuln) as List<dynamic>)
        .map((dynamic e) => e.toString())
        .toList();
    return FamilyProfile(
      buildingId: (row['building_id'] as String?) ?? 'KHG-SEC3-B14',
      unit: (row['unit'] as String?) ?? '',
      headcount: (row['headcount'] as int?) ?? 1,
      floor: (row['floor'] as int?) ?? 0,
      bloodGroup: (row['blood_group'] as String?) ?? 'Unknown',
      criticalMeds: (row['critical_meds'] as String?) ?? '',
      vulnerabilities: parsedVuln,
      updatedAt: row['updated_at'] != null
          ? DateTime.tryParse(row['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toDbMap() => <String, dynamic>{
        'id': 1,
        'building_id': buildingId,
        'unit': unit,
        'headcount': headcount,
        'floor': floor,
        'blood_group': bloodGroup,
        'critical_meds': criticalMeds,
        'vulnerabilities': jsonEncode(vulnerabilities),
        'updated_at': (updatedAt ?? DateTime.now()).toUtc().toIso8601String(),
      };
}

