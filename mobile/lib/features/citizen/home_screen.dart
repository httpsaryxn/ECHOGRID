import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../providers/app_state_provider.dart';
import '../../providers/citizen_provider.dart';
import 'disaster_mode_screen.dart';
import 'widgets/tactical_telemetry_cards.dart';
import 'widgets/weather_video_backdrop.dart';

/// Seamless editorial Citizen Home Screen inspired by the OSAKA progressive
/// blur aesthetic:
/// - Fullscreen real-life looping weather video (with seamless progressive blur
///   dissolving softly into the lower half — no boxy blur cards)
/// - Bold uppercase hero title + oversized temperature in the crisp upper sky
/// - Pin + society subtitle nestled directly in the feathered blur haze
/// - Borderless 3×2 editorial Weather Details strip separated only by hairlines
/// - Clean open-canvas Flood Risk gauge, 6h trend chart, and quick vault links
class CitizenHomeScreen extends StatelessWidget {
  const CitizenHomeScreen({super.key, this.onOpenTab});

  final ValueChanged<int>? onOpenTab;

  @override
  Widget build(BuildContext context) {
    final AppStateProvider appState = context.watch<AppStateProvider>();
    if (appState.appMode == AppMode.disaster) {
      return const DisasterModeScreen();
    }
    return _EditorialWeatherHome(onOpenTab: onOpenTab);
  }
}

class _EditorialWeatherHome extends StatefulWidget {
  const _EditorialWeatherHome({this.onOpenTab});

  final ValueChanged<int>? onOpenTab;

  @override
  State<_EditorialWeatherHome> createState() => _EditorialWeatherHomeState();
}

class _EditorialWeatherHomeState extends State<_EditorialWeatherHome> {
  double _dragAccumX = 0;
  bool _swipeHandled = false;

  void _stepWeather(int delta) {
    final AppStateProvider appState = context.read<AppStateProvider>();
    final List<WeatherPreset> list = AppConstants.weatherPresets;
    final int idx = list.indexWhere(
      (WeatherPreset p) => p.condition == appState.weatherCondition,
    );
    final int nextIdx = (idx + delta + list.length) % list.length;
    appState.setWeatherCondition(list[nextIdx].condition);
  }

  void _onHeroDragStart(DragStartDetails _) {
    _dragAccumX = 0;
    _swipeHandled = false;
  }

  void _onHeroDragUpdate(DragUpdateDetails details) {
    if (_swipeHandled) return;
    _dragAccumX += details.delta.dx;
    if (_dragAccumX <= -44) {
      _swipeHandled = true;
      _stepWeather(1);
    } else if (_dragAccumX >= 44) {
      _swipeHandled = true;
      _stepWeather(-1);
    }
  }

  void _onHeroDragEnd(DragEndDetails details) {
    if (_swipeHandled) return;
    final double vx = details.primaryVelocity ?? 0;
    if (vx <= -140) {
      _stepWeather(1);
    } else if (vx >= 140) {
      _stepWeather(-1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStateProvider appState = context.watch<AppStateProvider>();
    final CitizenProvider citizen = context.watch<CitizenProvider>();
    final WeatherPreset preset = appState.activeWeather;
    final bool enableAnimations = !appState.shouldDisableAnimations;
    final bool showDisasterCta =
        preset.isSevere || appState.appMode == AppMode.storm;
    final double topInset = MediaQuery.paddingOf(context).top;
    final double bottomInset = MediaQuery.paddingOf(context).bottom;
    final double screenH = MediaQuery.sizeOf(context).height;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        // Fullscreen looping weather video with tuned progressive blur
        Positioned.fill(
          child: WeatherVideoBackdrop(
            condition: preset.condition,
            animate: enableAnimations,
          ),
        ),

        // Airy borderless editorial content sitting directly on the video haze
        ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            topInset + 58,
            20,
            bottomInset + 116,
          ),
          children: <Widget>[
            // Instant-response swipeable Hero Zone (triggers on 44px drag OR gentle flick)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: _onHeroDragStart,
              onHorizontalDragUpdate: _onHeroDragUpdate,
              onHorizontalDragEnd: _onHeroDragEnd,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (screenH * 0.46).clamp(320.0, 420.0),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    // Upper crisp sky: dots + bold uppercase title + temp
                    Column(
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List<Widget>.generate(
                            AppConstants.weatherPresets.length,
                            (int i) {
                              final WeatherPreset p =
                                  AppConstants.weatherPresets[i];
                              final bool active =
                                  p.condition == preset.condition;
                              return GestureDetector(
                                onTap: () => appState
                                    .setWeatherCondition(p.condition),
                                child: Container(
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 4, vertical: 6),
                                  width: active ? 18 : 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(3),
                                    color: active
                                        ? Colors.white
                                        : Colors.white.withValues(alpha: 0.42),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'KHARGHAR',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 44,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.5,
                            height: 0.96,
                            shadows: <Shadow>[
                              Shadow(blurRadius: 24, color: Color(0x55000000)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${preset.tempC}°  ·  ${preset.shortLabel.toUpperCase()}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.94),
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 2.0,
                            shadows: const <Shadow>[
                              Shadow(blurRadius: 16, color: Color(0x66000000)),
                            ],
                          ),
                        ),
                      ],
                    ),

                    // Lower feathered blur zone: pin icon + location subtitle
                    Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Column(
                        children: <Widget>[
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const Icon(
                                Icons.location_on_outlined,
                                color: Colors.white,
                                size: 17,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                citizen.blueprint.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.1,
                                  shadows: <Shadow>[
                                    Shadow(
                                      blurRadius: 14,
                                      color: Color(0x88000000),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${AppConstants.defaultSubLabel} · ${_formattedDate()} · Offline Ready',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              shadows: const <Shadow>[
                                Shadow(
                                  blurRadius: 12,
                                  color: Color(0x88000000),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Seamless borderless 3x2 editorial Weather Details strip
            _EditorialWeatherMetrics(preset: preset),

            if (appState.isLowPower) ...<Widget>[
              const SizedBox(height: 20),
              _MinimalAlertLine(
                icon: Icons.battery_saver_rounded,
                color: EchoTheme.sosRed,
                text:
                    'Battery Guard (${appState.batteryPct}%) · Video & blur paused.',
              ),
            ],

            // Severe-weather action (clean hairline pill CTA, no bulky box)
            if (showDisasterCta) ...<Widget>[
              const SizedBox(height: 22),
              Text(
                preset.advisory,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: EchoTheme.sosRed,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  onPressed: () => appState.setAppMode(AppMode.disaster),
                  icon: const Icon(Icons.bolt_rounded, size: 19),
                  label: const Text(
                    'ENTER DISASTER MODE',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ),
            ],

            // Subtle section divider
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Container(
                height: 0.6,
                color: Colors.white.withValues(alpha: 0.16),
              ),
            ),

            // Open-canvas Flood Risk Index radial tick gauge (no card box)
            Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Text(
                      'FLOOD RISK INDEX',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'High tide ${preset.highTideLabel}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.68),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                RepaintBoundary(
                  child: RadialTickGauge(
                    value: preset.riskScore,
                    label: 'Sector 3 Index',
                    statusLabel: preset.riskLabel,
                    accentColor: preset.accentColor,
                    size: 192,
                  ),
                ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Container(
                height: 0.6,
                color: Colors.white.withValues(alpha: 0.16),
              ),
            ),

            // Open-canvas 6h stepped forecast chart (no card box)
            Row(
              children: <Widget>[
                const Text(
                  'RAIN & SURGE TREND',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
                const Spacer(),
                Text(
                  'Next 6h',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.64),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            RepaintBoundary(
              child: SteppedForecastChart(
                values: preset.hourlyIntensity,
                accentColor: preset.accentColor,
                peakLabel: preset.peakLabel,
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(vertical: 22),
              child: Container(
                height: 0.6,
                color: Colors.white.withValues(alpha: 0.16),
              ),
            ),

            // Clean borderless quick-status row linking to Family & Building
            Row(
              children: <Widget>[
                Expanded(
                  child: _QuickLinkItem(
                    label: 'Family Vault',
                    value: 'F${citizen.profile.floor} · ${citizen.profile.headcount}P',
                    icon: Icons.family_restroom_rounded,
                    onTap: () => widget.onOpenTab?.call(3),
                  ),
                ),
                Container(
                  width: 0.6,
                  height: 36,
                  color: Colors.white.withValues(alpha: 0.18),
                ),
                Expanded(
                  child: _QuickLinkItem(
                    label: 'Blueprint',
                    value: citizen.blueprint.buildingId,
                    icon: Icons.apartment_rounded,
                    onTap: () => widget.onOpenTab?.call(2),
                  ),
                ),
                Container(
                  width: 0.6,
                  height: 36,
                  color: Colors.white.withValues(alpha: 0.18),
                ),
                Expanded(
                  child: _QuickLinkItem(
                    label: 'Battery',
                    value: '${appState.batteryPct}%',
                    icon: appState.isLowPower
                        ? Icons.battery_alert_rounded
                        : Icons.battery_std_rounded,
                    color: appState.isLowPower
                        ? EchoTheme.sosRed
                        : EchoTheme.safeGreen,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  static String _formattedDate() {
    const List<String> months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final DateTime now = DateTime.now();
    return '${now.day} ${months[now.month - 1]}';
  }
}

/// Borderless 3×2 editorial Weather Details layout floating seamlessly on
/// the progressive-blurred video — zero card rectangles.
class _EditorialWeatherMetrics extends StatelessWidget {
  const _EditorialWeatherMetrics({required this.preset});

  final WeatherPreset preset;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: _MetricCell(
                value: '${preset.humidityPct}%',
                label: 'Humidity',
              ),
            ),
            _vDivider(),
            Expanded(
              child: _MetricCell(
                value: '${preset.windKmh} km/h',
                label: 'Wind',
              ),
            ),
            _vDivider(),
            Expanded(
              child: _MetricCell(
                value: '${preset.rainMmHr.toStringAsFixed(1)} mm',
                label: 'Rainfall / hr',
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Container(
            height: 0.6,
            color: Colors.white.withValues(alpha: 0.16),
          ),
        ),
        Row(
          children: <Widget>[
            Expanded(
              child: _MetricCell(
                value: '${preset.uvIndex}',
                label: 'UV Index',
              ),
            ),
            _vDivider(),
            Expanded(
              child: _MetricCell(
                value: '${preset.cloudPct}%',
                label: 'Cloud Cover',
              ),
            ),
            _vDivider(),
            Expanded(
              child: _MetricCell(
                value: preset.highTideLabel.split(' ').first,
                label: 'High Tide',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _vDivider() => Container(
        width: 0.6,
        height: 30,
        color: Colors.white.withValues(alpha: 0.16),
      );
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            shadows: <Shadow>[
              Shadow(blurRadius: 10, color: Color(0x88000000)),
            ],
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.78),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _QuickLinkItem extends StatelessWidget {
  const _QuickLinkItem({
    required this.label,
    required this.value,
    required this.icon,
    this.color = Colors.white,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Column(
          children: <Widget>[
            Icon(icon, size: 17, color: color.withValues(alpha: 0.85)),
            const SizedBox(height: 5),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MinimalAlertLine extends StatelessWidget {
  const _MinimalAlertLine({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Icon(icon, color: color, size: 16),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
