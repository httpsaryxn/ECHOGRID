import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/building_blueprint.dart';
import '../models/family_profile.dart';
import '../models/map_models.dart';
import 'constants.dart';

/// Offline-first SQLite database helper.
/// Boot never blocks on network calls: local vault & sample hazards are seeded locally.
class LocalDb {
  LocalDb._();

  static final LocalDb instance = LocalDb._();
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final String dbDir = await getDatabasesPath();
    final String dbPath = p.join(dbDir, 'echogrid.db');

    _db = await openDatabase(
      dbPath,
      version: 3,
      onCreate: (Database db, int version) async {
        await db.execute('''
          CREATE TABLE family_profile (
            id INTEGER PRIMARY KEY,
            building_id TEXT NOT NULL,
            unit TEXT NOT NULL DEFAULT '',
            headcount INTEGER NOT NULL DEFAULT 1,
            floor INTEGER NOT NULL DEFAULT 0,
            blood_group TEXT NOT NULL DEFAULT 'Unknown',
            critical_meds TEXT NOT NULL DEFAULT '',
            vulnerabilities TEXT NOT NULL DEFAULT '[]',
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE building_blueprints (
            building_id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            blueprint_json TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE sos_outbox (
            sos_id TEXT PRIMARY KEY,
            payload_json TEXT NOT NULL,
            synced INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL
          )
        ''');

        await _createAndSeedHazardsTable(db);
        await _createUserSessionCacheTable(db);

        // Seed default building offline out of the box (KHG-SEC3-B14).
        await db.insert(
          'building_blueprints',
          <String, dynamic>{
            'building_id': AppConstants.defaultBuildingId,
            'name': AppConstants.defaultBuildingName,
            'blueprint_json': jsonEncode(AppConstants.seededBuildingJson),
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );

        // Seed an initial household profile matching KHG-SEC3-B14 unit 204.
        await db.insert(
          'family_profile',
          const FamilyProfile(
            buildingId: AppConstants.defaultBuildingId,
            unit: '204',
            headcount: 4,
            floor: 2,
            bloodGroup: 'O+',
            criticalMeds: 'Insulin',
            vulnerabilities: <String>['Elderly', 'Wheelchair'],
          ).toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      },
      onUpgrade: (Database db, int oldVersion, int newVersion) async {
        if (oldVersion < 2) {
          await _createAndSeedHazardsTable(db);
        }
        if (oldVersion < 3) {
          await _createUserSessionCacheTable(db);
        }
      },
    );

    return _db!;
  }

  static Future<void> _createUserSessionCacheTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS user_session_cache (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        role TEXT NOT NULL DEFAULT 'citizen' CHECK (role IN ('citizen', 'rescuer')),
        updated_at TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _createAndSeedHazardsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS road_hazards (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        lat REAL NOT NULL,
        lng REAL NOT NULL,
        hazard_type TEXT NOT NULL,
        severity TEXT NOT NULL DEFAULT 'impassable',
        note TEXT NOT NULL DEFAULT '',
        reported_at TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        is_user_contributed INTEGER NOT NULL DEFAULT 0
      )
    ''');

    final DateTime now = DateTime.now().toUtc();
    final List<RoadHazardReport> seeded = <RoadHazardReport>[
      RoadHazardReport(
        id: 'hz-sec3-circle',
        title: 'Sector 3 Main Circle',
        lat: 19.0484,
        lng: 73.0686,
        hazardType: 'flooded_road',
        severity: 'impassable',
        note: 'Waist-deep waterlogging near bus stop; avoid vehicles.',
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
        note: 'Snapped overhead line near wet drainage grate.',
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
        note: 'Partial branch blockage; passable on foot with caution.',
        reportedAt: now.subtract(const Duration(minutes: 16)),
        synced: true,
      ),
      RoadHazardReport(
        id: 'hz-nullah-bridge',
        title: 'Kharghar Creek Service Rd',
        lat: 19.0496,
        lng: 73.0672,
        hazardType: 'dead_end',
        severity: 'impassable',
        note: 'Barricaded by municipal crew due to tidal backflow.',
        reportedAt: now.subtract(const Duration(minutes: 24)),
        synced: true,
      ),
    ];

    for (final RoadHazardReport report in seeded) {
      await db.insert(
        'road_hazards',
        report.toDbMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  Future<FamilyProfile> loadFamilyProfile() async {
    final Database db = await database;
    final List<Map<String, dynamic>> rows = await db.query(
      'family_profile',
      where: 'id = ?',
      whereArgs: <Object>[1],
      limit: 1,
    );
    if (rows.isEmpty) {
      return const FamilyProfile(buildingId: AppConstants.defaultBuildingId);
    }
    return FamilyProfile.fromDbMap(rows.first);
  }

  Future<void> saveFamilyProfile(FamilyProfile profile) async {
    final Database db = await database;
    await db.insert(
      'family_profile',
      profile.copyWith(updatedAt: DateTime.now()).toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<BuildingBlueprint> loadDefaultBlueprint() async {
    final Database db = await database;
    final List<Map<String, dynamic>> rows = await db.query(
      'building_blueprints',
      where: 'building_id = ?',
      whereArgs: <Object>[AppConstants.defaultBuildingId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return BuildingBlueprint.fromJson(AppConstants.seededBuildingJson);
    }
    final Map<String, dynamic> decoded =
        jsonDecode(rows.first['blueprint_json'] as String)
            as Map<String, dynamic>;
    return BuildingBlueprint.fromJson(decoded);
  }

  Future<List<RoadHazardReport>> loadRoadHazards() async {
    final Database db = await database;
    final List<Map<String, dynamic>> rows = await db.query(
      'road_hazards',
      orderBy: 'reported_at DESC',
    );
    return rows.map(RoadHazardReport.fromDbMap).toList();
  }

  Future<void> insertRoadHazard(RoadHazardReport report) async {
    final Database db = await database;
    await db.insert(
      'road_hazards',
      report.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteRoadHazard(String id) async {
    final Database db = await database;
    await db.delete('road_hazards', where: 'id = ?', whereArgs: <Object>[id]);
  }

  Future<UserRole> loadCachedUserRole() async {
    final Database db = await database;
    final List<Map<String, dynamic>> rows = await db.query(
      'user_session_cache',
      columns: <String>['role'],
      where: 'id = ?',
      whereArgs: <Object>[1],
      limit: 1,
    );
    if (rows.isEmpty) return UserRole.citizen;
    return rows.first['role'] == UserRole.rescuer.name
        ? UserRole.rescuer
        : UserRole.citizen;
  }

  Future<void> saveCachedUserRole(UserRole role) async {
    final Database db = await database;
    await db.insert(
      'user_session_cache',
      <String, dynamic>{
        'id': 1,
        'role': role.name,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
