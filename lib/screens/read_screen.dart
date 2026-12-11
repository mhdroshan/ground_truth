import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/event_model.dart';
import '../models/journalist_model.dart';
import '../providers/app_state.dart';
import '../providers/location_service.dart';
import '../theme/app_colors.dart';
import '../widgets/post/post_card.dart';
import '../widgets/post/verification_restricted_sheet.dart';
import '../widgets/common/minimal_widgets.dart';
import '../widgets/common/safe_image.dart';
import 'comments_sheet.dart';
import 'event_detail_screen.dart';
import 'map_explorer_screen.dart';

class ReadScreen extends StatefulWidget {
  const ReadScreen({super.key});

  @override
  State<ReadScreen> createState() => _ReadScreenState();
}

class _ReadScreenState extends State<ReadScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _sortBy = 'trending'; // 'trending', 'mostComments', 'mostLikes'
  int _searchFilterTab = 0; // 0: All, 1: Tags, 2: People

  static const _sortOptions = [
    ('Trending', 'trending'),
    ('Discussed', 'mostComments'),
    ('Top Rated', 'mostLikes'),
  ];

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

    final events = appState.events;
    final journalists = appState.journalists;
    final trendingPosts = appState.getWorldwideTrendingPosts(sortBy: _sortBy);

    final q = _searchQuery.trim().toLowerCase();
    final matchingTags = q.isEmpty
        ? <EventModel>[]
        : events
            .where((e) =>
                e.tagName.toLowerCase().contains(q) ||
                e.title.toLowerCase().contains(q) ||
                e.city.toLowerCase().contains(q) ||
                e.country.toLowerCase().contains(q) ||
                e.category.label.toLowerCase().contains(q))
            .toList();

    final matchingJournalists = q.isEmpty
        ? <JournalistModel>[]
        : journalists
            .where((j) =>
                j.name.toLowerCase().contains(q) ||
                j.handle.toLowerCase().contains(q) ||
                j.organization.toLowerCase().contains(q) ||
                j.bio.toLowerCase().contains(q))
            .toList();

    final activeSortIndex = _sortOptions.indexWhere((o) => o.$2 == _sortBy);

    return Scaffold(
      backgroundColor: palette.surface,
      body: CustomScrollView(
        slivers: [
          // Clean minimal header + search
          SliverToBoxAdapter(
            child: Container(
              color: palette.surface,
              child: SafeArea(
                bottom: false,
                child: ResponsiveContainer(
                  maxWidth: 780,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  'Discover',
                                  style: TextStyle(
                                    color: palette.textPrimary,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.45,
                                  ),
                                ),
                              ),
                              Semantics(
                                button: true,
                                excludeSemantics: true,
                                label: 'Open zones map, ${events.length} zones',
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => const MapExplorerScreen(),
                                      ),
                                    );
                                  },
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                                    child: Center(
                                      widthFactor: 1.0,
                                      child: GtStatusChip(
                                        icon: Icons.map_outlined,
                                        label: '${events.length} zones',
                                        foreground: palette.textPrimary,
                                        background: palette.surfaceSubtle,
                                        borderColor: palette.border,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        GtSearchField(
                          controller: _searchController,
                          query: _searchQuery,
                          hintText: 'Search tags or people',
                          onChanged: (val) => setState(() => _searchQuery = val),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          if (_searchQuery.isNotEmpty)
            SliverToBoxAdapter(
              child: ResponsiveContainer(
                maxWidth: 780,
                child: _buildSearchResults(
                    context, appState, matchingTags, matchingJournalists),
              ),
            )
          else ...[
            SliverToBoxAdapter(
              child: ResponsiveContainer(
                maxWidth: 780,
                child: GtUnderlineTabs(
                  labels: _sortOptions.map((o) => o.$1).toList(),
                  selectedIndex: activeSortIndex < 0 ? 0 : activeSortIndex,
                  onChanged: (idx) => setState(() => _sortBy = _sortOptions[idx].$2),
                ),
              ),
            ),
            if (trendingPosts.isEmpty)
              const SliverToBoxAdapter(
                child: GtEmptyState(
                  icon: Icons.explore_outlined,
                  title: 'No posts yet',
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final post = trendingPosts[index];
                    final event = appState.getEventForPost(post);

                    return ResponsiveContainer(
                      maxWidth: 780,
                      child: PostCard(
                        post: post,
                        isInsideGeofence:
                            appState.isUserInsidePostGeofence(post, userLoc),
                        onVote: (direction) {
                          final res = appState.votePost(
                            eventId: post.eventId,
                            postId: post.id,
                            direction: direction,
                            userLocation: userLoc,
                          );
                          if (!res.allowed) {
                            showGtSnackBar(
                              context,
                              message: res.message ?? 'Move inside zone to vote.',
                              tone: GtSnackTone.danger,
                            );
                          } else {
                            showGtSnackBar(
                              context,
                              duration: const Duration(seconds: 2),
                              tone: res.isRemoved
                                  ? GtSnackTone.neutral
                                  : (res.userVote == -1
                                      ? GtSnackTone.danger
                                      : GtSnackTone.verified),
                              message: res.isRemoved
                                  ? 'Vote removed'
                                  : (res.userVote == 1
                                      ? 'Verified (+20 XP)'
                                      : 'Disputed (+20 XP)'),
                            );
                          }
                        },
                        onPollVote: (optId) {
                          final res = appState.votePoll(
                            eventId: post.eventId,
                            postId: post.id,
                            optionId: optId,
                            userLocation: userLoc,
                          );
                          if (!res.allowed) {
                            if (event != null) {
                              VerificationRestrictedSheet.show(
                                context,
                                event: event,
                                distanceMeters:
                                    res.distanceMeters ?? event.distanceFromUser(userLoc),
                                customTitle: 'On-Site Only',
                                customMessage:
                                    'Only people inside ${event.tagName} (${event.formattedRadius}) can vote in polls.',
                                onOpenComments: () =>
                                    CommentsSheet.show(context, event, post),
                              );
                            } else {
                              showGtSnackBar(
                                context,
                                message: res.message ?? 'Move inside zone to vote.',
                                tone: GtSnackTone.danger,
                              );
                            }
                          } else {
                            showGtSnackBar(
                              context,
                              duration: const Duration(seconds: 2),
                              tone: GtSnackTone.verified,
                              message: res.isChanged
                                  ? 'Vote updated'
                                  : 'Vote recorded (+15 XP)',
                            );
                          }
                        },
                        onOpenComments: () {
                          if (event != null) {
                            CommentsSheet.show(context, event, post);
                          }
                        },
                      ),
                    );
                  },
                  childCount: trendingPosts.length,
                ),
              ),
          ],

          const SliverToBoxAdapter(child: SizedBox(height: 96)),
        ],
      ),
    );
  }

  Widget _buildSearchResults(
    BuildContext context,
    AppState appState,
    List<EventModel> matchingTags,
    List<JournalistModel> matchingJournalists,
  ) {
    final palette = context.gt;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GtUnderlineTabs(
          labels: [
            'All (${matchingTags.length + matchingJournalists.length})',
            'Tags (${matchingTags.length})',
            'People (${matchingJournalists.length})',
          ],
          selectedIndex: _searchFilterTab,
          onChanged: (idx) => setState(() => _searchFilterTab = idx),
        ),
        if (matchingTags.isEmpty && matchingJournalists.isEmpty)
          const GtEmptyState(
            icon: Icons.search_off_rounded,
            title: 'No results',
            subtitle: 'Try another keyword, city, or handle.',
          ),
        if ((_searchFilterTab == 0 || _searchFilterTab == 1) && matchingTags.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Semantics(
              header: true,
              child: Text(
                'Tags',
                style: TextStyle(
                  color: palette.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          ...matchingTags.map((tag) => _buildTagResultRow(context, tag)),
        ],
        if ((_searchFilterTab == 0 || _searchFilterTab == 2) &&
            matchingJournalists.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Semantics(
              header: true,
              child: Text(
                'People',
                style: TextStyle(
                  color: palette.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          ...matchingJournalists.map((j) => _buildJournalistResultRow(context, appState, j)),
        ],
      ],
    );
  }

  Widget _buildTagResultRow(BuildContext context, EventModel tag) {
    final palette = context.gt;

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => EventDetailScreen(eventId: tag.id),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: palette.surface,
          border: Border(bottom: BorderSide(color: palette.divider)),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: palette.accentSoft,
                borderRadius: BorderRadius.circular(GtPrimitives.radiusSm),
              ),
              child: Icon(Icons.tag_rounded, color: palette.accent, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tag.tagName,
                    style: TextStyle(
                      color: palette.accent,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${tag.title} · ${tag.cleanLocation} · ${tag.totalPosts} posts',
                    style: TextStyle(color: palette.textSecondary, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, color: palette.textMuted, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildJournalistResultRow(
    BuildContext context,
    AppState appState,
    JournalistModel journalist,
  ) {
    final palette = context.gt;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(bottom: BorderSide(color: palette.divider)),
      ),
      child: Row(
        children: [
          UserAvatarWidget(
            avatarUrl: journalist.avatarUrl,
            radius: 20,
            name: journalist.name,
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
                        journalist.name,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${journalist.trustScore}%',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: palette.verified,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${journalist.handle} · ${journalist.organization}',
                  style: TextStyle(color: palette.textSecondary, fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              backgroundColor: journalist.isFollowed ? palette.surfaceSubtle : palette.ink,
              foregroundColor: journalist.isFollowed ? palette.textPrimary : palette.onInk,
              side: BorderSide(
                color: journalist.isFollowed ? palette.border : palette.ink,
              ),
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            ),
            onPressed: () => appState.toggleFollowJournalist(journalist.id),
            child: Text(
              journalist.isFollowed ? 'Following' : 'Follow',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
