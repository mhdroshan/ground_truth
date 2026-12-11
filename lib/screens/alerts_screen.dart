import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/common/minimal_widgets.dart';
import 'event_detail_screen.dart';
import 'settings_screen.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  String _selectedFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final appState = context.watch<AppState>();
    final events = appState.events;

    return Scaffold(
      backgroundColor: palette.surface,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: Icon(Icons.arrow_back_rounded, color: palette.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Alerts'),
        actions: [
          TextButton(
            onPressed: () {
              for (final a in appState.alerts) {
                appState.markAlertAsRead(a.id);
              }
              showGtSnackBar(
                context,
                message: 'Marked as read',
              );
            },
            child: const Text('Mark read'),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: Icon(Icons.tune_rounded, color: palette.textPrimary, size: 20),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: ResponsiveContainer(
              maxWidth: 740,
              padding: EdgeInsets.zero,
              child: GtUnderlineTabs(
                labels: const ['All', 'Critical', 'Updates'],
                selectedIndex: ['All', 'Critical', 'Updates']
                    .indexOf(_selectedFilter)
                    .clamp(0, 2),
                onChanged: (idx) {
                  const filters = ['All', 'Critical', 'Updates'];
                  setState(() => _selectedFilter = filters[idx]);
                },
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: ResponsiveContainer(
              maxWidth: 740,
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_selectedFilter == 'All' || _selectedFilter == 'Critical') ...[
                    _buildCriticalAlertRow(
                      context,
                      icon: Icons.flood_rounded,
                      time: '2m',
                      title: 'Flash Flood in Delhi Sector 4',
                      description: 'Severe water logging near Metro Station.',
                      isVerified: true,
                      onTap: () {
                        final floodEvent = events.firstWhere(
                          (e) => e.title.contains('Flood') || e.title.contains('Water'),
                          orElse: () => events.first,
                        );
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => EventDetailScreen(eventId: floodEvent.id),
                          ),
                        );
                      },
                    ),
                    Divider(height: 1, color: palette.divider),
                    _buildCriticalAlertRow(
                      context,
                      icon: Icons.groups_rounded,
                      time: '14m',
                      title: 'Active Protest Nearby',
                      description: 'Road closures near Central Square.',
                      isVerified: false,
                      onTap: () {
                        final protestEvent = events.firstWhere(
                          (e) => e.title.contains('Protest'),
                          orElse: () => events.first,
                        );
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => EventDetailScreen(eventId: protestEvent.id),
                          ),
                        );
                      },
                    ),
                    Divider(height: 1, color: palette.divider),
                  ],
                  if (_selectedFilter == 'All' || _selectedFilter == 'Updates') ...[
                    _buildActivityRow(
                      context,
                      icon: Icons.trending_up_rounded,
                      iconColor: palette.verified,
                      title: '+15 reputation for Urban Heat Islands report',
                      time: '1h',
                    ),
                    Divider(height: 1, color: palette.divider),
                    _buildActivityRow(
                      context,
                      icon: Icons.chat_bubble_outline_rounded,
                      iconColor: palette.accent,
                      title: 'New comment on Air Quality investigation',
                      time: '3h',
                    ),
                    Divider(height: 1, color: palette.divider),
                    _buildActivityRow(
                      context,
                      icon: Icons.check_circle_outline_rounded,
                      iconColor: palette.verified,
                      title: 'Streetlight Outages report confirmed',
                      time: '5h',
                    ),
                    Divider(height: 1, color: palette.divider),
                    _buildActivityRow(
                      context,
                      icon: Icons.person_add_outlined,
                      iconColor: palette.textSecondary,
                      title: 'Alex Chen and 4 others followed you',
                      time: '1d',
                    ),
                  ],
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCriticalAlertRow(
    BuildContext context, {
    required IconData icon,
    required String time,
    required String title,
    required String description,
    required bool isVerified,
    required VoidCallback onTap,
  }) {
    final palette = context.gt;

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: palette.dangerSoft,
                    borderRadius: BorderRadius.circular(GtPrimitives.radiusSm),
                  ),
                  child: Icon(icon, color: palette.danger, size: 19),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: palette.danger,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Alert',
                            style: TextStyle(
                              color: palette.danger,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (isVerified) ...[
                            const SizedBox(width: 8),
                            Icon(Icons.verified_rounded,
                                size: 13, color: palette.verified),
                          ],
                          const Spacer(),
                          Text(
                            time,
                            style: TextStyle(
                              color: palette.textMuted,
                              fontSize: 12,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        title,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        description,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActivityRow(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String time,
  }) {
    final palette = context.gt;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: palette.surfaceSubtle,
              borderRadius: BorderRadius.circular(GtPrimitives.radiusSm),
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            time,
            style: TextStyle(color: palette.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
