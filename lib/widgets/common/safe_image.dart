import 'dart:convert';
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

class SafeImageWidget extends StatelessWidget {
  final String urlOrData;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final String? semanticLabel;
  final bool excludeFromSemantics;

  const SafeImageWidget({
    super.key,
    required this.urlOrData,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.semanticLabel,
    this.excludeFromSemantics = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    Widget child;

    if (urlOrData.startsWith('data:video')) {
      child = Container(
        width: width,
        height: height,
        color: palette.heroSurface,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.video_library_rounded, color: palette.heroSubtext, size: 32),
              const SizedBox(height: 6),
              Text(
                'Eyewitness Video Footage',
                style: TextStyle(
                  color: palette.heroSubtext,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    } else if (urlOrData.startsWith('data:image')) {
      try {
        final commaIndex = urlOrData.indexOf(',');
        final base64Str = commaIndex != -1 ? urlOrData.substring(commaIndex + 1) : urlOrData;
        final bytes = base64Decode(base64Str);
        child = Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          semanticLabel: semanticLabel,
          excludeFromSemantics: excludeFromSemantics,
          errorBuilder: (context, error, stackTrace) => _errorPlaceholder(context),
        );
      } catch (_) {
        child = _errorPlaceholder(context);
      }
    } else {
      child = Image.network(
        urlOrData,
        width: width,
        height: height,
        fit: fit,
        semanticLabel: semanticLabel,
        excludeFromSemantics: excludeFromSemantics,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Semantics(
            label: semanticLabel != null ? 'Loading $semanticLabel' : 'Loading image',
            child: Container(
              width: width,
              height: height,
              color: palette.surfaceSubtle,
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: palette.textMuted,
                  ),
                ),
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) => _errorPlaceholder(context),
      );
    }

    if (borderRadius != null) {
      child = ClipRRect(
        borderRadius: borderRadius!,
        child: child,
      );
    }
    return ExcludeSemantics(
      excluding: excludeFromSemantics,
      child: child,
    );
  }

  Widget _errorPlaceholder(BuildContext context) {
    final palette = context.gt;
    return Semantics(
      label: semanticLabel ?? 'Image unavailable',
      child: Container(
        width: width,
        height: height,
        color: palette.surfaceSubtle,
        child: Center(
          child: Icon(Icons.broken_image_outlined, color: palette.textMuted, size: 26),
        ),
      ),
    );
  }
}

/// Safely returns an ImageProvider for any URL (http/https) or base64 data string (data:image/...)
ImageProvider? getUserAvatarProvider(String? urlOrData) {
  if (urlOrData == null) return null;
  final clean = urlOrData.trim();
  if (clean.isEmpty) return null;

  if (clean.startsWith('data:image')) {
    try {
      final commaIndex = clean.indexOf(',');
      final base64Str = commaIndex != -1 ? clean.substring(commaIndex + 1) : clean;
      final bytes = base64Decode(base64Str);
      return MemoryImage(bytes);
    } catch (_) {
      return null;
    }
  }

  return NetworkImage(clean);
}

/// Clean circular avatar widget that gracefully displays network images,
/// base64 data URLs, or a fallback initial letter if loading fails.
class UserAvatarWidget extends StatelessWidget {
  final String? avatarUrl;
  final double radius;
  final String? name;
  final VoidCallback? onTap;
  final Widget? badge;
  final String? semanticLabel;

  const UserAvatarWidget({
    super.key,
    required this.avatarUrl,
    this.radius = 20,
    this.name,
    this.onTap,
    this.badge,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final provider = getUserAvatarProvider(avatarUrl);
    final displayName = (name != null && name!.trim().isNotEmpty) ? name!.trim() : 'User';
    final initial = displayName[0].toUpperCase();
    final label = semanticLabel ?? (onTap != null ? 'View $displayName profile' : '$displayName avatar');

    Widget avatar = ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundColor: palette.surfaceSubtle,
        backgroundImage: provider,
        onBackgroundImageError: (err, stack) {},
        child: provider == null
            ? Text(
                initial,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: radius * 0.85,
                ),
              )
            : null,
      ),
    );

    if (badge != null) {
      avatar = Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            bottom: 0,
            right: 0,
            child: ExcludeSemantics(child: badge!),
          ),
        ],
      );
    }

    if (onTap != null) {
      return Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Center(widthFactor: 1.0, heightFactor: 1.0, child: avatar),
            ),
          ),
        ),
      );
    }

    return Semantics(
      image: true,
      label: label,
      child: avatar,
    );
  }
}
