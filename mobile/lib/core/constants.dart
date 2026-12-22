import 'package:flutter/material.dart';

/// Shared enums, constants, weather presets, and seeded offline blueprint for EchoGrid.
enum AppMode { calm, storm, disaster }

enum UserRole { citizen, rescuer }

enum WeatherCondition { sunny, cloudy, rain, thunderstorm, hurricane }

class WeatherPreset {
  const WeatherPreset({
    required this.condition,
    required this.label,
    required this.shortLabel,
    required this.tempC,
    required this.humidityPct,
    required this.uvIndex,
    required this.cloudPct,
    required this.windKmh,
    required this.rainMmHr,
    required this.riskScore,
    required this.riskLabel,
    required this.advisory,
    required this.highTideLabel,
    required this.icon,
    required this.accentColor,
    required this.glowColor,
    required this.panelTint,
    required this.isLightHero,
    required this.isSevere,
    required this.hourlyIntensity,
    required this.peakLabel,
  });

  final WeatherCondition condition;
  final String label;
  final String shortLabel;
  final int tempC;
  final int humidityPct;
  final int uvIndex;
  final int cloudPct;
  final int windKmh;
  final double rainMmHr;
  final int riskScore;
  final String riskLabel;
  final String advisory;
  final String highTideLabel;
  final IconData icon;
  final Color accentColor;
  final Color glowColor;
  final Color panelTint;
  final bool isLightHero;
  final bool isSevere;
  final List<double> hourlyIntensity;
  final String peakLabel;
}

class EmergencyContact {
  const EmergencyContact({
    required this.label,
    required this.number,
    required this.subtitle,
  });

  final String label;
  final String number;
  final String subtitle;
}

class AppConstants {
  const AppConstants._();

  static const String appName = 'EchoGrid';
  static const String defaultBuildingId = 'KHG-SEC3-B14';
  static const String defaultBuildingName = 'Sai Krupa CHS';
  static const String defaultWardLabel = 'Kharghar';
  static const String defaultSubLabel = 'Sector 3, Navi Mumbai';
  static const int lowPowerThresholdPct = 15;
  static const int lastGaspThresholdPct = 5;

  static const List<WeatherPreset> weatherPresets = <WeatherPreset>[
    WeatherPreset(
      condition: WeatherCondition.sunny,
      label: 'Clear & Sunny',
      shortLabel: 'Sunny',
      tempC: 29,
      humidityPct: 48,
      uvIndex: 7,
      cloudPct: 12,
      windKmh: 9,
      rainMmHr: 0.0,
      riskScore: 14,
      riskLabel: 'LOW RISK',
      advisory: 'Clear skies across Kharghar. Offline vault ready for monsoon.',
      highTideLabel: '1.8m · 16:40',
      icon: Icons.wb_sunny_outlined,
      accentColor: Color(0xFF34D399),
      glowColor: Color(0xFF10B981),
      panelTint: Color(0xFF0A1D2B),
      isLightHero: false,
      isSevere: false,
      hourlyIntensity: <double>[0.12, 0.14, 0.18, 0.16, 0.10, 0.08],
      peakLabel: '1.8m',
    ),
    WeatherPreset(
      condition: WeatherCondition.cloudy,
      label: 'Overcast Dusk',
      shortLabel: 'Cloudy',
      tempC: 26,
      humidityPct: 68,
      uvIndex: 2,
      cloudPct: 88,
      windKmh: 18,
      rainMmHr: 1.4,
      riskScore: 34,
      riskLabel: 'WATCH',
      advisory: 'Dense amber cloud cover building from the Arabian Sea.',
      highTideLabel: '2.2m · 17:10',
      icon: Icons.cloud_outlined,
      accentColor: Color(0xFFF59E0B),
      glowColor: Color(0xFFD97706),
      panelTint: Color(0xFF281208),
      isLightHero: false,
      isSevere: false,
      hourlyIntensity: <double>[0.22, 0.30, 0.42, 0.38, 0.31, 0.26],
      peakLabel: '42%',
    ),
    WeatherPreset(
      condition: WeatherCondition.rain,
      label: 'Monsoon Rain',
      shortLabel: 'Rain',
      tempC: 23,
      humidityPct: 91,
      uvIndex: 0,
      cloudPct: 100,
      windKmh: 28,
      rainMmHr: 18.6,
      riskScore: 62,
      riskLabel: 'ELEVATED',
      advisory: 'Steady rainfall across Sector 3. Low-lying lanes pooling.',
      highTideLabel: '3.1m · 17:45',
      icon: Icons.grain_rounded,
      accentColor: Color(0xFF60A5FA),
      glowColor: Color(0xFF3B82F6),
      panelTint: Color(0xFF0A1626),
      isLightHero: false,
      isSevere: true,
      hourlyIntensity: <double>[0.36, 0.55, 0.68, 0.62, 0.58, 0.45],
      peakLabel: '19mm',
    ),
    WeatherPreset(
      condition: WeatherCondition.thunderstorm,
      label: 'Severe Storm',
      shortLabel: 'Storm',
      tempC: 22,
      humidityPct: 96,
      uvIndex: 0,
      cloudPct: 100,
      windKmh: 52,
      rainMmHr: 42.0,
      riskScore: 84,
      riskLabel: 'HIGH ALERT',
      advisory: 'Red rainfall warning active. Power loss likely within 30 mins.',
      highTideLabel: '3.9m · 18:05',
      icon: Icons.thunderstorm_outlined,
      accentColor: Color(0xFFEF4444),
      glowColor: Color(0xFFB91C1C),
      panelTint: Color(0xFF1F0C0C),
      isLightHero: false,
      isSevere: true,
      hourlyIntensity: <double>[0.48, 0.72, 0.92, 0.86, 0.78, 0.64],
      peakLabel: '42mm',
    ),
    WeatherPreset(
      condition: WeatherCondition.hurricane,
      label: 'Cyclone Alert',
      shortLabel: 'Cyclone',
      tempC: 20,
      humidityPct: 99,
      uvIndex: 0,
      cloudPct: 100,
      windKmh: 118,
      rainMmHr: 78.5,
      riskScore: 96,
      riskLabel: 'CRITICAL',
      advisory: 'Extreme cyclonic squall. Shelter above floor 1 and conserve battery.',
      highTideLabel: '4.6m · NOW',
      icon: Icons.cyclone_rounded,
      accentColor: Color(0xFFFF2D2D),
      glowColor: Color(0xFF7C3AED),
      panelTint: Color(0xFF170B22),
      isLightHero: false,
      isSevere: true,
      hourlyIntensity: <double>[0.62, 0.84, 0.98, 0.94, 0.88, 0.79],
      peakLabel: '78mm',
    ),
  ];

  static WeatherPreset presetFor(WeatherCondition condition) {
    return weatherPresets.firstWhere(
      (WeatherPreset p) => p.condition == condition,
      orElse: () => weatherPresets.first,
    );
  }

  static const List<String> vulnerabilityOptions = <String>[
    'Elderly',
    'Wheelchair',
    'Pregnant',
    'Infant',
  ];

  static const List<String> bloodGroups = <String>[
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
    'Unknown',
  ];

  static const List<String> supplyOptions = <String>[
    'Water',
    'Food',
    'Meds',
  ];

  static const List<EmergencyContact> emergencyContacts = <EmergencyContact>[
    EmergencyContact(label: 'National', number: '112', subtitle: 'All Emergencies'),
    EmergencyContact(label: 'NDRF', number: '1078', subtitle: 'Disaster Control'),
    EmergencyContact(label: 'Ambulance', number: '108', subtitle: 'Medical'),
    EmergencyContact(label: 'Fire', number: '101', subtitle: 'Fire & Rescue'),
  ];

  /// Exact seeded building blueprint JSON from instructions.md Section 4A.
  static const Map<String, dynamic> seededBuildingJson = <String, dynamic>{
    'building_id': 'KHG-SEC3-B14',
    'name': 'Sai Krupa CHS',
    'lat': 19.0473,
    'lng': 73.0699,
    'floors': 4,
    'floor_height_ft': 10,
    'footprint': <String, dynamic>{'width_ft': 60, 'depth_ft': 40},
    'entrances': <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 'main_gate',
        'label': 'Main Gate',
        'side': 'front',
        'floor': 0,
        'elevation_ft': 1.5,
        'type': 'door',
        'status': 'open',
      },
      <String, dynamic>{
        'id': 'rear_stair',
        'label': 'Rear Balcony Stair',
        'side': 'back',
        'floor': 1,
        'elevation_ft': 11.0,
        'type': 'balcony_stair',
        'status': 'open',
      },
    ],
    'stairs': <Map<String, dynamic>>[
      <String, dynamic>{'x_norm': 0.5, 'y_norm': 0.8},
    ],
    'hazards': <Map<String, dynamic>>[
      <String, dynamic>{
        'label': 'Electrical Meter Room',
        'floor': 0,
        'side': 'left',
      },
    ],
    'vulnerable_units': <Map<String, dynamic>>[
      <String, dynamic>{
        'unit': '204',
        'floor': 2,
        'side': 'front',
        'needs': <String>['elderly', 'wheelchair'],
        'count': 2,
      },
    ],
  };
}
