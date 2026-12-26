import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state_provider.dart';
import '../constants.dart';
import '../theme.dart';

/// Discreet top-bar light-blur demo switcher pill allowing instant toggling of
/// Weather scenes, Calm / Storm / Disaster, Citizen / Rescuer, and Battery Guard.
class DemoSwitcherPill extends StatelessWidget {
  const DemoSwitcherPill({super.key, this.onDarkGlass = false});

  final bool onDarkGlass;

  @override
  Widget build(BuildContext context) {
    final AppStateProvider state = context.watch<AppStateProvider>();
    final bool useBlur = !state.shouldDisableAnimations &&
        !MediaQuery.disableAnimationsOf(context);

    final String label = state.userRole == UserRole.rescuer
        ? 'Rescuer'
        : state.appMode == AppMode.disaster
            ? 'Disaster'
            : state.activeWeather.shortLabel;

    final Color dotColor = state.userRole == UserRole.rescuer
        ? EchoTheme.tacticalCyan
        : state.appMode == AppMode.disaster
            ? EchoTheme.sosRed
            : state.activeWeather.accentColor;

    final Widget pillContent = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: onDarkGlass
            ? Colors.black.withValues(alpha: 0.28)
            : const Color(0xFF14171D),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(width: 5),
          Icon(
            Icons.tune_rounded,
            size: 13,
            color: Colors.white.withValues(alpha: 0.85),
          ),
        ],
      ),
    );

    return Semantics(
      button: true,
      label: 'Open demo controls, currently $label',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => _openSwitcherSheet(context),
          child: RepaintBoundary(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: useBlur
                  ? BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                      child: pillContent,
                    )
                  : pillContent,
            ),
          ),
        ),
      ),
    );
  }

  void _openSwitcherSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: const Color(0xF00C0E13),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        side: BorderSide(color: Color(0x28FFFFFF)),
      ),
      builder: (_) {
        return Consumer<AppStateProvider>(
          builder: (_, AppStateProvider state, _) {
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Row(
                      children: <Widget>[
                        Icon(Icons.tune_rounded,
                            color: Colors.white, size: 18),
                        SizedBox(width: 8),
                        Text(
                          'Demo Controls',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const _SectionLabel('ROLE'),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _OptionChip(
                            label: 'Citizen',
                            selected: state.userRole == UserRole.citizen,
                            activeColor: EchoTheme.tacticalCyan,
                            onTap: () => state.setUserRole(UserRole.citizen),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _OptionChip(
                            label: 'Rescuer',
                            selected: state.userRole == UserRole.rescuer,
                            activeColor: EchoTheme.tacticalAmber,
                            onTap: () => state.setUserRole(UserRole.rescuer),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const _SectionLabel('WEATHER SCENE (FULLSCREEN)'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: AppConstants.weatherPresets.map(
                        (WeatherPreset preset) {
                          final bool selected =
                              state.userRole == UserRole.citizen &&
                                  state.appMode != AppMode.disaster &&
                                  state.weatherCondition == preset.condition;
                          return _WeatherChip(
                            preset: preset,
                            selected: selected,
                            onTap: () {
                              state.setUserRole(UserRole.citizen);
                              if (state.appMode == AppMode.disaster) {
                                state.setAppMode(
                                  preset.isSevere
                                      ? AppMode.storm
                                      : AppMode.calm,
                                );
                              }
                              state.setWeatherCondition(preset.condition);
                            },
                          );
                        },
                      ).toList(),
                    ),
                    const SizedBox(height: 16),
                    const _SectionLabel('LIFECYCLE MODE'),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _OptionChip(
                            label: 'Calm',
                            selected: state.appMode == AppMode.calm,
                            activeColor: const Color(0xFF34D399),
                            onTap: () {
                              state.setUserRole(UserRole.citizen);
                              state.setAppMode(AppMode.calm);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _OptionChip(
                            label: 'Storm',
                            selected: state.appMode == AppMode.storm,
                            activeColor: EchoTheme.stormAmber,
                            onTap: () {
                              state.setUserRole(UserRole.citizen);
                              state.setAppMode(AppMode.storm);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _OptionChip(
                            label: 'Disaster',
                            selected: state.appMode == AppMode.disaster,
                            activeColor: EchoTheme.sosRed,
                            onTap: () {
                              state.setUserRole(UserRole.citizen);
                              state.setAppMode(AppMode.disaster);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _SectionLabel(
                      'BATTERY GUARD (${state.batteryPct}%'
                      '${state.isBatterySimulated ? " · SIM" : " · LIVE"})',
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _OptionChip(
                            label: 'Live',
                            selected: !state.isBatterySimulated,
                            activeColor: EchoTheme.safeGreen,
                            onTap: () => state.setSimulatedBattery(null),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _OptionChip(
                            label: '12% Low',
                            selected: state.isBatterySimulated &&
                                state.batteryPct == 12,
                            activeColor: EchoTheme.stormAmber,
                            onTap: () => state.setSimulatedBattery(12),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _OptionChip(
                            label: '4% Crit',
                            selected: state.isBatterySimulated &&
                                state.batteryPct == 4,
                            activeColor: EchoTheme.sosRed,
                            onTap: () => state.setSimulatedBattery(4),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Color(0xFF9CA3AF),
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
      ),
    );
  }
}

class _WeatherChip extends StatelessWidget {
  const _WeatherChip({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final WeatherPreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? preset.accentColor.withValues(alpha: 0.22)
              : const Color(0x16FFFFFF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? preset.accentColor : const Color(0x28FFFFFF),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              preset.icon,
              size: 15,
              color: selected ? preset.accentColor : Colors.white,
            ),
            const SizedBox(width: 6),
            Text(
              preset.shortLabel,
              style: TextStyle(
                color: selected ? Colors.white : Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionChip extends StatelessWidget {
  const _OptionChip({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? activeColor.withValues(alpha: 0.24)
              : const Color(0x14FFFFFF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? activeColor : const Color(0x28FFFFFF),
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white70,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
