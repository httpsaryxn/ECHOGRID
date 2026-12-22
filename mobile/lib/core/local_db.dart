import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/building_blueprint.dart';
import '../models/family_profile.dart';
import 'constants.dart';

/// Offline-first SQLite database helper.
/// Boot never blocks on network calls: local vault is seeded on first create.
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
      version: 1,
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
    );

    return _db!;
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
}

