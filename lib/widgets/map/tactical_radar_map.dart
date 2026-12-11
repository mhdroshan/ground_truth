import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../models/event_model.dart';
import '../../services/google_places_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/geofence_math.dart';

enum MapTileTheme {
  googleRoadmap(
    'Google Maps',
    'https://mt1.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
  ),
  googleHybrid(
    'Google Satellite',
    'https://mt1.google.com/vt/lyrs=y&x={x}&y={y}&z={z}',
  ),
  googleTerrain(
    'Google Terrain',
    'https://mt1.google.com/vt/lyrs=p&x={x}&y={y}&z={z}',
  ),
  osm(
    'OpenStreetMap',
    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );

  final String label;
  final String urlTemplate;
  const MapTileTheme(this.label, this.urlTemplate);
}

class TacticalRadarMap extends StatefulWidget {
  final EventModel event;
  final GeoPoint userLocation;
  final GeoPoint? customCenter;
  final double height;
  final bool isInteractive;
  final String? eventLabel;
  final VoidCallback? onExpand;
  final ValueChanged<GeoPoint>? onLocationSelected;

  const TacticalRadarMap({
    super.key,
    required this.event,
    required this.userLocation,
    this.customCenter,
    this.height = 240,
    this.isInteractive = true,
    this.eventLabel,
    this.onExpand,
    this.onLocationSelected,
  });

  @override
  State<TacticalRadarMap> createState() => _TacticalRadarMapState();
}

class _TacticalRadarMapState extends State<TacticalRadarMap>
    with SingleTickerProviderStateMixin {
  late final MapController _mapController;
  late final AnimationController _pulseController;
  MapTileTheme _currentTheme = MapTileTheme.googleRoadmap;
  bool _showLayerPicker = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _pulseController.stop();
      _pulseController.value = 0.5;
    } else if (!_pulseController.isAnimating) {
      _pulseController.repeat();
    }
  }

  @override
  void didUpdateWidget(TacticalRadarMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldCenter = oldWidget.customCenter ?? oldWidget.event.center;
    final newCenter = widget.customCenter ?? widget.event.center;
    final oldRadius = oldWidget.event.radiusMeters;
    final newRadius = widget.event.radiusMeters;

    if (oldCenter.latitude != newCenter.latitude ||
        oldCenter.longitude != newCenter.longitude ||
        oldRadius != newRadius) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final targetZoom = _calculateZoom(newRadius, newCenter.latitude);
        _mapController.move(LatLng(newCenter.latitude, newCenter.longitude), targetZoom);
      });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  GeoPoint get _activeCenter => widget.customCenter ?? widget.event.center;

  double _calculateZoom(double radiusMeters, double latitude) {
    if (radiusMeters <= 0) return 14.0;
    final latRad = latitude * pi / 180.0;
    final effectiveHeight = (widget.height.isInfinite || widget.height <= 0) ? 280.0 : widget.height;
    final targetPixels = max(effectiveHeight * 0.65, 140.0);
    final metersPerPixel = (radiusMeters * 2.0) / targetPixels;
    if (metersPerPixel <= 0) return 14.0;
    final zoom = log((156543.03392 * cos(latRad)) / metersPerPixel) / ln2;
    if (zoom.isNaN || zoom.isInfinite) return 14.0;
    return zoom.clamp(2.0, 18.0);
  }

  void _recenter() {
    final center = _activeCenter;
    final zoom = _calculateZoom(widget.event.radiusMeters, center.latitude);
    _mapController.move(LatLng(center.latitude, center.longitude), zoom);
  }

  void _zoomIn() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_mapController.camera.center, (currentZoom + 1).clamp(2.0, 18.0));
  }

  void _zoomOut() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_mapController.camera.center, (currentZoom - 1).clamp(2.0, 18.0));
  }

  String _buildTileUrl(MapTileTheme theme) {
    var url = theme.urlTemplate;
    if (theme != MapTileTheme.osm && GooglePlacesService.apiKey.isNotEmpty) {
      url += '&key=${GooglePlacesService.apiKey}';
    }
    return url;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final center = _activeCenter;
    final centerLatLng = LatLng(center.latitude, center.longitude);
    final userLatLng = LatLng(widget.userLocation.latitude, widget.userLocation.longitude);
    final initialZoom = _calculateZoom(widget.event.radiusMeters, center.latitude);

    final distanceToUser = GeofenceMath.distanceBetweenPoints(center, widget.userLocation);
    final showSeparateUserMarker = distanceToUser > 30.0;

    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: palette.surfaceSubtle,
        borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
        border: Border.all(color: palette.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: centerLatLng,
              initialZoom: initialZoom,
              minZoom: 2.0,
              maxZoom: 20.0,
              interactionOptions: InteractionOptions(
                flags: widget.isInteractive ? InteractiveFlag.all : InteractiveFlag.none,
              ),
              onTap: (tapPosition, point) {
                if (widget.onLocationSelected != null) {
                  widget.onLocationSelected!(
                    GeoPoint(point.latitude, point.longitude, 'Selected on Map'),
                  );
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: _buildTileUrl(_currentTheme),
                userAgentPackageName: 'com.groundtruth.app',
                maxZoom: 20,
              ),

              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, _) {
                  final pulseProgress = disableAnimations ? 0.5 : _pulseController.value;
                  final pulseRadius = widget.event.radiusMeters * (0.2 + (pulseProgress * 0.8));
                  final pulseAlpha = (1.0 - pulseProgress) * 0.22;

                  return CircleLayer(
                    circles: [
                      if (!disableAnimations)
                        CircleMarker(
                          point: centerLatLng,
                          radius: pulseRadius,
                          useRadiusInMeter: true,
                          color: GtPrimitives.cobalt600.withValues(alpha: pulseAlpha),
                          borderColor:
                              GtPrimitives.cobalt600.withValues(alpha: (1.0 - pulseProgress) * 0.45),
                          borderStrokeWidth: 1.2,
                        ),
                      CircleMarker(
                        point: centerLatLng,
                        radius: widget.event.radiusMeters,
                        useRadiusInMeter: true,
                        color: GtPrimitives.cobalt600.withValues(alpha: 0.11),
                        borderColor: GtPrimitives.cobalt600,
                        borderStrokeWidth: 1.8,
                      ),
                    ],
                  );
                },
              ),

              MarkerLayer(
                markers: [
                  Marker(
                    point: centerLatLng,
                    width: 165,
                    height: 112,
                    alignment: Alignment.center,
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        if (!disableAnimations)
                          AnimatedBuilder(
                            animation: _pulseController,
                            builder: (context, child) {
                              final p = _pulseController.value;
                              return Container(
                                width: 18 + (p * 26),
                                height: 18 + (p * 26),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: GtPrimitives.cobalt600.withValues(alpha: (1.0 - p) * 0.4),
                                ),
                              );
                            },
                          ),

                        Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.22),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: GtPrimitives.obsidian950,
                              ),
                            ),
                          ),
                        ),

                        if (widget.event.totalPosts > 0)
                          Positioned(
                            top: 14,
                            left: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: GtPrimitives.emerald50,
                                borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
                                border: Border.all(color: GtPrimitives.emerald200),
                              ),
                              child: Text(
                                '${widget.event.totalPosts} posts',
                                style: const TextStyle(
                                  color: Color(0xFF065F46),
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                          ),

                        Positioned(
                          bottom: 16,
                          right: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: GtPrimitives.obsidian950,
                              borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
                            ),
                            child: Text(
                              widget.event.tagName.isNotEmpty && widget.event.tagName != '#NewTag'
                                  ? widget.event.tagName
                                  : 'Hotspot',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (showSeparateUserMarker)
                    Marker(
                      point: userLatLng,
                      width: 80,
                      height: 55,
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: GtPrimitives.emerald700,
                              borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
                            ),
                            child: const Text(
                              'Your GPS',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border: Border.all(color: GtPrimitives.emerald700, width: 3),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),

          if (widget.eventLabel != null)
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
                  border: Border.all(color: palette.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.location_on_rounded, size: 13, color: palette.accent),
                    const SizedBox(width: 5),
                    Text(
                      widget.eventLabel!.toUpperCase(),
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          if (_showLayerPicker)
            Positioned(
              right: 60,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
                  border: Border.all(color: palette.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: MapTileTheme.values.map((theme) {
                    final isSelected = _currentTheme == theme;
                    return Semantics(
                      button: true,
                      selected: isSelected,
                      inMutuallyExclusiveGroup: true,
                      label: '${theme.label} map style',
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _currentTheme = theme;
                            _showLayerPicker = false;
                          });
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isSelected
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_off,
                                  size: 16,
                                  color: isSelected ? palette.accent : palette.textMuted,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  theme.label,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                    color: isSelected ? palette.accent : palette.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

          Positioned(
            right: 12,
            bottom: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildMapControl(context, Icons.add_rounded, _zoomIn, tooltip: 'Zoom In'),
                const SizedBox(height: 6),
                _buildMapControl(context, Icons.remove_rounded, _zoomOut, tooltip: 'Zoom Out'),
                const SizedBox(height: 6),
                _buildMapControl(
                  context,
                  Icons.my_location_rounded,
                  _recenter,
                  tooltip: 'Recenter on Geofence',
                ),
                const SizedBox(height: 6),
                _buildMapControl(
                  context,
                  Icons.layers_rounded,
                  () {
                    setState(() {
                      _showLayerPicker = !_showLayerPicker;
                    });
                  },
                  tooltip: 'Switch Map Style',
                  isActive: _showLayerPicker,
                ),
                if (widget.onExpand != null) ...[
                  const SizedBox(height: 6),
                  _buildMapControl(
                    context,
                    Icons.fullscreen_rounded,
                    widget.onExpand!,
                    tooltip: 'Expand Map',
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapControl(
    BuildContext context,
    IconData icon,
    VoidCallback onTap, {
    String? tooltip,
    bool isActive = false,
  }) {
    final palette = context.gt;

    return Semantics(
      button: true,
      toggled: isActive,
      label: tooltip,
      excludeSemantics: true,
      child: Tooltip(
        message: tooltip ?? '',
        child: Material(
          color: isActive ? palette.accentSoft : palette.surface,
          borderRadius: BorderRadius.circular(GtPrimitives.radiusSm),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(GtPrimitives.radiusSm),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(GtPrimitives.radiusSm),
                border: Border.all(
                  color: isActive ? palette.accent : palette.borderControl,
                ),
              ),
              child: Icon(
                icon,
                size: 20,
                color: isActive ? palette.accent : palette.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
