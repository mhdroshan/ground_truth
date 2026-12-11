import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/event_model.dart';
import '../models/post_model.dart';
import '../providers/app_state.dart';
import '../providers/location_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common/minimal_widgets.dart';
import '../widgets/common/safe_image.dart';
import 'profile_screen.dart';

class CommentsSheet extends StatefulWidget {
  final EventModel event;
  final PostModel post;

  const CommentsSheet({
    super.key,
    required this.event,
    required this.post,
  });

  static void show(BuildContext context, EventModel event, PostModel post) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CommentsSheet(event: event, post: post),
    );
  }

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  final _commentController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppState>().loadCommentsForPost(widget.post.id);
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _submitComment() {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isSubmitting = true);

    final appState = context.read<AppState>();
    final locationService = context.read<LocationService>();

    final success = appState.addComment(
      postId: widget.post.id,
      text: text,
      event: widget.event,
      locationService: locationService,
    );

    setState(() => _isSubmitting = false);

    if (success) {
      _commentController.clear();
      FocusScope.of(context).unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final appState = context.watch<AppState>();
    final locationService = context.watch<LocationService>();
    final isInside = widget.event.isUserInside(locationService.currentLocation);
    final comments = appState.getCommentsForPost(widget.post.id);

    return GtSheetWrapper(
      height: MediaQuery.of(context).size.height * 0.78,
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 0),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Comments (${comments.length})',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                GtStatusChip(
                  label: isInside ? 'On-site' : 'Remote',
                  foreground: isInside ? palette.verified : palette.textSecondary,
                  background: isInside ? palette.verifiedSoft : palette.surfaceSubtle,
                  borderColor: isInside ? palette.verifiedBorder : palette.border,
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded, color: palette.textSecondary),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: palette.divider),
          Expanded(
            child: comments.isEmpty
                ? const GtEmptyState(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'No comments yet',
                    subtitle: 'Be the first to reply.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    itemCount: comments.length,
                    separatorBuilder: (context, index) =>
                        Divider(height: 16, color: palette.divider),
                    itemBuilder: (context, index) {
                      final cmt = comments[index];
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UserAvatarWidget(
                            avatarUrl: cmt.authorAvatar,
                            radius: 17,
                            name: cmt.authorName,
                            semanticLabel: 'View ${cmt.authorName} profile',
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ProfileScreen(
                                    userId: cmt.authorId,
                                    initialAuthorName: cmt.authorName,
                                    initialAuthorAvatar: cmt.authorAvatar,
                                    initialAuthorTrustScore: cmt.authorTrustScore,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Semantics(
                                        button: true,
                                        excludeSemantics: true,
                                        label: 'Open ${cmt.authorName} profile',
                                        child: InkWell(
                                          onTap: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) => ProfileScreen(
                                                  userId: cmt.authorId,
                                                  initialAuthorName: cmt.authorName,
                                                  initialAuthorAvatar: cmt.authorAvatar,
                                                  initialAuthorTrustScore:
                                                      cmt.authorTrustScore,
                                                ),
                                              ),
                                            );
                                          },
                                          child: Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  cmt.authorName,
                                                  style: TextStyle(
                                                    color: palette.textPrimary,
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              if (cmt.isVerifiedOnSite) ...[
                                                const SizedBox(width: 4),
                                                Icon(Icons.verified_rounded,
                                                    size: 13, color: palette.verified),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    Text(
                                      DateFormat('h:mm a').format(cmt.createdAt),
                                      style: TextStyle(
                                        color: palette.textMuted,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  cmt.text,
                                  style: TextStyle(
                                    color: palette.textPrimary,
                                    fontSize: 14,
                                    height: 1.42,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
                16, 10, 16, MediaQuery.of(context).viewInsets.bottom + 14),
            decoration: BoxDecoration(
              color: palette.surface,
              border: Border(top: BorderSide(color: palette.divider)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    textInputAction: TextInputAction.send,
                    style: TextStyle(color: palette.textPrimary, fontSize: 14),
                    decoration: InputDecoration(
                      labelText: 'Comment',
                      floatingLabelBehavior: FloatingLabelBehavior.never,
                      hintText: 'Add a comment...',
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
                        borderSide: BorderSide(color: palette.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
                        borderSide: BorderSide(color: palette.border),
                      ),
                    ),
                    onSubmitted: (_) => _submitComment(),
                  ),
                ),
                const SizedBox(width: 10),
                Semantics(
                  label: 'Send comment',
                  button: true,
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: _isSubmitting ? null : _submitComment,
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: palette.ink,
                        shape: BoxShape.circle,
                      ),
                      child: _isSubmitting
                          ? Center(
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  color: palette.onInk,
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : Icon(Icons.send_rounded, color: palette.onInk, size: 18),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
