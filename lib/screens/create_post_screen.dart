import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/event_model.dart';
import '../models/post_model.dart';
import '../providers/app_state.dart';
import '../providers/location_service.dart';
import '../services/file_picker_helper.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../utils/geofence_math.dart';
import '../widgets/common/safe_image.dart';
import '../widgets/common/minimal_widgets.dart';
import 'login_screen.dart';

class CreatePostScreen extends StatefulWidget {
  final EventModel event;
  final PostType initialType;

  const CreatePostScreen({
    super.key,
    required this.event,
    this.initialType = PostType.text,
  });

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _contentController = TextEditingController();
  late PostType _selectedType;
  bool _isAnonymous = false;
  bool _isPublishing = false;

  String? _attachedPhotoUrl;
  String? _attachedPhotoName;

  String? _attachedVideoThumbnailUrl;
  String? _attachedVideoName;
  int _attachedVideoDuration = 30;

  final List<TextEditingController> _pollOptionControllers = [
    TextEditingController(),
    TextEditingController(),
  ];

  @override
  void initState() {
    super.initState();
    _selectedType =
        widget.initialType == PostType.voiceNote ? PostType.text : widget.initialType;
    if (_selectedType == PostType.poll && _pollOptionControllers.isEmpty) {
      _pollOptionControllers.add(TextEditingController());
      _pollOptionControllers.add(TextEditingController());
    }
  }

  @override
  void dispose() {
    for (final c in _pollOptionControllers) {
      c.dispose();
    }
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _handlePhotoTap() async {
    final palette = context.gt;
    final bool? useCamera = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => GtSheetWrapper(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                header: true,
                child: Text(
                  'Add Photo',
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: Icon(Icons.camera_alt_outlined, color: palette.accent),
              title: const Text('Camera',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onTap: () => Navigator.pop(ctx, true),
            ),
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: palette.textPrimary),
              title: const Text('Gallery',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onTap: () => Navigator.pop(ctx, false),
            ),
          ],
        ),
      ),
    );

    if (useCamera == null) return;

    final file = await pickFilePlatform(accept: 'image/*', fromCamera: useCamera);
    if (!mounted) return;

    if (file != null) {
      setState(() {
        _attachedPhotoUrl = file.dataUrl;
        _attachedPhotoName = file.name;
        _selectedType = PostType.photo;
      });
      showGtSnackBar(
        context,
        tone: GtSnackTone.verified,
        icon: Icons.check_circle_rounded,
        message: 'Photo attached (${file.formattedSize})',
      );
    }
  }

  Future<void> _handleVideoTap() async {
    final palette = context.gt;
    final bool? useCamera = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => GtSheetWrapper(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                header: true,
                child: Text(
                  'Add Video',
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: Icon(Icons.videocam_outlined, color: palette.accent),
              title: const Text('Record Video',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onTap: () => Navigator.pop(ctx, true),
            ),
            ListTile(
              leading: Icon(Icons.video_library_outlined, color: palette.textPrimary),
              title: const Text('Gallery',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onTap: () => Navigator.pop(ctx, false),
            ),
          ],
        ),
      ),
    );

    if (useCamera == null) return;

    final file = await pickFilePlatform(accept: 'video/*', fromCamera: useCamera);
    if (!mounted) return;

    if (file != null) {
      setState(() {
        _attachedVideoThumbnailUrl = file.dataUrl ??
            'https://images.unsplash.com/photo-1517457373958-b7bdd4587205?w=800&auto=format&fit=crop&q=80';
        _attachedVideoName = file.name;
        _attachedVideoDuration = 30;
        _selectedType = PostType.video;
      });
      showGtSnackBar(
        context,
        tone: GtSnackTone.verified,
        icon: Icons.check_circle_rounded,
        message: 'Video attached (${file.formattedSize})',
      );
    }
  }

  void _handlePollTap() {
    setState(() {
      _selectedType = PostType.poll;
      if (_pollOptionControllers.length < 2) {
        while (_pollOptionControllers.length < 2) {
          _pollOptionControllers.add(TextEditingController());
        }
      }
    });
  }

  Future<void> _publish() async {
    final appState = context.read<AppState>();
    if (!appState.isLoggedIn) {
      showGtSnackBar(
        context,
        tone: GtSnackTone.warning,
        message: 'Sign in required to publish.',
        action: SnackBarAction(
          label: 'Sign In',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            );
          },
        ),
      );
      return;
    }

    final rawText = _contentController.text.trim();
    final hasMedia = _attachedPhotoUrl != null || _attachedVideoThumbnailUrl != null;

    if (_selectedType == PostType.poll) {
      if (rawText.isEmpty) {
        showGtSnackBar(
          context,
          tone: GtSnackTone.warning,
          message: 'Enter a poll question.',
        );
        return;
      }
      final validOptions = _pollOptionControllers
          .map((c) => c.text.trim())
          .where((t) => t.isNotEmpty)
          .toList();
      if (validOptions.length < 2) {
        showGtSnackBar(
          context,
          tone: GtSnackTone.danger,
          message: 'Add at least 2 options.',
        );
        return;
      }
    } else if (rawText.isEmpty && !hasMedia && _selectedType == PostType.text) {
      showGtSnackBar(
        context,
        message: 'Write something or attach media.',
      );
      return;
    }

    final locationService = context.read<LocationService>();
    final isInside = widget.event.isUserInside(locationService.currentLocation);
    if (!isInside) {
      showGtSnackBar(
        context,
        tone: GtSnackTone.danger,
        message: 'Move inside ${widget.event.tagName} to publish.',
      );
      return;
    }

    setState(() => _isPublishing = true);

    String finalContent = rawText;
    if (finalContent.isEmpty) {
      if (_selectedType == PostType.photo) {
        finalContent = 'Photo from ${widget.event.tagName}.';
      } else if (_selectedType == PostType.video) {
        finalContent = 'Video from ${widget.event.tagName}.';
      } else {
        finalContent = 'Update from ${widget.event.tagName}.';
      }
    }

    final String? finalPhotoUrl = _attachedPhotoUrl ??
        (_selectedType == PostType.photo
            ? 'https://images.unsplash.com/photo-1541872703-74c5e44368f9?w=800&auto=format&fit=crop&q=80'
            : null);
    final String? finalVideoUrl = _attachedVideoThumbnailUrl ??
        (_selectedType == PostType.video
            ? 'https://images.unsplash.com/photo-1517457373958-b7bdd4587205?w=800&auto=format&fit=crop&q=80'
            : null);

    List<PollOption>? finalPollOptions;
    if (_selectedType == PostType.poll) {
      final validOptions = _pollOptionControllers
          .map((c) => c.text.trim())
          .where((t) => t.isNotEmpty)
          .toList();
      finalPollOptions = validOptions.asMap().entries.map((entry) {
        return PollOption(
          id: 'opt_${entry.key + 1}_${DateTime.now().millisecondsSinceEpoch}',
          text: entry.value,
          votes: 0,
        );
      }).toList();
    }

    final success = appState.addPost(
      eventId: widget.event.id,
      event: widget.event,
      type: _selectedType,
      content: finalContent,
      mediaUrl: finalPhotoUrl,
      videoThumbnailUrl: finalVideoUrl,
      audioDurationSeconds: null,
      waveform: null,
      pollOptions: finalPollOptions,
      locationService: locationService,
    );

    if (success) {
      final posts = appState.getPostsForEvent(widget.event.id);
      if (posts.isNotEmpty) {
        final tempPost = posts.first;
        final savedPost = await ApiService.submitVerifiedPost(
          eventId: widget.event.id,
          post: tempPost,
          latitude: locationService.currentLocation.latitude,
          longitude: locationService.currentLocation.longitude,
          gpsAccuracy: 3.5,
          mockLocationDetected: false,
          deviceRooted: false,
        );

        if (savedPost != null) {
          appState.replaceTempPost(widget.event.id, tempPost.id, savedPost);
        }
      }
    }

    setState(() => _isPublishing = false);

    if (mounted) {
      if (success) {
        Navigator.pop(context);
        showGtSnackBar(
          context,
          tone: GtSnackTone.verified,
          message: 'Published (+100 XP)',
        );
      } else {
        final eval = locationService.evaluateVerificationForEvent(widget.event);
        showGtSnackBar(
          context,
          tone: GtSnackTone.danger,
          message: eval.summaryMessage,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final locationService = context.watch<LocationService>();
    final isInside = widget.event.isUserInside(locationService.currentLocation);
    final distance = widget.event.distanceFromUser(locationService.currentLocation);

    if (!isInside) {
      return Scaffold(
        backgroundColor: palette.surface,
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Back',
            icon: Icon(Icons.arrow_back_rounded, color: palette.textPrimary),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text('Outside Zone'),
        ),
        body: Center(
          child: ResponsiveContainer(
            maxWidth: 440,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: palette.dangerSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.lock_outline_rounded, size: 28, color: palette.danger),
                ),
                const SizedBox(height: 16),
                Text(
                  'Move inside zone',
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'You are ${GeofenceMath.formatDistance(distance)} away from ${widget.event.tagName} (${widget.event.formattedRadius}).',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 13.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 22),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => locationService.refreshPhysicalLocation(),
                      icon: locationService.isLocating
                          ? SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: palette.ink,
                              ),
                            )
                          : const Icon(Icons.refresh_rounded, size: 16),
                      label: Text(
                        locationService.isLocating ? 'Locating...' : 'Refresh GPS',
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Go Back'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: palette.surface,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Close',
          icon: Icon(Icons.close_rounded, color: palette.textPrimary, size: 22),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.event.tagName,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: palette.verified,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    'On-site',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.verified,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: palette.verified,
                foregroundColor: palette.onVerified,
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onPressed: _isPublishing ? null : _publish,
              child: _isPublishing
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: palette.onVerified,
                      ),
                    )
                  : const Text('Publish'),
            ),
          ),
        ],
      ),
      body: ResponsiveContainer(
        maxWidth: 740,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      label: _selectedType == PostType.poll
                          ? 'Poll question'
                          : 'Report text',
                      child: TextField(
                        controller: _contentController,
                        maxLines: 7,
                        minLines: 4,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 16,
                          height: 1.5,
                        ),
                        decoration: InputDecoration(
                          hintText: _selectedType == PostType.poll
                              ? 'Ask a question...'
                              : 'Share what is happening here...',
                          hintStyle: TextStyle(color: palette.textMuted, fontSize: 15.5),
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_attachedPhotoUrl != null) ...[
                      _buildPhotoPreviewCard(context),
                      const SizedBox(height: 14),
                    ],
                    if (_attachedVideoThumbnailUrl != null) ...[
                      _buildVideoPreviewCard(context),
                      const SizedBox(height: 14),
                    ],
                    if (_selectedType == PostType.poll) ...[
                      _buildPollCreatorCard(context),
                      const SizedBox(height: 14),
                    ],
                  ],
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: palette.surface,
                border: Border(top: BorderSide(color: palette.divider)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        _buildMediaButton(
                          context,
                          icon: Icons.camera_alt_outlined,
                          label: 'Photo',
                          type: PostType.photo,
                          hasAttachment: _attachedPhotoUrl != null,
                          onTap: _handlePhotoTap,
                        ),
                        Container(width: 1, height: 24, color: palette.divider),
                        _buildMediaButton(
                          context,
                          icon: Icons.videocam_outlined,
                          label: 'Video',
                          type: PostType.video,
                          hasAttachment: _attachedVideoThumbnailUrl != null,
                          onTap: _handleVideoTap,
                        ),
                        Container(width: 1, height: 24, color: palette.divider),
                        _buildMediaButton(
                          context,
                          icon: Icons.how_to_vote_outlined,
                          label: 'Poll',
                          type: PostType.poll,
                          hasAttachment:
                              _pollOptionControllers.any((c) => c.text.trim().isNotEmpty),
                          onTap: _handlePollTap,
                        ),
                      ],
                    ),
                    Divider(height: 1, color: palette.divider),
                    MergeSemantics(
                      child: InkWell(
                        onTap: () => setState(() => _isAnonymous = !_isAnonymous),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            child: Row(
                              children: [
                                Icon(Icons.visibility_off_outlined,
                                    color: palette.textSecondary, size: 18),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Post anonymously',
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Switch(
                                  value: _isAnonymous,
                                  onChanged: (val) => setState(() => _isAnonymous = val),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMediaButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required PostType type,
    required bool hasAttachment,
    required VoidCallback onTap,
  }) {
    final palette = context.gt;
    final isSelected = _selectedType == type || hasAttachment;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: hasAttachment ? '$label attached' : 'Add $label',
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            decoration: BoxDecoration(
              color: isSelected ? palette.surfaceSubtle : palette.surface,
              border: Border(
                bottom: BorderSide(
                  color: isSelected ? palette.ink : Colors.transparent,
                  width: 2,
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon,
                      size: 17,
                      color: isSelected ? palette.textPrimary : palette.textSecondary),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isSelected ? palette.textPrimary : palette.textSecondary,
                        fontSize: 13,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (hasAttachment) ...[
                    const SizedBox(width: 5),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: palette.verified,
                        shape: BoxShape.circle,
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

  Widget _buildPhotoPreviewCard(BuildContext context) {
    final palette = context.gt;

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
        border: Border.all(color: palette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              SafeImageWidget(
                urlOrData: _attachedPhotoUrl!,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                semanticLabel: 'Selected photo preview',
              ),
              Positioned(
                top: 4,
                right: 4,
                child: IconButton(
                  tooltip: 'Remove photo',
                  onPressed: () {
                    setState(() {
                      _attachedPhotoUrl = null;
                      _attachedPhotoName = null;
                      if (_selectedType == PostType.photo) _selectedType = PostType.text;
                    });
                  },
                  icon: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, size: 16, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    _attachedPhotoName ?? 'photo.jpg',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _handlePhotoTap,
                  child: const Text('Change'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoPreviewCard(BuildContext context) {
    final palette = context.gt;

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
        border: Border.all(color: palette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SafeImageWidget(
                urlOrData: _attachedVideoThumbnailUrl!,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                semanticLabel: 'Selected video preview',
              ),
              ExcludeSemantics(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 30),
                ),
              ),
              Positioned(
                bottom: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '0:${_attachedVideoDuration.toString().padLeft(2, '0')}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: IconButton(
                  tooltip: 'Remove video',
                  onPressed: () {
                    setState(() {
                      _attachedVideoThumbnailUrl = null;
                      _attachedVideoName = null;
                      if (_selectedType == PostType.video) _selectedType = PostType.text;
                    });
                  },
                  icon: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, size: 16, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    _attachedVideoName ?? 'video.mp4',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _handleVideoTap,
                  child: const Text('Change'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPollCreatorCard(BuildContext context) {
    final palette = context.gt;
    const letters = ['A', 'B', 'C', 'D', 'E', 'F'];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surfaceSubtle,
        borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Poll Options',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              IconButton(
                tooltip: 'Close poll',
                icon: Icon(Icons.close_rounded, size: 18, color: palette.textMuted),
                onPressed: () {
                  setState(() {
                    _selectedType = PostType.text;
                  });
                },
              ),
            ],
          ),
          ..._pollOptionControllers.asMap().entries.map((entry) {
            final idx = entry.key;
            final controller = entry.value;
            final letter = idx < letters.length ? letters[idx] : '${idx + 1}';

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(GtPrimitives.radiusSm),
                border: Border.all(color: palette.border),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              child: Row(
                children: [
                  Text(
                    letter,
                    style: TextStyle(
                      color: palette.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Semantics(
                      label: 'Poll option ${idx + 1}',
                      child: TextField(
                        controller: controller,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 13.5,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Option ${idx + 1}',
                          hintStyle: TextStyle(color: palette.textMuted, fontSize: 13),
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ),
                  if (_pollOptionControllers.length > 2)
                    IconButton(
                      tooltip: 'Remove option ${idx + 1}',
                      icon: Icon(Icons.close_rounded, size: 17, color: palette.danger),
                      onPressed: () {
                        setState(() {
                          _pollOptionControllers.removeAt(idx).dispose();
                        });
                      },
                    ),
                ],
              ),
            );
          }),
          if (_pollOptionControllers.length < 6)
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _pollOptionControllers.add(TextEditingController());
                });
              },
              icon: const Icon(Icons.add_rounded, size: 17),
              label: Text('Add option (${_pollOptionControllers.length}/6)'),
            ),
        ],
      ),
    );
  }
}
