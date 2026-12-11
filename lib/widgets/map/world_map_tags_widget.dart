import 'package:flutter/material.dart';
import '../../models/event_model.dart';
import '../../screens/event_detail_screen.dart';
import '../../theme/app_colors.dart';
import '../common/safe_image.dart';

class WorldMapTagsWidget extends StatefulWidget {
  final List<EventModel> events;
  final Function(EventModel)? onSelectEvent;

  const WorldMapTagsWidget({
    super.key,
    required this.events,
    this.onSelectEvent,
  });

  @override
  State<WorldMapTagsWidget> createState() => _WorldMapTagsWidgetState();
}

class _WorldMapTagsWidgetState extends State<WorldMapTagsWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  EventModel? _selectedEvent;
  double _zoom = 1.0;
  Offset _panOffset = Offset.zero;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    if (widget.events.isNotEmpty) {
      _selectedEvent = widget.events.first;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _pulseController.stop();
      _pulseController.value = 0.4;
    } else if (!_pulseController.isAnimating) {
      _pulseController.repeat();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Container(
      decoration: BoxDecoration(
        color: palette.heroSurface,
        borderRadius: BorderRadius.circular(GtPrimitives.radiusLg),
        border: Border.all(color: palette.heroBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: palette.heroSurface,
              border: Border(bottom: BorderSide(color: palette.heroBorder, width: 1)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: GtPrimitives.emerald400,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'GLOBAL GEOFENCE RADAR',
                      style: TextStyle(
                        color: palette.heroSubtext,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: palette.heroBorder,
                        borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
                      ),
                      child: Text(
                        '${widget.events.length} ACTIVE',
                        style: const TextStyle(
                          color: GtPrimitives.cobalt400,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    _buildMiniButton(context, Icons.add, 'Zoom in', () {
                      setState(() {
                        _zoom = (_zoom * 1.25).clamp(0.8, 3.0);
                      });
                    }),
                    const SizedBox(width: 6),
                    _buildMiniButton(context, Icons.remove, 'Zoom out', () {
                      setState(() {
                        _zoom = (_zoom / 1.25).clamp(0.8, 3.0);
                      });
                    }),
                    const SizedBox(width: 6),
                    _buildMiniButton(context, Icons.restart_alt, 'Reset map', () {
                      setState(() {
                        _zoom = 1.0;
                        _panOffset = Offset.zero;
                      });
                    }),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(
            height: 250,
            width: double.infinity,
            child: GestureDetector(
              onPanUpdate: (details) {
                setState(() {
                  _panOffset += details.delta;
                });
              },
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      return CustomPaint(
                        size: Size(constraints.maxWidth, constraints.maxHeight),
                        painter: _WorldMapCustomPainter(
                          events: widget.events,
                          selectedEvent: _selectedEvent,
                          pulseProgress: disableAnimations ? 0.4 : _pulseController.value,
                          zoom: _zoom,
                          panOffset: _panOffset,
                        ),
                        child: _buildInteractivePinsOverlay(
                          constraints.maxWidth,
                          constraints.maxHeight,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),

          if (_selectedEvent != null)
            _buildSelectedEventCard(context, _selectedEvent!),
        ],
      ),
    );
  }

  Widget _buildMiniButton(
    BuildContext context,
    IconData icon,
    String tooltip,
    VoidCallback onTap,
  ) {
    final palette = context.gt;
    return Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: true,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Center(
                widthFactor: 1.0,
                heightFactor: 1.0,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: palette.heroBorder,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: palette.heroText),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInteractivePinsOverlay(double width, double height) {
    return Stack(
      children: widget.events.map((ev) {
        final xNorm = (ev.center.longitude + 180.0) / 360.0;
        final yNorm = (90.0 - ev.center.latitude) / 180.0;

        final rawX = xNorm * width;
        final rawY = yNorm * height;

        final cx = width / 2;
        final cy = height / 2;
        final transformedX = cx + (rawX - cx) * _zoom + _panOffset.dx;
        final transformedY = cy + (rawY - cy) * _zoom + _panOffset.dy;

        final isSel = _selectedEvent?.id == ev.id;

        return Positioned(
          left: transformedX - 60,
          top: transformedY - 40,
          child: Semantics(
            button: true,
            selected: isSel,
            label: 'Select hotspot ${ev.tagName}, ${ev.cleanLocation}',
            excludeSemantics: true,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  setState(() => _selectedEvent = ev);
                  widget.onSelectEvent?.call(ev);
                },
                borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isSel
                              ? GtPrimitives.cobalt700
                              : const Color(0xFF1A2232).withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
                          border: Border.all(
                            color: isSel ? GtPrimitives.cobalt400 : const Color(0xFF475569),
                            width: isSel ? 1.3 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              ev.category == EventCategory.protest
                                  ? Icons.campaign_rounded
                                  : (ev.category == EventCategory.naturalDisaster
                                      ? Icons.warning_rounded
                                      : (ev.category == EventCategory.fire
                                          ? Icons.local_fire_department_rounded
                                          : Icons.tag_rounded)),
                              size: 10,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              ev.tagName,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isSel ? 10.5 : 9.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        width: isSel ? 11 : 8,
                        height: isSel ? 11 : 8,
                        decoration: BoxDecoration(
                          color: isSel ? GtPrimitives.cobalt400 : GtPrimitives.red400,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSelectedEventCard(BuildContext context, EventModel ev) {
    final palette = context.gt;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.heroSurface,
        border: Border(top: BorderSide(color: palette.heroBorder, width: 1)),
      ),
      child: Row(
        children: [
          SafeImageWidget(
            urlOrData: ev.bannerImageUrl,
            width: 52,
            height: 52,
            fit: BoxFit.cover,
            borderRadius: BorderRadius.circular(10),
            semanticLabel: '${ev.tagName} event preview',
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        ev.tagName,
                        style: const TextStyle(
                          color: GtPrimitives.cobalt400,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: GtPrimitives.red600.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: GtPrimitives.red400, width: 0.7),
                      ),
                      child: Text(
                        ev.status.label,
                        style: const TextStyle(
                          color: GtPrimitives.red400,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${ev.city}, ${ev.country} · ${ev.activeContributors} contributors',
                  style: TextStyle(
                    color: palette.heroSubtext,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: GtPrimitives.cobalt700,
              foregroundColor: Colors.white,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => EventDetailScreen(eventId: ev.id),
                ),
              );
            },
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Explore', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                SizedBox(width: 4),
                Icon(Icons.arrow_forward_rounded, size: 13),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WorldMapCustomPainter extends CustomPainter {
  final List<EventModel> events;
  final EventModel? selectedEvent;
  final double pulseProgress;
  final double zoom;
  final Offset panOffset;

  _WorldMapCustomPainter({
    required this.events,
    required this.selectedEvent,
    required this.pulseProgress,
    required this.zoom,
    required this.panOffset,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();

    final oceanPaint = Paint()..color = const Color(0xFF0E1420);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), oceanPaint);

    final cx = size.width / 2;
    final cy = size.height / 2;
    canvas.translate(cx + panOffset.dx, cy + panOffset.dy);
    canvas.scale(zoom);
    canvas.translate(-cx, -cy);

    final gridPaint = Paint()
      ..color = const Color(0xFF1F2A3E).withValues(alpha: 0.65)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;

    for (int i = 1; i <= 5; i++) {
      final x = size.width * (i / 6.0);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (int i = 1; i <= 3; i++) {
      final y = size.height * (i / 4.0);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final equatorPaint = Paint()
      ..color = const Color(0xFF2B3A55)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, size.height * 0.5), Offset(size.width, size.height * 0.5), equatorPaint);

    final landPaint = Paint()
      ..color = const Color(0xFF182234)
      ..style = PaintingStyle.fill;

    final landBorderPaint = Paint()
      ..color = const Color(0xFF2D3C58)
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;

    final w = size.width;
    final h = size.height;

    final continents = [
      Path()
        ..moveTo(w * 0.12, h * 0.18)
        ..lineTo(w * 0.28, h * 0.16)
        ..lineTo(w * 0.32, h * 0.28)
        ..lineTo(w * 0.24, h * 0.42)
        ..lineTo(w * 0.18, h * 0.45)
        ..lineTo(w * 0.14, h * 0.32)
        ..close(),
      Path()
        ..moveTo(w * 0.26, h * 0.48)
        ..lineTo(w * 0.35, h * 0.52)
        ..lineTo(w * 0.32, h * 0.74)
        ..lineTo(w * 0.28, h * 0.82)
        ..lineTo(w * 0.24, h * 0.62)
        ..close(),
      Path()
        ..moveTo(w * 0.46, h * 0.20)
        ..lineTo(w * 0.56, h * 0.18)
        ..lineTo(w * 0.54, h * 0.34)
        ..lineTo(w * 0.45, h * 0.33)
        ..close(),
      Path()
        ..moveTo(w * 0.46, h * 0.38)
        ..lineTo(w * 0.58, h * 0.38)
        ..lineTo(w * 0.59, h * 0.56)
        ..lineTo(w * 0.54, h * 0.72)
        ..lineTo(w * 0.46, h * 0.55)
        ..close(),
      Path()
        ..moveTo(w * 0.57, h * 0.16)
        ..lineTo(w * 0.88, h * 0.18)
        ..lineTo(w * 0.86, h * 0.46)
        ..lineTo(w * 0.72, h * 0.54)
        ..lineTo(w * 0.69, h * 0.52)
        ..lineTo(w * 0.67, h * 0.44)
        ..lineTo(w * 0.58, h * 0.34)
        ..close(),
      Path()
        ..moveTo(w * 0.78, h * 0.62)
        ..lineTo(w * 0.89, h * 0.64)
        ..lineTo(w * 0.87, h * 0.80)
        ..lineTo(w * 0.76, h * 0.78)
        ..close(),
    ];

    for (final path in continents) {
      canvas.drawPath(path, landPaint);
      canvas.drawPath(path, landBorderPaint);
    }

    for (final ev in events) {
      final xNorm = (ev.center.longitude + 180.0) / 360.0;
      final yNorm = (90.0 - ev.center.latitude) / 180.0;
      final px = xNorm * size.width;
      final py = yNorm * size.height;

      final isSel = selectedEvent?.id == ev.id;
      final pulseRadius = 16.0 + (pulseProgress * 26.0);
      final pulseAlpha = (1.0 - pulseProgress).clamp(0.0, 1.0);

      final pulsePaint = Paint()
        ..color = (isSel ? GtPrimitives.cobalt400 : GtPrimitives.red400)
            .withValues(alpha: pulseAlpha * 0.38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;

      canvas.drawCircle(Offset(px, py), pulseRadius, pulsePaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WorldMapCustomPainter oldDelegate) {
    return oldDelegate.pulseProgress != pulseProgress ||
        oldDelegate.zoom != zoom ||
        oldDelegate.panOffset != panOffset ||
        oldDelegate.selectedEvent?.id != selectedEvent?.id;
  }
}
