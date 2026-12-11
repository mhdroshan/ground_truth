import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/achievement_model.dart';
import '../models/post_model.dart';
import '../models/event_model.dart';
import '../models/user_model.dart';
import '../providers/app_state.dart';
import '../providers/location_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common/minimal_widgets.dart';
import '../widgets/common/safe_image.dart';
import '../widgets/post/poll_widget.dart';
import '../widgets/post/verification_restricted_sheet.dart';
import 'settings_screen.dart';
import 'create_tag_screen.dart';
import 'comments_sheet.dart';
import 'event_detail_screen.dart';
import 'login_screen.dart';
import 'edit_personal_info_screen.dart';

class ProfileScreen extends StatefulWidget {
  final String? userId;
  final UserModel? initialUser;
  final String? initialAuthorName;
  final String? initialAuthorAvatar;
  final int? initialAuthorTrustScore;
  final bool? isVerifiedJournalist;

  const ProfileScreen({
    super.key,
    this.userId,
    this.initialUser,
    this.initialAuthorName,
    this.initialAuthorAvatar,
    this.initialAuthorTrustScore,
    this.isVerifiedJournalist,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _selectedMainTab = 0; // 0: Posts, 1: Badges
  int _selectedFilterIndex = 0; // 0: All, 1: Unlocked, 2: In Progress
  final List<String> _filterTabs = ['All', 'Unlocked', 'In Progress'];

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return '$count';
  }

  void _showFollowingModal(BuildContext context, AppState appState, bool isSelf) {
    final palette = context.gt;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final liveFollowed = appState.getFollowedProfiles();
            return GtSheetWrapper(
              maxHeight: MediaQuery.of(context).size.height * 0.72,
              padding: const EdgeInsets.fromLTRB(0, 12, 0, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Following (${liveFollowed.length})',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          icon: Icon(Icons.close_rounded, color: palette.textSecondary),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: palette.divider),
                  if (liveFollowed.isEmpty)
                    const GtEmptyState(
                      icon: Icons.people_outline_rounded,
                      title: 'Not following anyone',
                      subtitle: 'Tap Follow on any post to add people here.',
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                        itemCount: liveFollowed.length,
                        separatorBuilder: (context, index) =>
                            Divider(height: 12, color: palette.divider),
                        itemBuilder: (context, index) {
                          final p = liveFollowed[index];
                          final isFollowing = appState.isFollowing(p.id);
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                UserAvatarWidget(
                                  avatarUrl: p.avatarUrl,
                                  radius: 20,
                                  name: p.name,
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
                                              p.name,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14,
                                                color: palette.textPrimary,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (p.isJournalist) ...[
                                            const SizedBox(width: 4),
                                            Icon(Icons.verified_rounded,
                                                size: 14, color: palette.accent),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${p.handle} · ${p.trustScore}%',
                                        style: TextStyle(
                                          color: palette.textSecondary,
                                          fontSize: 12,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures()
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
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
                                  onPressed: () async {
                                    await appState.toggleFollowUser(
                                      p.id,
                                      userName: p.name,
                                      userAvatar: p.avatarUrl,
                                    );
                                    setModalState(() {});
                                  },
                                  child: Text(
                                    isFollowing ? 'Following' : 'Follow',
                                    style: const TextStyle(
                                        fontSize: 12, fontWeight: FontWeight.w600),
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
          },
        );
      },
    );
  }

  void _showFollowersModal(BuildContext context, UserModel user, bool isSelf) {
    final palette = context.gt;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return GtSheetWrapper(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: palette.surfaceSubtle,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.people_outline_rounded,
                    size: 26, color: palette.textPrimary),
              ),
              const SizedBox(height: 14),
              Semantics(
                header: true,
                child: Text(
                  '${_formatCount(user.followersCount)} Followers',
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isSelf
                    ? 'People tracking your on-site reports.'
                    : '${user.name} has ${_formatCount(user.followersCount)} followers.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: double.infinity, minHeight: 48),
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAchievementDetails(BuildContext context, AchievementModel ach) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _buildAchievementModal(context, ach),
    );
  }

  Widget _buildAchievementModal(BuildContext context, AchievementModel ach) {
    final palette = context.gt;

    return GtSheetWrapper(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: ach.tier.badgeBackgroundColor,
              shape: BoxShape.circle,
              border: Border.all(color: ach.tier.primaryColor, width: 1.5),
            ),
            child: Icon(ach.icon, size: 30, color: ach.tier.primaryColor),
          ),
          const SizedBox(height: 14),
          Text(
            ach.title,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            ach.description,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: palette.surfaceSubtle,
              borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
              border: Border.all(color: palette.border),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      ach.isUnlocked ? 'Unlocked' : 'Progress',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: ach.isUnlocked ? palette.verified : palette.textSecondary,
                      ),
                    ),
                    Text(
                      '${ach.currentProgress}/${ach.maxProgress} · +${ach.xpReward} XP',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: ach.progressFraction,
                    minHeight: 5,
                    backgroundColor: palette.surface,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      ach.isUnlocked ? palette.verified : palette.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  ach.howToEarn,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: double.infinity, minHeight: 48),
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final appState = context.watch<AppState>();
    final locationService = context.watch<LocationService>();

    final isSelf = widget.userId == null ||
        widget.userId == appState.currentUser.id ||
        (widget.initialAuthorName != null &&
            widget.initialAuthorName == appState.currentUser.name);

    final user = isSelf
        ? appState.currentUser
        : appState.getUserProfile(
            widget.userId!,
            fallbackName: widget.initialAuthorName,
            fallbackAvatar: widget.initialAuthorAvatar,
            fallbackTrustScore: widget.initialAuthorTrustScore,
            isVerifiedJournalist: widget.isVerifiedJournalist,
          );

    final achievements = user.achievements.isNotEmpty
        ? user.achievements
        : appState.currentUser.achievements;
    final posts = isSelf
        ? appState.getMyWrittenPosts()
        : appState.getPostsByAuthor(user.id, authorName: user.name);

    final filteredAchievements = achievements.where((ach) {
      if (_selectedFilterIndex == 1) return ach.isUnlocked;
      if (_selectedFilterIndex == 2) return !ach.isUnlocked;
      return true;
    }).toList();

    final unlockedCount = achievements.where((a) => a.isUnlocked).length;

    return Scaffold(
      backgroundColor: palette.surface,
      body: CustomScrollView(
        slivers: [
          // Clean minimal profile header
          SliverToBoxAdapter(
            child: Container(
              color: palette.surface,
              child: SafeArea(
                bottom: false,
                child: ResponsiveContainer(
                  maxWidth: 780,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top bar
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                        child: Row(
                          children: [
                            if (!isSelf)
                              IconButton(
                                tooltip: 'Back',
                                icon: Icon(Icons.arrow_back_rounded,
                                    color: palette.textPrimary),
                                onPressed: () => Navigator.pop(context),
                              )
                            else
                              const SizedBox(width: 8),
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: Text(
                                  isSelf ? 'Profile' : user.name,
                                  style: TextStyle(
                                    color: palette.textPrimary,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.35,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            if (isSelf) ...[
                              if (!appState.isLoggedIn)
                                TextButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (context) => const LoginScreen()),
                                    );
                                  },
                                  child: const Text('Log In'),
                                )
                              else
                                IconButton(
                                  icon: Icon(Icons.logout_rounded,
                                      color: palette.danger, size: 20),
                                  tooltip: 'Log Out',
                                  onPressed: () {
                                    appState.logout();
                                    showGtSnackBar(
                                      context,
                                      message: 'Logged out',
                                    );
                                  },
                                ),
                              IconButton(
                                tooltip: 'Settings',
                                icon: Icon(Icons.tune_rounded,
                                    color: palette.textPrimary, size: 21),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) => const SettingsScreen()),
                                  );
                                },
                              ),
                            ] else
                              IconButton(
                                icon: Icon(
                                  appState.isFollowing(user.id)
                                      ? Icons.check_circle_rounded
                                      : Icons.person_add_outlined,
                                  color: appState.isFollowing(user.id)
                                      ? palette.verified
                                      : palette.textPrimary,
                                  size: 21,
                                ),
                                tooltip: appState.isFollowing(user.id)
                                    ? 'Following'
                                    : 'Follow',
                                onPressed: () => appState.toggleFollowUser(
                                  user.id,
                                  userName: user.name,
                                  userAvatar: user.avatarUrl,
                                  userTrustScore: user.trustScore,
                                  isJournalist: user.isJournalist,
                                ),
                              ),
                          ],
                        ),
                      ),

                      if (isSelf && !appState.isLoggedIn)
                        Container(
                          margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                          padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                          decoration: BoxDecoration(
                            color: palette.surfaceSubtle,
                            borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
                            border: Border.all(color: palette.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Browsing as guest',
                                  style: TextStyle(
                                    color: palette.textSecondary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) => const LoginScreen()),
                                  );
                                },
                                child: const Text('Log In', style: TextStyle(fontSize: 12.5)),
                              ),
                            ],
                          ),
                        ),

                      // Identity section
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Semantics(
                              button: isSelf,
                              label: isSelf
                                  ? 'Edit profile photo for ${user.name}'
                                  : '${user.name} avatar',
                              excludeSemantics: isSelf,
                              child: InkWell(
                                onTap: isSelf
                                    ? () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                const EditPersonalInfoScreen(),
                                          ),
                                        );
                                      }
                                    : null,
                                customBorder: const CircleBorder(),
                                child: Stack(
                                  children: [
                                    UserAvatarWidget(
                                      avatarUrl: user.avatarUrl,
                                      radius: 34,
                                      name: user.name,
                                    ),
                                    if (isSelf)
                                      Positioned(
                                        bottom: 0,
                                        right: 0,
                                        child: ExcludeSemantics(
                                          child: Container(
                                            padding: const EdgeInsets.all(5),
                                            decoration: BoxDecoration(
                                              color: palette.ink,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                  color: palette.surface, width: 1.5),
                                            ),
                                            child: Icon(Icons.camera_alt_rounded,
                                                size: 11, color: palette.onInk),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Semantics(
                                    header: true,
                                    child: Text(
                                      user.name,
                                      style: TextStyle(
                                        color: palette.textPrimary,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.35,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${user.handle} · Level ${user.level}',
                                    style: TextStyle(
                                      color: palette.textSecondary,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (locationService.hasRealGpsFix) ...[
                                    const SizedBox(height: 6),
                                    Wrap(
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      spacing: 6,
                                      runSpacing: 4,
                                      children: [
                                        Icon(Icons.location_on_rounded,
                                            size: 13, color: palette.verified),
                                        Text(
                                          locationService.displayLocationName,
                                          style: TextStyle(
                                            color: palette.verified,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: palette.verifiedSoft,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            '±${locationService.gpsAccuracyMeters.toStringAsFixed(0)}m',
                                            style: TextStyle(
                                              color: palette.verified,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures()
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (user.bio.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: Text(
                            user.bio,
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 13,
                              height: 1.45,
                            ),
                          ),
                        ),

                      // Unified 4-metric strip
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(color: palette.divider),
                            bottom: BorderSide(color: palette.divider),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Semantics(
                                button: true,
                                label: '${_formatCount(user.followersCount)} followers',
                                excludeSemantics: true,
                                child: InkWell(
                                  onTap: () => _showFollowersModal(context, user, isSelf),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(minHeight: 48),
                                    child: GtStatMetric(
                                      label: 'Followers',
                                      value: _formatCount(user.followersCount),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Container(width: 1, height: 24, color: palette.divider),
                            Expanded(
                              child: Semantics(
                                button: true,
                                label:
                                    '${_formatCount(isSelf ? appState.followedUserIds.length : user.followingCount)} following',
                                excludeSemantics: true,
                                child: InkWell(
                                  onTap: () => _showFollowingModal(context, appState, isSelf),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(minHeight: 48),
                                    child: GtStatMetric(
                                      label: 'Following',
                                      value: _formatCount(isSelf
                                          ? appState.followedUserIds.length
                                          : user.followingCount),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Container(width: 1, height: 24, color: palette.divider),
                            Expanded(
                              child: GtStatMetric(
                                label: 'Trust',
                                value: '${user.trustScore}%',
                                valueColor: palette.verified,
                              ),
                            ),
                            Container(width: 1, height: 24, color: palette.divider),
                            Expanded(
                              child: GtStatMetric(
                                label: 'Posts',
                                value: '${posts.length}',
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (isSelf)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
                          child: Column(
                            children: [
                              SizedBox(
                                width: double.infinity,
                                child: Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    Text(
                                      'Level ${user.level}',
                                      style: TextStyle(
                                        color: palette.textSecondary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      '${user.xp} / ${user.nextLevelXp} XP',
                                      style: TextStyle(
                                        color: palette.textMuted,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        fontFeatures: const [FontFeature.tabularFigures()],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(3),
                                child: LinearProgressIndicator(
                                  value: user.levelProgress,
                                  minHeight: 4,
                                  backgroundColor: palette.surfaceSubtle,
                                  valueColor: AlwaysStoppedAnimation<Color>(palette.ink),
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Action row
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        child: isSelf
                            ? Builder(
                                builder: (context) {
                                  final editBtn = OutlinedButton(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const EditPersonalInfoScreen(),
                                        ),
                                      );
                                    },
                                    child: const Text('Edit Profile'),
                                  );
                                  final newTagBtn = ElevatedButton.icon(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (context) => const CreateTagScreen()),
                                      );
                                    },
                                    icon: const Icon(Icons.add_rounded, size: 17),
                                    label: const Text('New Tag'),
                                  );
                                  final stackButtons =
                                      MediaQuery.textScalerOf(context).scale(14) >= 22;
                                  if (stackButtons) {
                                    return Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        editBtn,
                                        const SizedBox(height: 8),
                                        newTagBtn,
                                      ],
                                    );
                                  }
                                  return Row(
                                    children: [
                                      Expanded(child: editBtn),
                                      const SizedBox(width: 10),
                                      Expanded(child: newTagBtn),
                                    ],
                                  );
                                },
                              )
                            : Builder(
                                builder: (context) {
                                  final isFollowing = appState.isFollowing(user.id);
                                  return ConstrainedBox(
                                    constraints: const BoxConstraints(
                                        minWidth: double.infinity, minHeight: 48),
                                    child: ElevatedButton.icon(
                                      icon: Icon(
                                        isFollowing
                                            ? Icons.check_circle_rounded
                                            : Icons.person_add_outlined,
                                        size: 18,
                                      ),
                                      label: Text(isFollowing ? 'Following' : 'Follow'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: isFollowing
                                            ? palette.verifiedSoft
                                            : palette.ink,
                                        foregroundColor: isFollowing
                                            ? palette.verified
                                            : palette.onInk,
                                        side: isFollowing
                                            ? BorderSide(color: palette.verifiedBorder)
                                            : BorderSide.none,
                                      ),
                                      onPressed: () async {
                                        final nowFollowing = await appState.toggleFollowUser(
                                          user.id,
                                          userName: user.name,
                                          userAvatar: user.avatarUrl,
                                          userTrustScore: user.trustScore,
                                          isJournalist: user.isJournalist,
                                        );
                                        if (context.mounted) {
                                          showGtSnackBar(
                                            context,
                                            message: nowFollowing
                                                ? 'Following ${user.name}'
                                                : 'Unfollowed ${user.name}',
                                            duration: const Duration(seconds: 2),
                                          );
                                        }
                                      },
                                    ),
                                  );
                                },
                              ),
                      ),

                      GtUnderlineTabs(
                        labels: [
                          'Posts (${posts.length})',
                          'Badges ($unlockedCount/${achievements.length})',
                        ],
                        selectedIndex: _selectedMainTab,
                        onChanged: (idx) => setState(() => _selectedMainTab = idx),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Tab content
          SliverToBoxAdapter(
            child: ResponsiveContainer(
              maxWidth: 780,
              child: _selectedMainTab == 0
                  ? _buildPostsSection(context, appState, posts, isSelf, user.name)
                  : _buildAchievementsSection(
                      context, achievements, filteredAchievements),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 96)),
        ],
      ),
    );
  }

  Widget _buildAchievementCard(BuildContext context, AchievementModel ach) {
    final palette = context.gt;

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => _showAchievementDetails(context, ach),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              color: ach.isUnlocked
                  ? palette.verifiedSoft.withValues(alpha: 0.35)
                  : palette.surface,
              border: Border(bottom: BorderSide(color: palette.divider)),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: ach.tier.badgeBackgroundColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: ach.tier.primaryColor, width: 1.2),
                  ),
                  child: Icon(ach.icon, size: 19, color: ach.tier.primaryColor),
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
                              ach.title,
                              style: TextStyle(
                                color: ach.isUnlocked
                                    ? palette.verified
                                    : palette.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (ach.isUnlocked)
                            Icon(Icons.check_circle_rounded,
                                size: 14, color: palette.verified)
                          else
                            Text(
                              '+${ach.xpReward} XP',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: palette.textMuted,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ach.description,
                        style: TextStyle(color: palette.textSecondary, fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: ach.progressFraction,
                                minHeight: 4,
                                backgroundColor: palette.surfaceSubtle,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  ach.isUnlocked ? palette.verified : palette.ink,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            ach.isUnlocked
                                ? 'Done'
                                : '${ach.currentProgress}/${ach.maxProgress}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color:
                                  ach.isUnlocked ? palette.verified : palette.textMuted,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right_rounded, size: 18, color: palette.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAchievementsSection(
    BuildContext context,
    List<AchievementModel> achievements,
    List<AchievementModel> filteredAchievements,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GtUnderlineTabs(
          labels: _filterTabs,
          selectedIndex: _selectedFilterIndex,
          onChanged: (idx) => setState(() => _selectedFilterIndex = idx),
        ),
        if (filteredAchievements.isEmpty)
          const GtEmptyState(
            icon: Icons.emoji_events_outlined,
            title: 'No badges here',
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filteredAchievements.length,
            itemBuilder: (context, index) =>
                _buildAchievementCard(context, filteredAchievements[index]),
          ),
      ],
    );
  }

  Widget _buildPostsSection(
    BuildContext context,
    AppState appState,
    List<PostModel> posts,
    bool isSelf,
    String userName,
  ) {
    if (posts.isEmpty) {
      return GtEmptyState(
        icon: Icons.rate_review_outlined,
        title: 'No posts yet',
        subtitle: isSelf
            ? 'Open the Write tab inside a zone to post.'
            : '$userName has not posted yet.',
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: posts.length,
      itemBuilder: (context, index) {
        final post = posts[index];
        final event = appState.getEventForPost(post);
        return _buildMyPostCard(context, appState, post, event);
      },
    );
  }

  Widget _buildMyPostCard(
    BuildContext context,
    AppState appState,
    PostModel post,
    EventModel? event,
  ) {
    final palette = context.gt;
    final timeStr = DateFormat('MMM d').format(post.createdAt);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(bottom: BorderSide(color: palette.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (event != null || (post.tagName != null && post.tagName!.isNotEmpty))
                Semantics(
                  button: event != null,
                  excludeSemantics: true,
                  label: event != null ? 'Open ${event.tagName}' : post.tagName,
                  child: InkWell(
                    onTap: event != null
                        ? () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => EventDetailScreen(eventId: event.id),
                              ),
                            );
                          }
                        : null,
                    borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: event != null ? 48 : 0,
                        minHeight: event != null ? 48 : 0,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        widthFactor: 1.0,
                        child: Text(
                          event?.tagName ??
                              (post.tagName!.startsWith('#')
                                  ? post.tagName!
                                  : '#${post.tagName!}'),
                          style: TextStyle(
                            color: palette.accent,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              else
                const SizedBox(),
              Text(
                timeStr,
                style: TextStyle(color: palette.textMuted, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            post.content,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 14.5,
              height: 1.48,
            ),
          ),
          if (post.mediaUrl != null) ...[
            const SizedBox(height: 10),
            SafeImageWidget(
              urlOrData: post.mediaUrl!,
              width: double.infinity,
              height: 165,
              borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
              semanticLabel: 'Post media',
            ),
          ],
          if (post.type == PostType.poll && post.pollOptions != null) ...[
            const SizedBox(height: 10),
            PollWidget(
              options: post.pollOptions!,
              userVotedOptionId: post.userVotedPollOptionId,
              isInsideGeofence: event != null
                  ? event.isUserInside(context.read<LocationService>().currentLocation)
                  : appState.isUserInsidePostGeofence(
                      post, context.read<LocationService>().currentLocation),
              isOwnPost: true,
              onVote: (optId) {
                final locationService = context.read<LocationService>();
                final userLoc = locationService.currentLocation;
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
                    );
                  } else {
                    showGtSnackBar(
                      context,
                      tone: GtSnackTone.danger,
                      message: res.message ?? 'Move inside zone to vote.',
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
              },
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.arrow_upward_rounded, size: 15, color: palette.verified),
              const SizedBox(width: 4),
              Text(
                '${post.upvotes}',
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 16),
              Icon(Icons.chat_bubble_outline_rounded,
                  size: 14, color: palette.textSecondary),
              const SizedBox(width: 4),
              Text(
                '${post.commentsCount}',
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const Spacer(),
              if (event != null)
                TextButton(
                  onPressed: () => CommentsSheet.show(context, event, post),
                  child: const Text('Comments'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
