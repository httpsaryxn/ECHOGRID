import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../core/local_db.dart';
import '../models/building_blueprint.dart';
import '../models/family_profile.dart';

/// 3-step SOS delivery tracker states (UI-only mock progression in Milestone 1).
enum SosDeliveryStep { idle, queuedLocal, meshRelayed, controlConfirmed }

/// Manages Citizen offline profile (SQLite) and Disaster console UI state.
class CitizenProvider extends ChangeNotifier {
  CitizenProvider() {
    _hydrateFromLocalDb();
  }

  FamilyProfile _profile = const FamilyProfile(
    buildingId: AppConstants.defaultBuildingId,
    unit: '204',
    headcount: 4,
    floor: 2,
    bloodGroup: 'O+',
    criticalMeds: 'Insulin',
    vulnerabilities: <String>['Elderly', 'Wheelchair'],
  );
  BuildingBlueprint _blueprint =
      BuildingBlueprint.fromJson(AppConstants.seededBuildingJson);

  bool _isLoading = true;
  bool _isSaving = false;
  String? _dbError;

  // Disaster console state
  int _quickFloor = 2;
  int _quickHeadcount = 4;
  SosDeliveryStep _deliveryStep = SosDeliveryStep.idle;
  bool _markedSafe = false;
  final Set<String> _requestedSupplies = <String>{};
  DateTime? _lastSosAt;

  FamilyProfile get profile => _profile;
  BuildingBlueprint get blueprint => _blueprint;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get dbError => _dbError;

  int get quickFloor => _quickFloor;
  int get quickHeadcount => _quickHeadcount;
  SosDeliveryStep get deliveryStep => _deliveryStep;
  bool get markedSafe => _markedSafe;
  Set<String> get requestedSupplies => Set<String>.unmodifiable(_requestedSupplies);
  DateTime? get lastSosAt => _lastSosAt;

  Future<void> _hydrateFromLocalDb() async {
    try {
      final FamilyProfile loaded = await LocalDb.instance.loadFamilyProfile();
      final BuildingBlueprint bp = await LocalDb.instance.loadDefaultBlueprint();
      _profile = loaded;
      _blueprint = bp;
      _quickFloor = loaded.floor;
      _quickHeadcount = loaded.headcount;
      _dbError = null;
    } catch (e) {
      // Never block app boot if SQLite fails (e.g., widget test host).
      _dbError = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveFamilyProfile(FamilyProfile updated) async {
    _isSaving = true;
    notifyListeners();
    try {
      await LocalDb.instance.saveFamilyProfile(updated);
      _profile = updated.copyWith(updatedAt: DateTime.now());
      _quickFloor = updated.floor;
      _quickHeadcount = updated.headcount;
      _dbError = null;
      return true;
    } catch (e) {
      _dbError = e.toString();
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void setQuickFloor(int floor) {
    _quickFloor = floor.clamp(0, 12);
    notifyListeners();
  }

  void setQuickHeadcount(int count) {
    _quickHeadcount = count.clamp(1, 20);
    notifyListeners();
  }

  /// Milestone 1 UI-only SOS trigger (no mesh/API transmission yet).
  void triggerLocalSosPreview() {
    _markedSafe = false;
    _lastSosAt = DateTime.now();
    _deliveryStep = SosDeliveryStep.queuedLocal;
    notifyListeners();
  }

  void advanceDeliveryStepPreview() {
    _deliveryStep = switch (_deliveryStep) {
      SosDeliveryStep.idle => SosDeliveryStep.queuedLocal,
      SosDeliveryStep.queuedLocal => SosDeliveryStep.meshRelayed,
      SosDeliveryStep.meshRelayed => SosDeliveryStep.controlConfirmed,
      SosDeliveryStep.controlConfirmed => SosDeliveryStep.controlConfirmed,
    };
    notifyListeners();
  }

  void markSafe() {
    _markedSafe = true;
    _deliveryStep = SosDeliveryStep.idle;
    notifyListeners();
  }

  void toggleSupplyNeed(String item) {
    if (_requestedSupplies.contains(item)) {
      _requestedSupplies.remove(item);
    } else {
      _requestedSupplies.add(item);
    }
    notifyListeners();
  }
}

