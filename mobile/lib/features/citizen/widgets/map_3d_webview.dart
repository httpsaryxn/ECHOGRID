import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../models/map_models.dart';
import '../../../providers/citizen_map_provider.dart';

/// Embeds the free MapLibre GL JS 3D map (`assets/map3d/index.html`) featuring:
/// - True 3D extruded buildings & real-world place/landmark names (OpenFreeMap)
/// - Real 3D elevation terrain (AWS Terrarium DEM)
/// - Natural Esri World Imagery satellite layer draped over 3D terrain
/// - Clean JS ↔ Flutter bridge for GPS marker, hazard/shelter pins, and routes
class Map3dWebView extends StatefulWidget {
  const Map3dWebView({
    super.key,
    required this.userLocation,
    required this.is3d,
    required this.baseLayer,
    required this.hazards,
    required this.places,
    required this.activeRoute,
    required this.onMapTap,
    required this.onHazardTap,
    required this.onPlaceTap,
    this.controllerRef,
  });

  final LatLng userLocation;
  final bool is3d;
  final MapBaseLayer baseLayer;
  final List<RoadHazardReport> hazards;
  final List<SafePlace> places;
  final WaypointRoute? activeRoute;
  final ValueChanged<LatLng> onMapTap;
  final ValueChanged<String> onHazardTap;
  final ValueChanged<String> onPlaceTap;
  final void Function(Map3dBridgeHandle handle)? controllerRef;

  @override
  State<Map3dWebView> createState() => _Map3dWebViewState();
}

/// Imperative camera helper exposed to [CitizenMapScreen].
class Map3dBridgeHandle {
  Map3dBridgeHandle._(this._sendFlyToUser, this._sendFitRoute);

  final void Function(LatLng user) _sendFlyToUser;
  final void Function(LatLng origin, LatLng dest) _sendFitRoute;

  void flyToUser(LatLng user) => _sendFlyToUser(user);
  void fitRoute(LatLng origin, LatLng dest) => _sendFitRoute(origin, dest);
}

class _Map3dWebViewState extends State<Map3dWebView> {
  late final WebViewController _webController;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0D1014))
      ..addJavaScriptChannel(
        'EchoGridMap',
        onMessageReceived: (JavaScriptMessage message) {
          _handleJsMessage(message.message);
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onWebResourceError: (WebResourceError error) {
            debugPrint('Map3dWebView resource error: ${error.description}');
          },
        ),
      )
      ..loadFlutterAsset('assets/map3d/index.html');

    widget.controllerRef?.call(
      Map3dBridgeHandle._(_flyToUser, _fitRoute),
    );
  }

  @override
  void didUpdateWidget(covariant Map3dWebView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_ready) {
      _pushState();
    }
  }

  void _handleJsMessage(String raw) {
    try {
      final Map<String, dynamic> data = jsonDecode(raw) as Map<String, dynamic>;
      final String? type = data['type'] as String?;
      switch (type) {
        case 'ready':
          if (mounted) {
            setState(() => _ready = true);
          }
          _pushState();
        case 'mapTap':
          final double? lat = (data['lat'] as num?)?.toDouble();
          final double? lng = (data['lng'] as num?)?.toDouble();
          if (lat != null && lng != null) {
            widget.onMapTap(LatLng(lat, lng));
          }
        case 'hazardTap':
          final String? id = data['id'] as String?;
          if (id != null) widget.onHazardTap(id);
        case 'placeTap':
          final String? id = data['id'] as String?;
          if (id != null) widget.onPlaceTap(id);
      }
    } catch (e) {
      debugPrint('Map3dWebView message parse error: $e');
    }
  }

  void _pushState() {
    final WaypointRoute? route = widget.activeRoute;
    final Map<String, dynamic> payload = <String, dynamic>{
      'user': <String, double>{
        'lat': widget.userLocation.latitude,
        'lng': widget.userLocation.longitude,
      },
      'is3d': widget.is3d,
      'baseLayer':
          widget.baseLayer == MapBaseLayer.satellite ? 'satellite' : 'street',
      'hazards': widget.hazards
          .map(
            (RoadHazardReport h) => <String, dynamic>{
              'id': h.id,
              'lat': h.lat,
              'lng': h.lng,
              'hazardType': h.hazardType,
              'isImpassable': h.isImpassable,
            },
          )
          .toList(),
      'places': widget.places
          .map(
            (SafePlace p) => <String, dynamic>{
              'id': p.id,
              'name': p.name,
              'lat': p.lat,
              'lng': p.lng,
              'type': p.type,
            },
          )
          .toList(),
      'route': route == null
          ? null
          : <String, dynamic>{
              'dest': <String, double>{
                'lat': route.destinationPoint.latitude,
                'lng': route.destinationPoint.longitude,
              },
              'coords': route.points
                  .map((LatLng pt) => <double>[pt.longitude, pt.latitude])
                  .toList(),
            },
    };

    _webController.runJavaScript('window.egApplyState(${jsonEncode(payload)});');
  }

  void _flyToUser(LatLng user) {
    if (!_ready) return;
    _webController.runJavaScript(
      'window.egFlyToUser(${user.latitude}, ${user.longitude});',
    );
  }

  void _fitRoute(LatLng origin, LatLng dest) {
    if (!_ready) return;
    _webController.runJavaScript(
      'window.egFitRoute(${origin.latitude}, ${origin.longitude}, ${dest.latitude}, ${dest.longitude});',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        WebViewWidget(controller: _webController),
        if (!_ready)
          const ColoredBox(
            color: Color(0xFF0D1014),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFFE4F4B8),
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Loading 3D terrain & buildings...',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

