import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/post_model.dart';
import '../../providers/app_state.dart';
import '../../providers/location_service.dart';
import '../../theme/app_colors.dart';
import '../common/minimal_widgets.dart';
import '../common/trust_badge.dart';
import '../common/safe_image.dart';
import 'voice_note_player.dart';
import 'poll_widget.dart';
import '../../screens/profile_screen.dart';
import '../../screens/event_detail_screen.dart';

/// Clean minimal post row with generous spacing, plain metadata, and uncluttered media.
class PostCard extends StatelessWidget {
  final PostModel post;
  final bool? isInsideGeofence;
  final bool? isOwnPost;
  final Function(int direction) onVote;
  final Function(String optionId)? onPollVote;
  final VoidCallback onOpenComments;
  final bool showTagName;

  const PostCard({
    super.key,
    required this.post,
    this.isInsideGeofence,
    this.isOwnPost,
    required this.onVote,
    this.onPollVote,
    required this.onOpenComments,
    this.showTagName = true,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final appState = context.watch<AppState>();
    final locationService = context.watch<LocationService>();

    final effectiveIsOwn = isOwnPost ?? (post.authorId == appState.currentUser.id);
    final isGeofenceAllowed = isInsideGeofence ??
        appState.isUserInsidePostGeofence(post, locationService.currentLocation);
    final bool canVote = isGeofenceAllowed && !effectiveIsOwn;

    final timeStr = _formatTimestamp(post.createdAt);
    final targetEvent = appState.getEventForPost(post);

    final rawLocation = post.locationDisplayName.trim();
    final locationText = (rawLocation.isEmpty ||
            rawLocation.toLowerCase().contains('verified ground') ||
            rawLocation.toLowerCase().contains('gps verified'))
        ? (targetEvent?.cleanLocation ?? '')
        : rawLocation;

    String? resolvedTagName;
    if (showTagName) {
      resolvedTagName = targetEvent?.tagName ?? post.tagName;
      if (resolvedTagName != null && resolvedTagName.isNotEmpty) {
        resolvedTagName =
            resolvedTagName.startsWith('#') ? resolvedTagName : '#$resolvedTagName';
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(bottom: BorderSide(color: palette.divider, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Avatar + Author + Time + Follow + Trust
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              UserAvatarWidget(
                avatarUrl: post.authorAvatar,
                radius: 18,
                name: post.authorName,
                onTap: () => _openAuthorProfile(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  button: true,
                  excludeSemantics: true,
                  label:
                      'Open ${post.authorName} profile${post.authorIsVerifiedJournalist ? ', Verified Press' : ''}, $timeStr',
                  child: InkWell(
                    onTap: () => _openAuthorProfile(context),
                    borderRadius: BorderRadius.circular(GtPrimitives.radiusSm),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  post.authorName,
                                  style: TextStyle(
                                    color: palette.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.15,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (post.authorIsVerifiedJournalist) ...[
                                const SizedBox(width: 4),
                                Icon(Icons.verified_rounded,
                                    size: 14, color: palette.accent),
                              ],
                              const SizedBox(width: 6),
                              Text(
                                '· $timeStr',
                                style: TextStyle(
                                  color: palette.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          if (locationText.isNotEmpty)
                            Text(
                              locationText,
                              style: TextStyle(
                                color: palette.textMuted,
                                fontSize: 11.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (post.authorId != appState.currentUser.id)
                _buildFollowButton(context, appState),
              const SizedBox(width: 4),
              TrustBadge(confidenceScore: post.verification.confidenceScore),
            ],
          ),

          if (showTagName && resolvedTagName != null) ...[
            const SizedBox(height: 2),
            Semantics(
              button: targetEvent != null,
              excludeSemantics: true,
              label: targetEvent != null
                  ? 'Open event $resolvedTagName'
                  : resolvedTagName,
              child: InkWell(
                onTap: targetEvent != null
                    ? () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                EventDetailScreen(eventId: targetEvent.id),
                          ),
                        );
                      }
                    : null,
                borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: targetEvent != null ? 48 : 0,
                    minHeight: targetEvent != null ? 48 : 0,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    widthFactor: 1.0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: palette.accentSoft,
                        borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
                      ),
                      child: Text(
                        resolvedTagName,
                        style: TextStyle(
                          color: palette.accent,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 8),

          // Body copy
          Text(
            post.content,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 15,
              height: 1.5,
            ),
          ),

          // Clean media attachments (no overlaid labels)
          if (post.type == PostType.photo && post.mediaUrl != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
              child: SafeImageWidget(
                urlOrData: post.mediaUrl!,
                height: 210,
                width: double.infinity,
                fit: BoxFit.cover,
                semanticLabel: 'Photo attached by ${post.authorName}',
              ),
            ),
          ],
          if (post.type == PostType.video && post.videoThumbnailUrl != null) ...[
            const SizedBox(height: 12),
            _buildVideoAttachment(context),
          ],
          if (post.type == PostType.voiceNote &&
              post.audioDurationSeconds != null) ...[
            const SizedBox(height: 12),
            VoiceNotePlayer(
              durationSeconds: post.audioDurationSeconds!,
              waveform: post.waveform,
            ),
          ],
          if (post.type == PostType.poll && post.pollOptions != null) ...[
            const SizedBox(height: 12),
            PollWidget(
              options: post.pollOptions!,
              userVotedOptionId: post.userVotedPollOptionId,
              isInsideGeofence: isGeofenceAllowed,
              isOwnPost: effectiveIsOwn,
              onVote: onPollVote ?? (_) {},
            ),
          ],

          const SizedBox(height: 8),

          // Clean minimal footer action bar
          Row(
            children: [
              _buildVoteButton(
                context,
                isUp: true,
                canVote: canVote,
                isOwn: effectiveIsOwn,
                isActive: post.userVote == 1,
                countText: '${post.score}',
                onTap: () => onVote(1),
              ),
              const SizedBox(width: 4),
              _buildVoteButton(
                context,
                isUp: false,
                canVote: canVote,
                isOwn: effectiveIsOwn,
                isActive: post.userVote == -1,
                onTap: () => onVote(-1),
              ),
              if (!canVote && !effectiveIsOwn) ...[
                const SizedBox(width: 6),
                Icon(Icons.lock_outline_rounded, size: 13, color: palette.textMuted),
              ],
              const Spacer(),
              Semantics(
                button: true,
                excludeSemantics: true,
                label: 'Comments, ${post.commentsCount}',
                child: InkWell(
                  onTap: onOpenComments,
                  borderRadius: BorderRadius.circular(GtPrimitives.radiusSm),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.chat_bubble_outline_rounded,
                              size: 16, color: palette.textSecondary),
                          const SizedBox(width: 6),
                          Text(
                            '${post.commentsCount}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: palette.textSecondary,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFollowButton(BuildContext context, AppState appState) {
    final palette = context.gt;
    final isFollowed = appState.isFollowing(post.authorId);

    return Semantics(
      button: true,
      toggled: isFollowed,
      excludeSemantics: true,
      label: isFollowed ? 'Following ${post.authorName}' : 'Follow ${post.authorName}',
      child: InkWell(
        onTap: () async {
          final nowFollowing = await appState.toggleFollowUser(
            post.authorId,
            userName: post.authorName,
            userAvatar: post.authorAvatar,
            userTrustScore: post.authorTrustScore,
            isJournalist: post.authorIsVerifiedJournalist,
          );
          if (context.mounted) {
            showGtSnackBar(
              context,
              message: nowFollowing
                  ? 'Following ${post.authorName}'
                  : 'Unfollowed ${post.authorName}',
              tone: nowFollowing ? GtSnackTone.verified : GtSnackTone.neutral,
              duration: const Duration(seconds: 2),
            );
          }
        },
        borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(
            widthFactor: 1.0,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                isFollowed ? 'Following' : 'Follow',
                style: TextStyle(
                  color: isFollowed ? palette.verified : palette.accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVoteButton(
    BuildContext context, {
    required bool isUp,
    required bool canVote,
    required bool isOwn,
    required bool isActive,
    String? countText,
    required VoidCallback onTap,
  }) {
    final palette = context.gt;
    final activeColor = isUp ? palette.verified : palette.danger;
    final iconColor = !canVote
        ? palette.textMuted
        : (isActive ? activeColor : palette.textSecondary);
    final labelText = isOwn
        ? (isUp ? 'Verify disabled on own post' : 'Dispute disabled on own post')
        : (canVote
            ? (isUp
                ? (isActive ? 'Remove verify' : 'Verify true')
                : (isActive ? 'Remove dispute' : 'Dispute'))
            : 'Locked outside zone');

    return Semantics(
      button: true,
      enabled: canVote,
      toggled: isActive,
      excludeSemantics: true,
      label: countText != null ? '$labelText, score $countText' : labelText,
      child: Tooltip(
        message: labelText,
        child: InkWell(
          onTap: canVote ? onTap : null,
          borderRadius: BorderRadius.circular(GtPrimitives.radiusSm),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isUp ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                    size: 17,
                    color: iconColor,
                  ),
                  if (countText != null) ...[
                    const SizedBox(width: 4),
                    Text(
                      countText,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: !canVote
                            ? palette.textMuted
                            : (isActive
                                ? activeColor
                                : (post.userVote == -1
                                    ? palette.danger
                                    : palette.textPrimary)),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openAuthorProfile(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProfileScreen(
          userId: post.authorId,
          initialAuthorName: post.authorName,
          initialAuthorAvatar: post.authorAvatar,
          initialAuthorTrustScore: post.authorTrustScore,
          isVerifiedJournalist: post.authorIsVerifiedJournalist,
        ),
      ),
    );
  }

  Widget _buildVideoAttachment(BuildContext context) {
    final palette = context.gt;
    return Semantics(
      label: 'Video from ${post.authorName}',
      container: true,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SafeImageWidget(
              urlOrData: post.videoThumbnailUrl!,
              height: 210,
              width: double.infinity,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
            ExcludeSemantics(
              child: Container(
                height: 210,
                width: double.infinity,
                color: Colors.black.withValues(alpha: 0.2),
              ),
            ),
            ExcludeSemantics(
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: palette.heroSurface.withValues(alpha: 0.85),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 28),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return DateFormat('MMM d').format(dt);
  }
}
