import 'package:flutter/foundation.dart';

import '../models/incident_cluster.dart';

/// Mock road hazard row for Milestone 1 Tactical Map UI.
class MockRoadHazard {
  const MockRoadHazard({
    required this.id,
    required this.title,
    required this.hazardType,
    required this.severity,
    required this.reportedAgo,
  });

  final String id;
  final String title;
  final String hazardType;
  final String severity;
  final String reportedAgo;
}

/// Manages seeded mock Rescuer assignments, claims, and supply tallies.
class RescuerProvider extends ChangeNotifier {
  static const String activeTeamName = 'NDRF Boat-04';

  String _activeFilter = 'All';

  final List<IncidentCluster> _clusters = <IncidentCluster>[
    IncidentCluster(
      id: 'c1b2a3d4-0001-4000-8000-000000000001',
      buildingId: 'KHG-SEC3-B14',
      buildingName: 'Sai Krupa CHS',
      lat: 19.0473,
      lng: 73.0699,
      floor: 2,
      requestType: 'evacuation',
      totalHeadcount: 6,
      remainingHeadcount: 6,
      vulnerabilities: const <String>['elderly', 'wheelchair'],
      suppliesNeeded: const <String>['water', 'insulin'],
      reportCount: 4,
      priorityScore: 94,
      status: 'open',
      createdAt: DateTime.now().subtract(const Duration(minutes: 18)),
      updatedAt: DateTime.now().subtract(const Duration(minutes: 3)),
    ),
    IncidentCluster(
      id: 'c1b2a3d4-0002-4000-8000-000000000002',
      buildingId: 'KHG-SEC3-B09',
      buildingName: 'Harbor View Residency',
      lat: 19.0491,
      lng: 73.0712,
      floor: 1,
      requestType: 'medical',
      totalHeadcount: 2,
      remainingHeadcount: 2,
      vulnerabilities: const <String>['pregnant'],
      suppliesNeeded: const <String>['meds'],
      reportCount: 2,
      priorityScore: 88,
      status: 'claimed',
      claimedByTeam: activeTeamName,
      createdAt: DateTime.now().subtract(const Duration(minutes: 27)),
      updatedAt: DateTime.now().subtract(const Duration(minutes: 6)),
    ),
    IncidentCluster(
      id: 'c1b2a3d4-0003-4000-8000-000000000003',
      buildingId: 'KHG-SEC4-B21',
      buildingName: 'Palm Grove Tower B',
      lat: 19.0458,
      lng: 73.0681,
      floor: 3,
      requestType: 'supplies',
      totalHeadcount: 9,
      remainingHeadcount: 5,
      vulnerabilities: const <String>['infant'],
      suppliesNeeded: const <String>['water', 'food'],
      reportCount: 5,
      priorityScore: 72,
      status: 'partial',
      claimedByTeam: 'Fire Unit-02',
      createdAt: DateTime.now().subtract(const Duration(minutes: 42)),
      updatedAt: DateTime.now().subtract(const Duration(minutes: 9)),
    ),
  ];

  final List<MockRoadHazard> _hazards = const <MockRoadHazard>[
    MockRoadHazard(
      id: 'h-1',
      title: 'Sector 3 Main Circle',
      hazardType: 'flooded_road',
      severity: 'impassable',
      reportedAgo: '4m ago',
    ),
    MockRoadHazard(
      id: 'h-2',
      title: 'Station Road Underpass',
      hazardType: 'live_wire',
      severity: 'impassable',
      reportedAgo: '11m ago',
    ),
    MockRoadHazard(
      id: 'h-3',
      title: 'Sai Krupa East Lane',
      hazardType: 'fallen_tree',
      severity: 'knee_deep',
      reportedAgo: '16m ago',
    ),
  ];

  String get activeFilter => _activeFilter;
  List<IncidentCluster> get allClusters =>
      List<IncidentCluster>.unmodifiable(_clusters);
  List<MockRoadHazard> get hazards => _hazards;

  List<IncidentCluster> get filteredClusters {
    if (_activeFilter == 'All') return allClusters;
    final String normalized = _activeFilter.toLowerCase();
    return _clusters
        .where((IncidentCluster c) =>
            c.requestType == normalized || c.status == normalized)
        .toList();
  }

  void setFilter(String filter) {
    _activeFilter = filter;
    notifyListeners();
  }

  void claimCluster(String id) {
    final int idx = _clusters.indexWhere((IncidentCluster c) => c.id == id);
    if (idx == -1) return;
    _clusters[idx] = _clusters[idx].copyWith(
      status: 'claimed',
      claimedByTeam: activeTeamName,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
  }

  void evacuateOne(String id) {
    final int idx = _clusters.indexWhere((IncidentCluster c) => c.id == id);
    if (idx == -1) return;
    final IncidentCluster current = _clusters[idx];
    if (current.remainingHeadcount <= 0) return;
    final int nextRemaining = current.remainingHeadcount - 1;
    _clusters[idx] = current.copyWith(
      remainingHeadcount: nextRemaining,
      status: nextRemaining == 0 ? 'resolved' : 'partial',
      updatedAt: DateTime.now(),
    );
    notifyListeners();
  }

  void markResolved(String id) {
    final int idx = _clusters.indexWhere((IncidentCluster c) => c.id == id);
    if (idx == -1) return;
    _clusters[idx] = _clusters[idx].copyWith(
      remainingHeadcount: 0,
      status: 'resolved',
      updatedAt: DateTime.now(),
    );
    notifyListeners();
  }

  int get openCount =>
      _clusters.where((IncidentCluster c) => c.status == 'open').length;
  int get claimedCount =>
      _clusters.where((IncidentCluster c) => c.status == 'claimed').length;
  int get totalRemainingPeople => _clusters.fold<int>(
      0, (int sum, IncidentCluster c) => sum + c.remainingHeadcount);
}

