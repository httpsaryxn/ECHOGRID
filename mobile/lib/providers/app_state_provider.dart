import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/foundation.dart';

import '../core/constants.dart';

/// Holds global app lifecycle mode, user role, weather scene, and live Battery Guard state.
class AppStateProvider extends ChangeNotifier {
  AppStateProvider() {
    _initBatteryMonitoring();
  }

  final Battery _battery = Battery();
  StreamSubscription<BatteryState>? _batteryStateSub;
  Timer? _batteryPollTimer;

  AppMode _appMode = AppMode.calm;
  UserRole _userRole = UserRole.citizen;
  WeatherCondition _weatherCondition = WeatherCondition.sunny;
  int _batteryPct = 100;
  BatteryState _batteryState = BatteryState.unknown;
  bool _batterySimulated = false;
  bool _lastGaspTriggered = false;

  AppMode get appMode => _appMode;
  UserRole get userRole => _userRole;
  WeatherCondition get weatherCondition => _weatherCondition;
  WeatherPreset get activeWeather => AppConstants.presetFor(_weatherCondition);
  int get batteryPct => _batteryPct;
  BatteryState get batteryState => _batteryState;
  bool get isBatterySimulated => _batterySimulated;

  /// Battery Guard rule: < 15% disables animations & pauses map tiles.
  bool get isLowPower => _batteryPct < AppConstants.lowPowerThresholdPct;

  /// Critical Battery Guard rule: < 5% flags last-gasp SOS packet.
  bool get isCriticalBattery => _batteryPct < AppConstants.lastGaspThresholdPct;

  bool get lastGaspTriggered => _lastGaspTriggered;

  bool get shouldDisableAnimations =>
      _appMode == AppMode.disaster || isLowPower;

  void setAppMode(AppMode mode) {
    final bool modeChanged = _appMode != mode;
    _appMode = mode;
    if (mode == AppMode.calm &&
        AppConstants.presetFor(_weatherCondition).isSevere) {
      _weatherCondition = WeatherCondition.sunny;
    } else if (mode == AppMode.storm &&
        !AppConstants.presetFor(_weatherCondition).isSevere) {
      _weatherCondition = WeatherCondition.thunderstorm;
    }
    if (modeChanged) notifyListeners();
  }

  void setWeatherCondition(WeatherCondition condition, {bool syncMode = true}) {
    if (_weatherCondition == condition && !syncMode) return;
    _weatherCondition = condition;
    if (syncMode && _appMode != AppMode.disaster) {
      final bool severe = AppConstants.presetFor(condition).isSevere;
      _appMode = severe ? AppMode.storm : AppMode.calm;
    }
    notifyListeners();
  }

  void setUserRole(UserRole role) {
    if (_userRole == role) return;
    _userRole = role;
    notifyListeners();
  }

  /// Helper for quick live-judging demo of Battery Guard thresholds if needed.
  void setSimulatedBattery(int? pct) {
    if (pct == null) {
      _batterySimulated = false;
      _refreshBatteryLevel();
      return;
    }
    _batterySimulated = true;
    _batteryPct = pct.clamp(1, 100);
    _checkLastGasp();
    notifyListeners();
  }

  Future<void> _initBatteryMonitoring() async {
    await _refreshBatteryLevel();
    try {
      _batteryStateSub = _battery.onBatteryStateChanged.listen(
        (BatteryState state) {
          _batteryState = state;
          _refreshBatteryLevel();
        },
        onError: (_) {},
      );
    } catch (_) {
      // Ignore unsupported platform stream errors during headless tests.
    }
    _batteryPollTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _refreshBatteryLevel(),
    );
  }

  Future<void> _refreshBatteryLevel() async {
    if (_batterySimulated) return;
    try {
      final int level = await _battery.batteryLevel;
      if (level != _batteryPct && level >= 0 && level <= 100) {
        _batteryPct = level;
        _checkLastGasp();
        notifyListeners();
      }
    } catch (_) {
      // Fallback safely on platforms/emulators without battery telemetry.
    }
  }

  void _checkLastGasp() {
    if (isCriticalBattery && !_lastGaspTriggered) {
      _lastGaspTriggered = true;
    }
  }

  @override
  void dispose() {
    _batteryStateSub?.cancel();
    _batteryPollTimer?.cancel();
    super.dispose();
  }
}
