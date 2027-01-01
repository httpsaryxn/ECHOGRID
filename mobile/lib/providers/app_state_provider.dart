import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants.dart';
import '../core/local_db.dart';
import '../services/supabase_service.dart';

/// Holds global app lifecycle mode, user role, auth state, weather scene, and live Battery Guard state.
class AppStateProvider extends ChangeNotifier {
  AppStateProvider() {
    _loadCachedRole();
    _initBatteryMonitoring();
    _initAuthSync();
  }

  final Battery _battery = Battery();
  StreamSubscription<BatteryState>? _batteryStateSub;
  StreamSubscription<AuthState>? _authStateSub;
  Timer? _batteryPollTimer;

  AppMode _appMode = AppMode.calm;
  UserRole _userRole = UserRole.citizen;
  WeatherCondition _weatherCondition = WeatherCondition.sunny;
  int _batteryPct = 100;
  BatteryState _batteryState = BatteryState.unknown;
  bool _batterySimulated = false;
  bool _lastGaspTriggered = false;
  bool _roleChanged = false;
  bool _disposed = false;
  UserProfile? _profile;
  bool _isAuthenticated = false;
  bool _offlineBypass = false;
  bool _listeningToSupabaseInit = false;
  String? _authError;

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
  UserProfile? get profile => _profile;
  bool get isAuthenticated => _isAuthenticated;
  bool get isVerified => _profile?.isVerified ?? false;
  bool get offlineBypass => _offlineBypass;
  String? get authError => _authError;

  void clearAuthError() {
    if (_authError == null) return;
    _authError = null;
    notifyListeners();
  }

  /// Auth gate: shown on fresh launch until authenticated, bypassed offline,
  /// in Disaster Mode, or at critical battery (< 5%).
  bool get showAuthGate =>
      !_isAuthenticated &&
      !_offlineBypass &&
      _appMode != AppMode.disaster &&
      !isCriticalBattery;

  bool get shouldDisableAnimations =>
      _appMode == AppMode.disaster || isLowPower;

  void setAppMode(AppMode mode) {
    final bool dismissedAuth = !_isAuthenticated && !_offlineBypass;
    final bool modeChanged = _appMode != mode;
    _offlineBypass = true;
    _appMode = mode;
    if (mode == AppMode.calm &&
        AppConstants.presetFor(_weatherCondition).isSevere) {
      _weatherCondition = WeatherCondition.sunny;
    } else if (mode == AppMode.storm &&
        !AppConstants.presetFor(_weatherCondition).isSevere) {
      _weatherCondition = WeatherCondition.thunderstorm;
    }
    if (modeChanged || dismissedAuth) notifyListeners();
  }

  void setWeatherCondition(WeatherCondition condition, {bool syncMode = true}) {
    final bool dismissedAuth = !_isAuthenticated && !_offlineBypass;
    _offlineBypass = true;
    if (_weatherCondition == condition && !syncMode && !dismissedAuth) return;
    _weatherCondition = condition;
    if (syncMode && _appMode != AppMode.disaster) {
      final bool severe = AppConstants.presetFor(condition).isSevere;
      _appMode = severe ? AppMode.storm : AppMode.calm;
    }
    notifyListeners();
  }

  void setUserRole(UserRole role) {
    final bool dismissedAuth = !_isAuthenticated && !_offlineBypass;
    _offlineBypass = true;
    if (_userRole == role && !dismissedAuth) return;
    _userRole = role;
    _roleChanged = true;
    notifyListeners();
    unawaited(_saveCachedRole(role));
  }

  /// Bypasses AuthScreen immediately; default enters CitizenShell in Disaster Mode.
  void continueOffline({bool enterDisasterMode = true}) {
    _offlineBypass = true;
    _authError = null;
    if (enterDisasterMode) {
      _userRole = UserRole.citizen;
      _appMode = AppMode.disaster;
      _roleChanged = true;
    }
    notifyListeners();
  }

  Future<void> signOut() async {
    _profile = null;
    _isAuthenticated = false;
    _offlineBypass = false;
    _authError = null;
    notifyListeners();
    try {
      await SupabaseService.signOut();
    } catch (_) {
      // Clear local session state even if remote revoke fails offline.
    }
  }

  void _initAuthSync() {
    if (!SupabaseService.isConfigured) return;
    if (SupabaseService.isInitialized) {
      _attachAuthListener();
      return;
    }
    _listeningToSupabaseInit = true;
    SupabaseService.initializedNotifier.addListener(_onSupabaseReady);
  }

  void _onSupabaseReady() {
    if (_disposed || !SupabaseService.isInitialized) return;
    if (_listeningToSupabaseInit) {
      SupabaseService.initializedNotifier.removeListener(_onSupabaseReady);
      _listeningToSupabaseInit = false;
    }
    _attachAuthListener();
  }

  void _attachAuthListener() {
    _authStateSub?.cancel();
    _authStateSub = SupabaseService.onAuthStateChange.listen(
      _handleAuthState,
      onError: _handleAuthError,
    );
    final Session? session = SupabaseService.currentSession;
    if (session != null) {
      _isAuthenticated = true;
      _offlineBypass = false;
      _authError = null;
      notifyListeners();
      unawaited(_loadProfile());
    }
  }

  void _handleAuthError(Object error) {
    if (_disposed) return;
    _authError = SupabaseService.friendlyError(error, isGoogle: true);
    notifyListeners();
  }

  void _handleAuthState(AuthState authState) {
    if (_disposed) return;
    final bool hasSession = authState.session != null;
    _isAuthenticated = hasSession;
    if (hasSession) {
      _offlineBypass = false;
      _authError = null;
      notifyListeners();
      unawaited(_loadProfile());
    } else {
      _profile = null;
      notifyListeners();
    }
  }

  Future<void> _loadProfile() async {
    try {
      final UserProfile? loaded = await SupabaseService.fetchOrEnsureProfile();
      if (_disposed || !_isAuthenticated || loaded == null) return;
      _profile = loaded;
      if (_userRole != loaded.role) {
        _userRole = loaded.role;
        _roleChanged = true;
        unawaited(_saveCachedRole(loaded.role));
      }
      notifyListeners();
    } catch (_) {
      // Never block offline boot or cache is_verified locally on fetch failure.
    }
  }

  Future<void> _loadCachedRole() async {
    try {
      final UserRole cached = await LocalDb.instance.loadCachedUserRole();
      if (_disposed || _roleChanged || cached == _userRole) return;
      _userRole = cached;
      notifyListeners();
    } catch (_) {
      // Ignore missing SQLite factory during headless widget tests.
    }
  }

  Future<void> _saveCachedRole(UserRole role) async {
    try {
      await LocalDb.instance.saveCachedUserRole(role);
    } catch (_) {
      // Ignore missing SQLite factory during headless widget tests.
    }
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
    _disposed = true;
    if (_listeningToSupabaseInit) {
      SupabaseService.initializedNotifier.removeListener(_onSupabaseReady);
      _listeningToSupabaseInit = false;
    }
    _authStateSub?.cancel();
    _batteryStateSub?.cancel();
    _batteryPollTimer?.cancel();
    super.dispose();
  }
}
