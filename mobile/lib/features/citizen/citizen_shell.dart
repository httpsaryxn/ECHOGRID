import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/widgets/demo_switcher_bar.dart';
import '../../providers/app_state_provider.dart';
import 'building_2d_screen.dart';
import 'family_screen.dart';
import 'home_screen.dart';
import 'map_screen.dart';
import 'widgets/weather_video_backdrop.dart';

/// 4-tab Citizen shell: Home | Map | My Building | Family.
/// Uses a lightweight frosted bottom capsule over a seamless progressive blur.
class CitizenShell extends StatefulWidget {
  const CitizenShell({super.key});

  @override
  State<CitizenShell> createState() => _CitizenShellState();
}

class _CitizenShellState extends State<CitizenShell> {
  int _currentIndex = 0;
  final Set<int> _visitedTabs = <int>{0};

  void _selectTab(int idx) {
    setState(() {
      _currentIndex = idx;
      _visitedTabs.add(idx);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppStateProvider appState = context.watch<AppStateProvider>();
    final bool isDisaster = appState.appMode == AppMode.disaster;
    final bool isWeatherHero = _currentIndex == 0 && !isDisaster;
    final bool isFullBleedMap = _currentIndex == 1;
    final bool enableBlur = !appState.shouldDisableAnimations;

    final String title = switch (_currentIndex) {
      0 => AppConstants.appName,
      1 => 'Hazard Map',
      2 => 'My Building',
      _ => 'Family Vault',
    };

    // Lazy-mount secondary tabs so Map/Video don't compete on frame 1 startup.
    final List<Widget> pages = <Widget>[
      CitizenHomeScreen(onOpenTab: _selectTab),
      _visitedTabs.contains(1)
          ? CitizenMapScreen(isActive: _currentIndex == 1)
          : const SizedBox.shrink(),
      _visitedTabs.contains(2)
          ? const Building2dScreen()
          : const SizedBox.shrink(),
      _visitedTabs.contains(3)
          ? const FamilyScreen()
          : const SizedBox.shrink(),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        extendBody: true,
        extendBodyBehindAppBar: isWeatherHero,
        backgroundColor:
            isDisaster ? EchoTheme.oledBlack : EchoTheme.obsidianBg,
        appBar: isFullBleedMap
            ? null
            : AppBar(
          backgroundColor: isWeatherHero
              ? Colors.transparent
              : (isDisaster ? EchoTheme.oledBlack : EchoTheme.obsidianBg),
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: isDisaster
                      ? const Color(0xFF190707)
                      : Colors.black.withValues(alpha: isWeatherHero ? 0.28 : 0),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDisaster
                        ? EchoTheme.sosRed.withValues(alpha: 0.7)
                        : Colors.white.withValues(alpha: 0.2),
                    width: 0.8,
                  ),
                ),
                child: Icon(
                  isDisaster
                      ? Icons.warning_amber_rounded
                      : Icons.grid_view_rounded,
                  size: 14,
                  color: isDisaster
                      ? EchoTheme.sosRed
                      : appState.activeWeather.accentColor,
                ),
              ),
              const SizedBox(width: 9),
              Text(
                title,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  letterSpacing: 0.2,
                  shadows: isWeatherHero
                      ? const <Shadow>[
                          Shadow(blurRadius: 12, color: Color(0x88000000)),
                        ]
                      : null,
                ),
              ),
            ],
          ),
          actions: <Widget>[
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Center(
                child: DemoSwitcherPill(onDarkGlass: isWeatherHero),
              ),
            ),
          ],
        ),
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            IndexedStack(
              index: _currentIndex,
              children: pages,
            ),
            if (!isDisaster && !isFullBleedMap)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: BottomProgressiveBlurFade(
                  height: 124,
                  enableBlur: enableBlur,
                  tintColor: EchoTheme.obsidianBg,
                ),
              ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
            child: _FloatingLightBlurDock(
              currentIndex: _currentIndex,
              isDisaster: isDisaster,
              enableBlur: enableBlur,
              onTap: _selectTab,
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingLightBlurDock extends StatelessWidget {
  const _FloatingLightBlurDock({
    required this.currentIndex,
    required this.isDisaster,
    required this.enableBlur,
    required this.onTap,
  });

  final int currentIndex;
  final bool isDisaster;
  final bool enableBlur;
  final ValueChanged<int> onTap;

  static const List<_DockItemData> _items = <_DockItemData>[
    _DockItemData(
      label: 'Home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
    ),
    _DockItemData(
      label: 'Map',
      icon: Icons.map_outlined,
      activeIcon: Icons.map_rounded,
    ),
    _DockItemData(
      label: 'Building',
      icon: Icons.apartment_outlined,
      activeIcon: Icons.apartment_rounded,
    ),
    _DockItemData(
      label: 'Family',
      icon: Icons.family_restroom_outlined,
      activeIcon: Icons.family_restroom_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final Widget dockInner = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: isDisaster
            ? EchoTheme.oledBlack
            : Colors.black.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: isDisaster
              ? EchoTheme.oledBorder
              : Colors.white.withValues(alpha: 0.16),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List<Widget>.generate(_items.length, (int i) {
          final _DockItemData item = _items[i];
          final bool active = i == currentIndex;
          return Expanded(
            child: Semantics(
              button: true,
              selected: active,
              label: item.label,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () => onTap(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: active
                        ? Colors.white.withValues(
                            alpha: isDisaster ? 0.14 : 0.15,
                          )
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        active ? item.activeIcon : item.icon,
                        size: 20,
                        color: active
                            ? (isDisaster ? EchoTheme.sosRed : Colors.white)
                            : Colors.white.withValues(alpha: 0.65),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight:
                              active ? FontWeight.w700 : FontWeight.w500,
                          color: active
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );

    if (isDisaster || !enableBlur) return dockInner;

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: dockInner,
        ),
      ),
    );
  }
}

class _DockItemData {
  const _DockItemData({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}
