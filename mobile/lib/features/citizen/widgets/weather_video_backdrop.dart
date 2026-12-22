import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../../core/constants.dart';
import 'weather_backdrop.dart';

/// Full-screen real-life weather video backdrop with:
/// 1. Local bundled MP4 (`assets/weather/<condition>.mp4`, supporting `rainy.mp4`
///    alias for rain) forced to `VideoViewType.textureView` so blur filters
///    sample the video reliably on every Android device (including Android 10).
/// 2. Built-in 60fps [WeatherBackdrop] canvas underneath as instant offline fallback.
/// 3. True **top-to-bottom progressive blur** using non-overlapping
///    `ClipRect` + `BackdropFilter` strips (no broken `ShaderMask` alpha wipe!)
///    plus a continuous atmospheric dark scrim so every piece of text is crisp.
class WeatherVideoBackdrop extends StatefulWidget {
  const WeatherVideoBackdrop({
    super.key,
    required this.condition,
    this.animate = true,
  });

  final WeatherCondition condition;
  final bool animate;

  static const Map<WeatherCondition, String> networkUrls =
      <WeatherCondition, String>{};

  static List<String> assetCandidatesFor(WeatherCondition condition) =>
      switch (condition) {
        WeatherCondition.rain => const <String>[
            'assets/weather/rain.mp4',
            'assets/weather/rainy.mp4',
          ],
        _ => <String>['assets/weather/${condition.name}.mp4'],
      };

  @override
  State<WeatherVideoBackdrop> createState() => _WeatherVideoBackdropState();
}

class _WeatherVideoBackdropState extends State<WeatherVideoBackdrop> {
  VideoPlayerController? _controller;
  bool _videoReady = false;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _loadVideoFor(widget.condition);
  }

  @override
  void didUpdateWidget(covariant WeatherVideoBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.condition != widget.condition) {
      _loadVideoFor(widget.condition);
    } else if (oldWidget.animate != widget.animate) {
      _syncPlaybackState();
    }
  }

  Future<void> _loadVideoFor(WeatherCondition condition) async {
    final int gen = ++_loadGeneration;
    _videoReady = false;

    final VideoPlayerController? previous = _controller;
    _controller = null;
    if (previous != null) {
      unawaited(previous.dispose());
    }
    if (mounted) setState(() {});

    if (!widget.animate) return;

    VideoPlayerController? next;
    final String? resolvedAsset = await _findExistingAsset(condition);

    if (resolvedAsset != null) {
      next = VideoPlayerController.asset(
        resolvedAsset,
        viewType: VideoViewType.textureView,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
    } else {
      final String? url = WeatherVideoBackdrop.networkUrls[condition];
      if (url != null && url.isNotEmpty) {
        final Uri? uri = Uri.tryParse(url);
        if (uri != null) {
          next = VideoPlayerController.networkUrl(
            uri,
            viewType: VideoViewType.textureView,
            videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
          );
        }
      }
    }

    if (next == null || gen != _loadGeneration || !mounted) {
      unawaited(next?.dispose());
      return;
    }

    try {
      await next.setLooping(true);
      await next.setVolume(0.0);
      await next.initialize();
      if (gen != _loadGeneration || !mounted) {
        unawaited(next.dispose());
        return;
      }
      _controller = next;
      _videoReady = true;
      if (widget.animate) {
        await next.play();
      }
      setState(() {});
    } catch (e) {
      debugPrint('WeatherVideoBackdrop failed for $condition: $e');
      unawaited(next.dispose());
    }
  }

  void _syncPlaybackState() {
    final VideoPlayerController? ctrl = _controller;
    if (ctrl == null || !_videoReady) return;
    if (widget.animate) {
      ctrl.play();
    } else {
      ctrl.pause();
    }
  }

  Future<String?> _findExistingAsset(WeatherCondition condition) async {
    final List<String> candidates =
        WeatherVideoBackdrop.assetCandidatesFor(condition);
    try {
      final AssetManifest manifest =
          await AssetManifest.loadFromAssetBundle(rootBundle);
      final Set<String> assets = manifest.listAssets().toSet();
      for (final String path in candidates) {
        if (assets.contains(path)) return path;
      }
      return null;
    } catch (e) {
      debugPrint('AssetManifest lookup failed: $e');
      return null;
    }
  }

  @override
  void dispose() {
    _loadGeneration++;
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final VideoPlayerController? ctrl = _controller;
    final bool showVideo = _videoReady && ctrl != null && ctrl.value.isInitialized;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        // 1. Always-ready offline 60fps weather animation underneath.
        AnimatedSwitcher(
          duration: widget.animate
              ? const Duration(milliseconds: 520)
              : Duration.zero,
          child: WeatherBackdrop(
            key: ValueKey<WeatherCondition>(widget.condition),
            condition: widget.condition,
            animate: widget.animate,
          ),
        ),

        // 2. Real-life looping weather video on TextureView.
        if (showVideo)
          AnimatedOpacity(
            duration: const Duration(milliseconds: 650),
            opacity: showVideo ? 1.0 : 0.0,
            child: FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(
                width: ctrl.value.size.width > 0 ? ctrl.value.size.width : 1080,
                height:
                    ctrl.value.size.height > 0 ? ctrl.value.size.height : 1920,
                child: VideoPlayer(ctrl),
              ),
            ),
          ),

        // 3. True top-to-bottom progressive blur using non-overlapping
        //    ClipRect + BackdropFilter bands (guaranteed to work on Android 10
        //    without ShaderMask(dstIn) wiping out BackdropFilter alpha).
        if (widget.animate) const _ProgressiveBlurBands(),

        // 4. Light continuous atmospheric scrim letting the video shine
        //    through clearly in the upper half while keeping lower text crisp.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: <double>[0.0, 0.24, 0.48, 0.68, 0.85, 1.0],
              colors: <Color>[
                Color(0x38050608),
                Color(0x0E050608),
                Color(0x36050608),
                Color(0x70050608),
                Color(0x9E050608),
                Color(0xBF050608),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Non-overlapping horizontal blur strips escalating smoothly from top to
/// bottom so the upper sky stays clear while lower text sits on deep haze.
/// Total blurred pixels < 1 screen for smooth performance on mid/budget GPUs.
class _ProgressiveBlurBands extends StatelessWidget {
  const _ProgressiveBlurBands();

  static const List<_BlurBand> _bands = <_BlurBand>[
    _BlurBand(startFrac: 0.48, endFrac: 0.59, sigma: 1.5),
    _BlurBand(startFrac: 0.59, endFrac: 0.70, sigma: 3.5),
    _BlurBand(startFrac: 0.70, endFrac: 0.80, sigma: 6.0),
    _BlurBand(startFrac: 0.80, endFrac: 0.90, sigma: 9.5),
    _BlurBand(startFrac: 0.90, endFrac: 1.00, sigma: 13.0),
  ];

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (_, BoxConstraints constraints) {
          final double h = constraints.maxHeight;
          return Stack(
            children: _bands.map((_BlurBand band) {
              return Positioned(
                left: 0,
                right: 0,
                top: h * band.startFrac,
                height: (h * (band.endFrac - band.startFrac)) + 0.5,
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(
                      sigmaX: band.sigma,
                      sigmaY: band.sigma,
                    ),
                    child: const ColoredBox(color: Colors.transparent),
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}

class _BlurBand {
  const _BlurBand({
    required this.startFrac,
    required this.endFrac,
    required this.sigma,
  });

  final double startFrac;
  final double endFrac;
  final double sigma;
}

/// Seamless bottom feather fade anchoring the floating bottom navigation pill.
class BottomProgressiveBlurFade extends StatelessWidget {
  const BottomProgressiveBlurFade({
    super.key,
    this.height = 124,
    this.tintColor = const Color(0xFF050608),
    this.enableBlur = true,
  });

  final double height;
  final Color tintColor;
  final bool enableBlur;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (enableBlur) ...<Widget>[
              Positioned(
                left: 0,
                right: 0,
                top: height * 0.35,
                height: height * 0.3,
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                    child: const ColoredBox(color: Colors.transparent),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: height * 0.35,
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: const ColoredBox(color: Colors.transparent),
                  ),
                ),
              ),
            ],
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const <double>[0.0, 0.5, 1.0],
                  colors: <Color>[
                    tintColor.withValues(alpha: 0.0),
                    tintColor.withValues(alpha: 0.25),
                    tintColor.withValues(alpha: 0.62),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
