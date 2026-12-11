import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/event_model.dart';
import '../providers/app_state.dart';
import '../providers/location_service.dart';
import '../theme/app_colors.dart';
import '../utils/geofence_math.dart';
import '../widgets/common/minimal_widgets.dart';
import 'create_post_screen.dart';
import 'create_tag_screen.dart';
import 'event_detail_screen.dart';

class WriteScreen extends StatefulWidget {
  const WriteScreen({super.key});

  @override
  State<WriteScreen> createState() => _WriteScreenState();
}

class _WriteScreenState extends State<WriteScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  EventCategory? _selectedCategory;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final appState = context.watch<AppState>();
    final locationService = context.watch<LocationService>();
    final userLoc = locationService.currentLocation;

    final eventsUserIsInside = appState.getEventsUserIsInside(userLoc);
    final q = _searchQuery.trim().toLowerCase();
    var tags = appState.events.where((e) {
      if (_selectedCategory != null && e.category != _selectedCategory) {
        return false;
      }
      if (q.isNotEmpty) {
        return e.title.toLowerCase().contains(q) ||
            e.tagName.toLowerCase().contains(q) ||
            e.city.toLowerCase().contains(q) ||
            e.country.toLowerCase().contains(q) ||
            e.description.toLowerCase().contains(q) ||
            e.category.label.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    tags.sort((a, b) {
      final aInside = a.isUserInside(userLoc);
      final bInside = b.isUserInside(userLoc);
      if (aInside && !bInside) return -1;
      if (!aInside && bInside) return 1;
      return a.distanceFromUser(userLoc).compareTo(b.distanceFromUser(userLoc));
    });

    return Scaffold(
      backgroundColor: palette.surface,
      body: RefreshIndicator(
        color: palette.ink,
        onRefresh: () async {
          await Future.wait([
            appState.loadRemoteDatabaseData(),
            locationService.refreshPhysicalLocation(),
          ]);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Clean minimal header + compact GPS strip
            SliverToBoxAdapter(
              child: _buildMinimalHeader(
                context,
                locationService: locationService,
                insideCount: eventsUserIsInside.length,
                insideEvent:
                    eventsUserIsInside.isNotEmpty ? eventsUserIsInside.first : null,
              ),
            ),

            // Search + category chips
            SliverToBoxAdapter(
              child: ResponsiveContainer(
                maxWidth: 780,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: GtSearchField(
                        controller: _searchController,
                        query: _searchQuery,
                        hintText: 'Search zones',
                        onChanged: (val) => setState(() => _searchQuery = val),
                      ),
                    ),
                    SizedBox(
                      height: 52,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          GtFilterChip(
                            label: 'All',
                            selected: _selectedCategory == null,
                            onTap: () => setState(() => _selectedCategory = null),
                          ),
                          const SizedBox(width: 8),
                          GtFilterChip(
                            label: 'Protests',
                            selected: _selectedCategory == EventCategory.protest,
                            onTap: () =>
                                setState(() => _selectedCategory = EventCategory.protest),
                          ),
                          const SizedBox(width: 8),
                          GtFilterChip(
                            label: 'Disasters',
                            selected: _selectedCategory == EventCategory.naturalDisaster,
                            onTap: () => setState(
                                () => _selectedCategory = EventCategory.naturalDisaster),
                          ),
                          const SizedBox(width: 8),
                          GtFilterChip(
                            label: 'Fires',
                            selected: _selectedCategory == EventCategory.fire,
                            onTap: () =>
                                setState(() => _selectedCategory = EventCategory.fire),
                          ),
                          const SizedBox(width: 8),
                          GtFilterChip(
                            label: 'Weather',
                            selected: _selectedCategory == EventCategory.weather,
                            onTap: () =>
                                setState(() => _selectedCategory = EventCategory.weather),
                          ),
                          const SizedBox(width: 8),
                          GtFilterChip(
                            label: 'Elections',
                            selected: _selectedCategory == EventCategory.election,
                            onTap: () =>
                                setState(() => _selectedCategory = EventCategory.election),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: palette.divider),
                  ],
                ),
              ),
            ),

            if (appState.isLoadingFromDb && tags.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2, color: palette.ink),
                  ),
                ),
              )
            else if (tags.isEmpty)
              SliverToBoxAdapter(
                child: ResponsiveContainer(
                  maxWidth: 780,
                  child: GtEmptyState(
                    icon: Icons.tag_rounded,
                    title: 'No zones found',
                    subtitle: 'Try another filter or create a new event tag.',
                    action: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const CreateTagScreen()),
                        );
                      },
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: const Text('New Tag'),
                    ),
                  ),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final ev = tags[index];
                    final isInside = ev.isUserInside(userLoc);
                    final distance = ev.distanceFromUser(userLoc);
                    return ResponsiveContainer(
                      maxWidth: 780,
                      child: _buildZoneRow(context, ev, isInside, distance),
                    );
                  },
                  childCount: tags.length,
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 96)),
          ],
        ),
      ),
    );
  }

  Widget _buildMinimalHeader(
    BuildContext context, {
    required LocationService locationService,
    required int insideCount,
    required EventModel? insideEvent,
  }) {
    final palette = context.gt;
    final hasInside = insideCount > 0 && insideEvent != null;
    final gpsSummary = hasInside
        ? (insideCount == 1
            ? 'On-site at ${insideEvent.tagName}'
            : 'On-site at $insideCount zones')
        : (locationService.isLocating
            ? 'Updating GPS...'
            : (locationService.hasRealGpsFix
                ? locationService.displayLocationName
                : 'Move inside a zone to post'));

    return Container(
      color: palette.surface,
      child: SafeArea(
        bottom: false,
        child: ResponsiveContainer(
          maxWidth: 780,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          'Write',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.45,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const CreateTagScreen()),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: const Text('New Tag'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
                  decoration: BoxDecoration(
                    color: hasInside ? palette.verifiedSoft : palette.surfaceSubtle,
                    borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
                    border: Border.all(
                      color: hasInside ? palette.verifiedBorder : palette.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        hasInside
                            ? Icons.my_location_rounded
                            : Icons.location_searching_rounded,
                        size: 16,
                        color: hasInside ? palette.verified : palette.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          gpsSummary,
                          style: TextStyle(
                            color: hasInside ? palette.verified : palette.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Refresh GPS',
                        onPressed: locationService.isLocating
                            ? null
                            : () => locationService.refreshPhysicalLocation(),
                        icon: Icon(
                          locationService.isLocating
                              ? Icons.sync_rounded
                              : Icons.refresh_rounded,
                          size: 18,
                          color: palette.accent,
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

  Widget _buildZoneRow(
    BuildContext context,
    EventModel ev,
    bool isInside,
    double distance,
  ) {
    final palette = context.gt;

    void openTagFeed() {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => EventDetailScreen(eventId: ev.id),
        ),
      );
    }

    final locationStr = ev.cleanLocation;
    final postLabel = ev.totalPosts == 1 ? '1 post' : '${ev.totalPosts} posts';
    final metaParts = <String>[
      if (locationStr.isNotEmpty) locationStr,
      postLabel,
      ev.formattedRadius,
    ];

    return Container(
      decoration: BoxDecoration(
        color: isInside ? palette.verifiedSoft.withValues(alpha: 0.22) : palette.surface,
        border: Border(bottom: BorderSide(color: palette.divider, width: 1)),
      ),
      child: InkWell(
        onTap: openTagFeed,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          ev.tagName,
                          style: TextStyle(
                            color: isInside ? palette.verified : palette.accent,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isInside) ...[
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: palette.verified,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              isInside ? 'On-site' : GeofenceMath.formatDistance(distance),
                              style: TextStyle(
                                color: isInside ? palette.verified : palette.textSecondary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ev.title,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      metaParts.join(' · '),
                      style: TextStyle(color: palette.textSecondary, fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _buildZoneActionButton(
                context,
                ev: ev,
                isInside: isInside,
                distance: distance,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Compact 48x48dp circular compose or lock trigger to avoid repeated row button text.
  Widget _buildZoneActionButton(
    BuildContext context, {
    required EventModel ev,
    required bool isInside,
    required double distance,
  }) {
    final palette = context.gt;
    final label = isInside
        ? 'Report in ${ev.tagName}'
        : 'Locked outside ${ev.tagName}';

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: label,
      child: Tooltip(
        message: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              if (isInside) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CreatePostScreen(event: ev),
                  ),
                );
              } else {
                showGtSnackBar(
                  context,
                  tone: GtSnackTone.danger,
                  icon: Icons.lock_outline_rounded,
                  message:
                      'Move inside ${ev.tagName} (${ev.formattedRadius}) to post (${GeofenceMath.formatDistance(distance)} away).',
                );
              }
            },
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isInside ? palette.verifiedSoft : palette.surfaceSubtle,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isInside ? palette.verifiedBorder : palette.border,
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    isInside ? Icons.edit_outlined : Icons.lock_outline_rounded,
                    size: isInside ? 18 : 17,
                    color: isInside ? palette.verified : palette.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
