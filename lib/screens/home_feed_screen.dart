import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/event_model.dart';
import '../models/user_model.dart';
import '../providers/app_state.dart';
import '../providers/location_service.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../widgets/post/post_card.dart';
import '../widgets/post/verification_restricted_sheet.dart';
import '../widgets/common/live_location_tags_slider.dart';
import '../widgets/common/minimal_widgets.dart';
import '../widgets/common/safe_image.dart';
import 'comments_sheet.dart';
import 'create_post_screen.dart';
import 'map_explorer_screen.dart';
import 'alerts_screen.dart';
import 'profile_screen.dart';

class HomeFeedScreen extends StatefulWidget {
  const HomeFeedScreen({super.key});

  @override
  State<HomeFeedScreen> createState() => _HomeFeedScreenState();
}

class _HomeFeedScreenState extends State<HomeFeedScreen> {
  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final appState = context.watch<AppState>();
    final locationService = context.watch<LocationService>();
    final userLoc = locationService.currentLocation;

    final eventsUserIsInside = appState.getEventsUserIsInside(userLoc);
    if (appState.selectedEventId != null) {
      final selectedIdx =
          eventsUserIsInside.indexWhere((e) => e.id == appState.selectedEventId);
      if (selectedIdx > 0) {
        final selected = eventsUserIsInside.removeAt(selectedIdx);
        eventsUserIsInside.insert(0, selected);
      }
    }

    final homePosts = appState.getHomePosts();
    final followedProfiles = appState.getFollowedProfiles();
    final hasUnreadAlerts = appState.alerts.any((a) => !a.isRead);

    return Scaffold(
      backgroundColor: palette.surface,
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            appState.loadRemoteDatabaseData(),
            locationService.refreshPhysicalLocation(),
          ]);
        },
        color: palette.accent,
        child: CustomScrollView(
          slivers: [
            // Clean minimal top bar
            SliverToBoxAdapter(
              child: _buildMinimalHeader(
                context,
                appState: appState,
                locationService: locationService,
                eventsUserIsInside: eventsUserIsInside,
                hasUnreadAlerts: hasUnreadAlerts,
              ),
            ),

            // Compact on-site banner when inside a zone
            if (eventsUserIsInside.isNotEmpty)
              SliverToBoxAdapter(
                child: ResponsiveContainer(
                  maxWidth: 780,
                  child: LiveLocationTagsSlider(events: eventsUserIsInside),
                ),
              ),

            // Unlocked achievement banner
            if (appState.recentlyUnlockedAchievement != null)
              SliverToBoxAdapter(
                child: ResponsiveContainer(
                  maxWidth: 780,
                  child: _buildAchievementToast(context, appState),
                ),
              ),

            // Primary underline tabs
            SliverToBoxAdapter(
              child: ResponsiveContainer(
                maxWidth: 780,
                child: _buildFeedFilterTabs(context, appState),
              ),
            ),

            // Single contextual quick-filter strip (replaces 3 stacked bars)
            SliverToBoxAdapter(
              child: ResponsiveContainer(
                maxWidth: 780,
                child: _buildContextualFilterStrip(
                  context,
                  appState: appState,
                  followedProfiles: followedProfiles,
                ),
              ),
            ),

            // Active contributor / tag filter chip
            if (appState.homeWriterFilterId != null || appState.homeTagFilter != null)
              SliverToBoxAdapter(
                child: ResponsiveContainer(
                  maxWidth: 780,
                  child: _buildActiveFilterBanner(context, appState),
                ),
              ),

            // Feed stream or empty state
            if (homePosts.isEmpty)
              SliverToBoxAdapter(
                child: ResponsiveContainer(
                  maxWidth: 780,
                  child: _buildEmptyFeedState(context, appState),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final post = homePosts[index];
                    final event = appState.getEventForPost(post);

                    return ResponsiveContainer(
                      maxWidth: 780,
                      child: PostCard(
                        post: post,
                        isInsideGeofence:
                            appState.isUserInsidePostGeofence(post, userLoc),
                        onVote: (direction) =>
                            _handleVote(context, appState, userLoc, post, direction),
                        onPollVote: (optId) =>
                            _handlePollVote(context, appState, userLoc, post, event, optId),
                        onOpenComments: () {
                          if (event != null) {
                            CommentsSheet.show(context, event, post);
                          }
                        },
                      ),
                    );
                  },
                  childCount: homePosts.length,
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 96)),
          ],
        ),
      ),
      floatingActionButton: eventsUserIsInside.isNotEmpty
          ? FloatingActionButton.extended(
              backgroundColor: palette.verified,
              foregroundColor: palette.onVerified,
              elevation: 1,
              icon: const Icon(Icons.edit_rounded, size: 19),
              label: const Text(
                'Report',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        CreatePostScreen(event: eventsUserIsInside.first),
                  ),
                );
              },
            )
          : null,
    );
  }

  Widget _buildMinimalHeader(
    BuildContext context, {
    required AppState appState,
    required LocationService locationService,
    required List<EventModel> eventsUserIsInside,
    required bool hasUnreadAlerts,
  }) {
    final palette = context.gt;

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(bottom: BorderSide(color: palette.divider, width: 1)),
      ),
      child: SafeArea(
        bottom: false,
        child: ResponsiveContainer(
          maxWidth: 780,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: Image.asset(
                      'assets/images/logo.png',
                      width: 26,
                      height: 26,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'GroundTruth',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Map',
                  icon: Icon(Icons.map_outlined, color: palette.textPrimary, size: 21),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const MapExplorerScreen(),
                      ),
                    );
                  },
                ),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    IconButton(
                      tooltip: hasUnreadAlerts ? 'Alerts (unread)' : 'Alerts',
                      icon: Icon(Icons.notifications_none_rounded,
                          color: palette.textPrimary, size: 21),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const AlertsScreen()),
                        );
                      },
                    ),
                    if (hasUnreadAlerts)
                      Positioned(
                        right: 11,
                        top: 11,
                        child: ExcludeSemantics(
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: palette.danger,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeedFilterTabs(BuildContext context, AppState appState) {
    final active = appState.homeFeedFilter;
    final hasCustomFilter =
        appState.homeWriterFilterId != null || appState.homeTagFilter != null;

    final filters = [
      ('Interests', HomeFeedFilter.interests),
      ('Following', HomeFeedFilter.following),
      ('Trending', HomeFeedFilter.trending),
      ('All', HomeFeedFilter.all),
    ];

    final activeIdx = hasCustomFilter
        ? -1
        : filters.indexWhere((element) => element.$2 == active);

    return GtUnderlineTabs(
      labels: filters.map((e) => e.$1).toList(),
      selectedIndex: activeIdx,
      onChanged: (idx) {
        appState.setHomeWriterFilter(null);
        appState.setHomeTagFilter(null);
        appState.setHomeFeedFilter(filters[idx].$2);
      },
    );
  }

  /// Single adaptive horizontal chip strip depending on selected tab.
  Widget _buildContextualFilterStrip(
    BuildContext context, {
    required AppState appState,
    required List<UserModel> followedProfiles,
  }) {
    final palette = context.gt;
    final filter = appState.homeFeedFilter;

    if (filter == HomeFeedFilter.interests) {
      final topics = [
        (EventCategory.protest, 'Protests'),
        (EventCategory.naturalDisaster, 'Disasters'),
        (EventCategory.accident, 'Accidents'),
        (EventCategory.fire, 'Fires'),
        (EventCategory.weather, 'Weather'),
        (EventCategory.publicGathering, 'Gatherings'),
        (EventCategory.breakingNews, 'Breaking'),
      ];

      return Container(
        height: 54,
        decoration: BoxDecoration(
          color: palette.surface,
          border: Border(bottom: BorderSide(color: palette.divider, width: 1)),
        ),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: topics.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, idx) {
            final (cat, label) = topics[idx];
            return GtFilterChip(
              label: label,
              selected: appState.isInterestSelected(cat),
              onTap: () => appState.toggleInterest(cat),
            );
          },
        ),
      );
    }

    if (filter == HomeFeedFilter.following) {
      return Container(
        height: 54,
        decoration: BoxDecoration(
          color: palette.surface,
          border: Border(bottom: BorderSide(color: palette.divider, width: 1)),
        ),
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            GtFilterChip(
              label: 'Find People',
              icon: Icons.person_add_outlined,
              selected: false,
              onTap: () => _showDiscoverContributorsSheet(context, appState),
            ),
            ...followedProfiles.map((profile) {
              final isSel = appState.homeWriterFilterId == profile.id;
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: GtFilterChip(
                  label: profile.name.split(' ').first,
                  selected: isSel,
                  onTap: () => appState.setHomeWriterFilter(isSel ? null : profile.id),
                ),
              );
            }),
          ],
        ),
      );
    }

    // Trending / All: quick tag filter chips + People sheet shortcut
    final topTags = appState.events.take(6).toList();
    return Container(
      height: 54,
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(bottom: BorderSide(color: palette.divider, width: 1)),
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          ...topTags.map((ev) {
            final isSel =
                appState.homeTagFilter?.toLowerCase() == ev.tagName.toLowerCase();
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GtFilterChip(
                label: ev.tagName,
                selected: isSel,
                onTap: () => appState.setHomeTagFilter(isSel ? null : ev.tagName),
              ),
            );
          }),
          GtFilterChip(
            label: 'People',
            icon: Icons.people_outline_rounded,
            selected: false,
            onTap: () => _showDiscoverContributorsSheet(context, appState),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveFilterBanner(BuildContext context, AppState appState) {
    final palette = context.gt;
    String label = '';
    if (appState.homeWriterFilterId != null) {
      final writer = appState.getUserProfile(appState.homeWriterFilterId!);
      label = writer.name;
    } else if (appState.homeTagFilter != null) {
      label = appState.homeTagFilter!;
    }

    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        decoration: BoxDecoration(
          color: palette.accentSoft,
          border: Border(bottom: BorderSide(color: palette.accentBorder)),
        ),
        child: Row(
          children: [
            Icon(Icons.filter_alt_outlined, size: 15, color: palette.accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: palette.accent,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              tooltip: 'Clear filter',
              onPressed: () {
                appState.setHomeWriterFilter(null);
                appState.setHomeTagFilter(null);
              },
              icon: Icon(Icons.close_rounded, size: 18, color: palette.accent),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyFeedState(BuildContext context, AppState appState) {
    final isFollowingFilter = appState.homeFeedFilter == HomeFeedFilter.following;

    return GtEmptyState(
      icon: isFollowingFilter
          ? Icons.person_add_outlined
          : Icons.filter_list_off_rounded,
      title: isFollowingFilter ? 'Not following anyone' : 'No matching posts',
      subtitle: isFollowingFilter
          ? 'Follow writers to see their reports here.'
          : 'Try choosing more topics or show all posts.',
      action: isFollowingFilter
          ? ElevatedButton.icon(
              icon: const Icon(Icons.person_search_rounded, size: 16),
              label: const Text('Find People'),
              onPressed: () => _showDiscoverContributorsSheet(context, appState),
            )
          : ElevatedButton(
              onPressed: () {
                appState.setHomeWriterFilter(null);
                appState.setHomeTagFilter(null);
                appState.setHomeFeedFilter(HomeFeedFilter.all);
              },
              child: const Text('Show All'),
            ),
    );
  }

  void _handleVote(
    BuildContext context,
    AppState appState,
    dynamic userLoc,
    dynamic post,
    int direction,
  ) {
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
            : (res.userVote == -1 ? GtSnackTone.danger : GtSnackTone.verified),
        message: res.isRemoved
            ? 'Vote removed'
            : (res.userVote == 1 ? 'Verified (+20 XP)' : 'Disputed (+20 XP)'),
      );
    }
  }

  void _handlePollVote(
    BuildContext context,
    AppState appState,
    dynamic userLoc,
    dynamic post,
    EventModel? event,
    String optId,
  ) {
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
          distanceMeters: res.distanceMeters ?? event.distanceFromUser(userLoc),
          customTitle: 'On-Site Only',
          customMessage:
              'Only people inside ${event.tagName} (${event.formattedRadius}) can vote in polls.',
          onOpenComments: () => CommentsSheet.show(context, event, post),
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
        message: res.isChanged ? 'Vote updated' : 'Vote recorded (+15 XP)',
      );
    }
  }

  void _showDiscoverContributorsSheet(BuildContext context, AppState appState) {
    final currentUserId = appState.currentUser.id;
    final Map<String, UserModel> initialMap = {};
    for (final post in appState.allPosts) {
      final aId = post.authorId;
      if (aId.isNotEmpty &&
          aId != currentUserId &&
          !aId.startsWith('auth_') &&
          !aId.startsWith('seed_')) {
        if (!initialMap.containsKey(aId)) {
          initialMap[aId] = appState.getUserProfile(
            aId,
            fallbackName: post.authorName,
            fallbackAvatar: post.authorAvatar,
            fallbackTrustScore: post.authorTrustScore,
            isVerifiedJournalist: post.authorIsVerifiedJournalist,
          );
        }
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) {
        return _DiscoverContributorsModal(
          appState: appState,
          initialContributors: initialMap.values.toList(),
          modalContext: modalCtx,
        );
      },
    );
  }

  Widget _buildAchievementToast(BuildContext context, AppState appState) {
    final palette = context.gt;
    final ach = appState.recentlyUnlockedAchievement;
    if (ach == null) return const SizedBox.shrink();

    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: palette.warningSoft,
          borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
          border: Border.all(color: palette.warningBorder),
        ),
        child: Row(
          children: [
            Icon(ach.icon, size: 18, color: palette.warning),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Unlocked: ${ach.title} (+${ach.xpReward} XP)',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Dismiss',
              icon: Icon(Icons.close_rounded, size: 18, color: palette.warning),
              onPressed: () => appState.clearRecentAchievement(),
            ),
          ],
        ),
      ),
    );
  }
}

class _DiscoverContributorsModal extends StatefulWidget {
  final AppState appState;
  final List<UserModel> initialContributors;
  final BuildContext modalContext;

  const _DiscoverContributorsModal({
    required this.appState,
    required this.initialContributors,
    required this.modalContext,
  });

  @override
  State<_DiscoverContributorsModal> createState() =>
      _DiscoverContributorsModalState();
}

class _DiscoverContributorsModalState extends State<_DiscoverContributorsModal> {
  late List<UserModel> _contributors;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _contributors = List.from(widget.initialContributors);
    _loadRemoteUsers();
  }

  Future<void> _loadRemoteUsers() async {
    setState(() => _isLoading = true);
    try {
      final remoteUsers = await ApiService.searchUsers(
        '',
        token: widget.appState.authToken,
        followerId: widget.appState.currentUser.id,
      );

      if (mounted && remoteUsers != null) {
        final currentId = widget.appState.currentUser.id;
        final map = <String, UserModel>{};

        for (final u in remoteUsers) {
          if (u.id != currentId && !u.id.startsWith('auth_') && !u.id.startsWith('seed_')) {
            map[u.id] = u;
          }
        }

        for (final u in _contributors) {
          if (u.id != currentId && !u.id.startsWith('auth_') && !u.id.startsWith('seed_')) {
            map.putIfAbsent(u.id, () => u);
          }
        }

        setState(() {
          _contributors = map.values.toList();
          _isLoading = false;
        });
      } else if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;

    return GtSheetWrapper(
      height: MediaQuery.of(context).size.height * 0.72,
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 12),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'People',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  icon: Icon(Icons.close_rounded, color: palette.textSecondary),
                  onPressed: () => Navigator.of(widget.modalContext).pop(),
                ),
              ],
            ),
          ),
          if (_isLoading)
            LinearProgressIndicator(
              minHeight: 2,
              backgroundColor: Colors.transparent,
              color: palette.accent,
            ),
          Divider(height: 1, color: palette.divider),
          Expanded(
            child: _contributors.isEmpty && !_isLoading
                ? const GtEmptyState(
                    icon: Icons.people_outline_rounded,
                    title: 'No people yet',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    itemCount: _contributors.length,
                    separatorBuilder: (context, index) =>
                        Divider(height: 1, color: palette.divider),
                    itemBuilder: (context, idx) {
                      final contributor = _contributors[idx];
                      final isFollowing = widget.appState.isFollowing(contributor.id);

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: MergeSemantics(
                                child: Semantics(
                                  button: true,
                                  label:
                                      'Open ${contributor.name} profile, ${contributor.trustScore}% trust',
                                  child: InkWell(
                                    onTap: () {
                                      Navigator.of(widget.modalContext).pop();
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => ProfileScreen(
                                            userId: contributor.id,
                                            initialAuthorName: contributor.name,
                                            initialAuthorAvatar: contributor.avatarUrl,
                                            initialAuthorTrustScore: contributor.trustScore,
                                            isVerifiedJournalist: contributor.isJournalist,
                                          ),
                                        ),
                                      );
                                    },
                                    borderRadius: BorderRadius.circular(GtPrimitives.radiusSm),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(minHeight: 48),
                                      child: Row(
                                        children: [
                                          UserAvatarWidget(
                                            avatarUrl: contributor.avatarUrl,
                                            radius: 20,
                                            name: contributor.name,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  contributor.name,
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w700,
                                                    color: palette.textPrimary,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  '${contributor.trustScore}% trust · ${contributor.followersCount} followers',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: palette.textSecondary,
                                                    fontFeatures: const [
                                                      FontFeature.tabularFigures()
                                                    ],
                                                  ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () async {
                                await widget.appState.toggleFollowUser(
                                  contributor.id,
                                  userName: contributor.name,
                                  userAvatar: contributor.avatarUrl,
                                  userTrustScore: contributor.trustScore,
                                  isJournalist: contributor.isJournalist,
                                );
                                if (mounted) setState(() {});
                              },
                              style: OutlinedButton.styleFrom(
                                backgroundColor:
                                    isFollowing ? palette.surfaceSubtle : palette.ink,
                                foregroundColor:
                                    isFollowing ? palette.textPrimary : palette.onInk,
                                side: BorderSide(
                                  color: isFollowing ? palette.border : palette.ink,
                                ),
                                minimumSize: const Size(48, 48),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                              ),
                              child: Text(
                                isFollowing ? 'Following' : 'Follow',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
