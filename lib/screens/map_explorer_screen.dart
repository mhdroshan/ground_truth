import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/event_model.dart';
import '../providers/app_state.dart';
import '../providers/location_service.dart';
import '../theme/app_colors.dart';
import '../utils/geofence_math.dart';
import '../widgets/map/tactical_radar_map.dart';
import '../widgets/common/risk_badge.dart';
import '../widgets/common/minimal_widgets.dart';
import 'event_detail_screen.dart';

class MapExplorerScreen extends StatefulWidget {
  const MapExplorerScreen({super.key});

  @override
  State<MapExplorerScreen> createState() => _MapExplorerScreenState();
}

class _MapExplorerScreenState extends State<MapExplorerScreen> {
  int _selectedEventIndex = 0;

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final appState = context.watch<AppState>();
    final locationService = context.watch<LocationService>();
    final events = appState.events;

    if (events.isEmpty) {
      return Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(title: const Text('Map')),
        body: const GtEmptyState(
          icon: Icons.map_outlined,
          title: 'No active zones',
        ),
      );
    }

    final activeEvent = events[_selectedEventIndex.clamp(0, events.length - 1)];
    final isInside = activeEvent.isUserInside(locationService.currentLocation);
    final distance = activeEvent.distanceFromUser(locationService.currentLocation);

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: Icon(Icons.arrow_back_rounded, color: palette.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Map'),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 840;

          final mapPanel = TacticalRadarMap(
            event: activeEvent,
            userLocation: locationService.currentLocation,
            height: double.infinity,
            isInteractive: true,
          );

          final infoPanel = _buildInfoPanel(
            context,
            appState: appState,
            events: events,
            activeEvent: activeEvent,
            isInside: isInside,
            distance: distance,
          );

          if (isWide) {
            return Row(
              children: [
                Expanded(flex: 6, child: mapPanel),
                VerticalDivider(width: 1, thickness: 1, color: palette.divider),
                SizedBox(width: 360, child: infoPanel),
              ],
            );
          }

          return Column(
            children: [
              Expanded(flex: 6, child: mapPanel),
              Divider(height: 1, thickness: 1, color: palette.divider),
              Expanded(flex: 4, child: infoPanel),
            ],
          );
        },
      ),
    );
  }

  Widget _buildInfoPanel(
    BuildContext context, {
    required AppState appState,
    required List<EventModel> events,
    required EventModel activeEvent,
    required bool isInside,
    required double distance,
  }) {
    final palette = context.gt;

    return Container(
      color: palette.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 54,
            decoration: BoxDecoration(
              color: palette.surface,
              border: Border(bottom: BorderSide(color: palette.divider)),
            ),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: events.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                return GtFilterChip(
                  label: events[idx].tagName,
                  selected: idx == _selectedEventIndex,
                  onTap: () => setState(() => _selectedEventIndex = idx),
                );
              },
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      RiskBadge(riskLevel: activeEvent.riskLevel),
                      GtStatusChip(
                        label: activeEvent.formattedRadius,
                        foreground: palette.accent,
                        background: palette.accentSoft,
                        borderColor: palette.accentBorder,
                      ),
                      GtStatusChip(
                        label: isInside
                            ? 'On-site'
                            : '${GeofenceMath.formatDistance(distance)} away',
                        foreground: isInside ? palette.verified : palette.warning,
                        background: isInside ? palette.verifiedSoft : palette.warningSoft,
                        borderColor: isInside ? palette.verifiedBorder : palette.warningBorder,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Semantics(
                    header: true,
                    child: Text(
                      activeEvent.title,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.25,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${activeEvent.cleanLocation} · ${activeEvent.totalPosts} posts',
                    style: TextStyle(color: palette.textSecondary, fontSize: 12.5),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 14),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: double.infinity, minHeight: 48),
                    child: ElevatedButton.icon(
                      onPressed: () {
                        appState.selectEvent(activeEvent.id);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => EventDetailScreen(eventId: activeEvent.id),
                          ),
                        );
                      },
                      icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                      label: const Text('Open Feed'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
