import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/event_model.dart';
import '../models/post_model.dart';
import '../providers/app_state.dart';
import '../providers/location_service.dart';
import '../theme/app_colors.dart';
import '../utils/geofence_math.dart';
import '../widgets/post/post_card.dart';
import '../widgets/post/verification_restricted_sheet.dart';
import '../widgets/common/minimal_widgets.dart';
import 'comments_sheet.dart';
import 'create_post_screen.dart';

class EventDetailScreen extends StatefulWidget {
  final String eventId;

  const EventDetailScreen({super.key, required this.eventId});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  int _selectedTabIndex = 0;
  final List<String> _tabs = ['All', 'Photos', 'Videos', 'Polls'];

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final appState = context.watch<AppState>();
    final locationService = context.watch<LocationService>();
    final userLoc = locationService.currentLocation;

    EventModel? event;
    try {
      event = appState.events.firstWhere((e) => e.id == widget.eventId);
    } catch (_) {
      event = appState.events.isNotEmpty ? appState.events.first : null;
    }

    if (event == null) {
      return Scaffold(
        backgroundColor: palette.surface,
        appBar: AppBar(),
        body: const GtEmptyState(
          icon: Icons.tag_rounded,
          title: 'Zone not found',
        ),
      );
    }

    final bool isUserInside = event.isUserInside(userLoc);
    final double distanceMeters = event.distanceFromUser(userLoc);

    final allPosts = appState.getPostsForEvent(event.id);
    List<PostModel> displayPosts = allPosts;

    if (_selectedTabIndex == 1) {
      displayPosts = allPosts.where((p) => p.type == PostType.photo).toList();
    } else if (_selectedTabIndex == 2) {
      displayPosts = allPosts.where((p) => p.type == PostType.video).toList();
    } else if (_selectedTabIndex == 3) {
      displayPosts = allPosts.where((p) => p.type == PostType.poll).toList();
    }

    final metaParts = <String>[
      if (event.cleanLocation.isNotEmpty) event.cleanLocation,
      event.formattedRadius,
      '${event.totalPosts} posts',
      '${event.activeContributors} witnesses',
    ];

    return Scaffold(
      backgroundColor: palette.surface,
      body: CustomScrollView(
        slivers: [
          // Clean minimal event header
          SliverToBoxAdapter(
            child: Container(
              color: palette.surface,
              child: SafeArea(
                bottom: false,
                child: ResponsiveContainer(
                  maxWidth: 780,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 6, 16, 4),
                        child: Row(
                          children: [
                            IconButton(
                              tooltip: 'Back',
                              icon: Icon(Icons.arrow_back_rounded,
                                  color: palette.textPrimary),
                              onPressed: () => Navigator.pop(context),
                            ),
                            Expanded(
                              child: Text(
                                event.tagName,
                                style: TextStyle(
                                  color: palette.accent,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            GtStatusChip(
                              label: isUserInside
                                  ? 'On-site'
                                  : '${GeofenceMath.formatDistance(distanceMeters)} away',
                              icon: isUserInside
                                  ? Icons.my_location_rounded
                                  : Icons.lock_outline_rounded,
                              foreground:
                                  isUserInside ? palette.verified : palette.textSecondary,
                              background: isUserInside
                                  ? palette.verifiedSoft
                                  : palette.surfaceSubtle,
                              borderColor:
                                  isUserInside ? palette.verifiedBorder : palette.border,
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                event.title,
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4,
                                  height: 1.25,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              metaParts.join(' · '),
                              style: TextStyle(
                                color: palette.textSecondary,
                                fontSize: 12.5,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: palette.divider),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Filter tabs
          SliverToBoxAdapter(
            child: ResponsiveContainer(
              maxWidth: 780,
              child: GtUnderlineTabs(
                labels: _tabs,
                selectedIndex: _selectedTabIndex,
                onChanged: (idx) => setState(() => _selectedTabIndex = idx),
              ),
            ),
          ),

          if (displayPosts.isEmpty)
            SliverToBoxAdapter(
              child: ResponsiveContainer(
                maxWidth: 780,
                child: GtEmptyState(
                  icon: Icons.rate_review_outlined,
                  title: 'No ${_tabs[_selectedTabIndex].toLowerCase()} yet',
                  subtitle: isUserInside
                      ? 'You are inside this zone.'
                      : 'Posts are restricted to people inside ${event.formattedRadius}.',
                  action: isUserInside
                      ? ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: palette.verified,
                            foregroundColor: palette.onVerified,
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => CreatePostScreen(
                                  event: event!,
                                  initialType: _selectedTabIndex == 3
                                      ? PostType.poll
                                      : PostType.text,
                                ),
                              ),
                            );
                          },
                          icon: Icon(
                            _selectedTabIndex == 3
                                ? Icons.how_to_vote_outlined
                                : Icons.edit_rounded,
                            size: 17,
                          ),
                          label: Text(_selectedTabIndex == 3 ? 'Create Poll' : 'Add Report'),
                        )
                      : null,
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final post = displayPosts[index];
                  return ResponsiveContainer(
                    maxWidth: 780,
                    child: PostCard(
                      post: post,
                      showTagName: false,
                      isInsideGeofence: isUserInside,
                      onVote: (direction) {
                        final res = appState.votePost(
                          eventId: event!.id,
                          postId: post.id,
                          direction: direction,
                          userLocation: userLoc,
                        );
                        if (!res.allowed) {
                          showGtSnackBar(
                            context,
                            tone: GtSnackTone.danger,
                            message: res.message ?? 'Move inside zone to vote.',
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
                        if (!isUserInside) {
                          VerificationRestrictedSheet.show(
                            context,
                            event: event!,
                            distanceMeters: event.distanceFromUser(userLoc),
                            customTitle: 'On-Site Only',
                            customMessage:
                                'Only people inside ${event.tagName} (${event.formattedRadius}) can vote in polls.',
                            onOpenComments: () => CommentsSheet.show(context, event!, post),
                          );
                          return;
                        }
                        final res = appState.votePoll(
                          eventId: event!.id,
                          postId: post.id,
                          optionId: optId,
                          userLocation: userLoc,
                        );
                        if (res.allowed) {
                          showGtSnackBar(
                            context,
                            duration: const Duration(seconds: 2),
                            tone: GtSnackTone.verified,
                            message: res.isChanged
                                ? 'Vote updated'
                                : 'Vote recorded (+15 XP)',
                          );
                        } else {
                          showGtSnackBar(
                            context,
                            tone: GtSnackTone.danger,
                            message: res.message ?? 'Could not record vote.',
                          );
                        }
                      },
                      onOpenComments: () => CommentsSheet.show(context, event!, post),
                    ),
                  );
                },
                childCount: displayPosts.length,
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 96)),
        ],
      ),
      floatingActionButton: isUserInside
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
                    builder: (context) => CreatePostScreen(event: event!),
                  ),
                );
              },
            )
          : null,
    );
  }
}
