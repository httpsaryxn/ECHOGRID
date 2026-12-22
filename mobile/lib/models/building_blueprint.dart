/// Building Blueprint model (<= 3 KB JSON).
/// Mirrors backend/schemas.py BuildingBlueprint per Section 4A.
class Footprint {
  const Footprint({required this.widthFt, required this.depthFt});

  final double widthFt;
  final double depthFt;

  factory Footprint.fromJson(Map<String, dynamic> json) => Footprint(
        widthFt: (json['width_ft'] as num).toDouble(),
        depthFt: (json['depth_ft'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'width_ft': widthFt,
        'depth_ft': depthFt,
      };
}

class Entrance {
  const Entrance({
    required this.id,
    required this.label,
    required this.side,
    required this.floor,
    required this.elevationFt,
    required this.type,
    required this.status,
  });

  final String id;
  final String label;
  final String side;
  final int floor;
  final double elevationFt;
  final String type;
  final String status;

  factory Entrance.fromJson(Map<String, dynamic> json) => Entrance(
        id: json['id'] as String,
        label: json['label'] as String,
        side: json['side'] as String,
        floor: (json['floor'] as num).toInt(),
        elevationFt: (json['elevation_ft'] as num).toDouble(),
        type: (json['type'] as String?) ?? 'door',
        status: (json['status'] as String?) ?? 'open',
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'label': label,
        'side': side,
        'floor': floor,
        'elevation_ft': elevationFt,
        'type': type,
        'status': status,
      };
}

class StairPosition {
  const StairPosition({required this.xNorm, required this.yNorm});

  final double xNorm;
  final double yNorm;

  factory StairPosition.fromJson(Map<String, dynamic> json) => StairPosition(
        xNorm: (json['x_norm'] as num).toDouble(),
        yNorm: (json['y_norm'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'x_norm': xNorm,
        'y_norm': yNorm,
      };
}

class BuildingHazard {
  const BuildingHazard({
    required this.label,
    required this.floor,
    required this.side,
  });

  final String label;
  final int floor;
  final String side;

  factory BuildingHazard.fromJson(Map<String, dynamic> json) => BuildingHazard(
        label: json['label'] as String,
        floor: (json['floor'] as num).toInt(),
        side: json['side'] as String,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'label': label,
        'floor': floor,
        'side': side,
      };
}

class VulnerableUnit {
  const VulnerableUnit({
    required this.unit,
    required this.floor,
    required this.side,
    required this.needs,
    required this.count,
  });

  final String unit;
  final int floor;
  final String side;
  final List<String> needs;
  final int count;

  factory VulnerableUnit.fromJson(Map<String, dynamic> json) => VulnerableUnit(
        unit: json['unit'] as String,
        floor: (json['floor'] as num).toInt(),
        side: json['side'] as String,
        needs: (json['needs'] as List<dynamic>? ?? <dynamic>[])
            .map((dynamic e) => e.toString())
            .toList(),
        count: (json['count'] as num).toInt(),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'unit': unit,
        'floor': floor,
        'side': side,
        'needs': needs,
        'count': count,
      };
}

class BuildingBlueprint {
  const BuildingBlueprint({
    required this.buildingId,
    required this.name,
    required this.lat,
    required this.lng,
    required this.floors,
    required this.floorHeightFt,
    required this.footprint,
    required this.entrances,
    required this.stairs,
    required this.hazards,
    required this.vulnerableUnits,
  });

  final String buildingId;
  final String name;
  final double lat;
  final double lng;
  final int floors;
  final double floorHeightFt;
  final Footprint footprint;
  final List<Entrance> entrances;
  final List<StairPosition> stairs;
  final List<BuildingHazard> hazards;
  final List<VulnerableUnit> vulnerableUnits;

  factory BuildingBlueprint.fromJson(Map<String, dynamic> json) =>
      BuildingBlueprint(
        buildingId: json['building_id'] as String,
        name: json['name'] as String,
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
        floors: (json['floors'] as num).toInt(),
        floorHeightFt: (json['floor_height_ft'] as num? ?? 10).toDouble(),
        footprint: Footprint.fromJson(json['footprint'] as Map<String, dynamic>),
        entrances: (json['entrances'] as List<dynamic>? ?? <dynamic>[])
            .map((dynamic e) => Entrance.fromJson(e as Map<String, dynamic>))
            .toList(),
        stairs: (json['stairs'] as List<dynamic>? ?? <dynamic>[])
            .map((dynamic e) =>
                StairPosition.fromJson(e as Map<String, dynamic>))
            .toList(),
        hazards: (json['hazards'] as List<dynamic>? ?? <dynamic>[])
            .map((dynamic e) =>
                BuildingHazard.fromJson(e as Map<String, dynamic>))
            .toList(),
        vulnerableUnits:
            (json['vulnerable_units'] as List<dynamic>? ?? <dynamic>[])
                .map((dynamic e) =>
                    VulnerableUnit.fromJson(e as Map<String, dynamic>))
                .toList(),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'building_id': buildingId,
        'name': name,
        'lat': lat,
        'lng': lng,
        'floors': floors,
        'floor_height_ft': floorHeightFt,
        'footprint': footprint.toJson(),
        'entrances': entrances.map((Entrance e) => e.toJson()).toList(),
        'stairs': stairs.map((StairPosition e) => e.toJson()).toList(),
        'hazards': hazards.map((BuildingHazard e) => e.toJson()).toList(),
        'vulnerable_units':
            vulnerableUnits.map((VulnerableUnit e) => e.toJson()).toList(),
      };
}

