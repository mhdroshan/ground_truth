import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

/// GroundTruth Minimal Surface Card
/// Replaces noisy nested blur layers with crisp 1px hairline borders,
/// tonal separation, and automatic Light/Dark theme adaptation.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderRadius;
  final VoidCallback? onTap;
  final double blur;
  final bool hasGlow;
  final Color? glowColor;
  final Gradient? gradient;
  final BoxBorder? customBorder;
  final double? width;
  final double? height;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = 12,
    this.onTap,
    this.blur = 0,
    this.hasGlow = false,
    this.glowColor,
    this.gradient,
    this.customBorder,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final resolvedRadius = BorderRadius.circular(borderRadius);
    final effectiveBorder = customBorder ??
        Border.all(
          color: borderColor ?? palette.border,
          width: 1,
        );

    final container = Container(
      width: width,
      height: height,
      margin: onTap == null ? margin : null,
      padding: padding ?? const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: gradient == null ? (backgroundColor ?? palette.surface) : null,
        gradient: gradient,
        borderRadius: resolvedRadius,
        border: effectiveBorder,
        boxShadow: hasGlow && !palette.isDark
            ? [
                BoxShadow(
                  color: (glowColor ?? palette.ink).withValues(alpha: 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: child,
    );

    if (onTap != null) {
      return Padding(
        padding: margin ?? EdgeInsets.zero,
        child: Material(
          color: Colors.transparent,
          borderRadius: resolvedRadius,
          child: InkWell(
            onTap: onTap,
            borderRadius: resolvedRadius,
            child: container,
          ),
        ),
      );
    }

    return container;
  }
}

/// Modular BentoCard Component
/// Crisp geometric hierarchy, optional micro-labels, hairline border, and Light/Dark parity.
class BentoCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;
  final double borderRadius;
  final VoidCallback? onTap;
  final String? microLabel;
  final IconData? microIcon;
  final Color? accentColor;
  final Widget? trailing;

  const BentoCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.backgroundColor,
    this.borderRadius = 12,
    this.onTap,
    this.microLabel,
    this.microIcon,
    this.accentColor,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final resolvedRadius = BorderRadius.circular(borderRadius);
    Widget content = child;

    if (microLabel != null) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (microIcon != null) ...[
                    Icon(
                      microIcon,
                      size: 13,
                      color: accentColor ?? palette.textSecondary,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    microLabel!.toUpperCase(),
                    style: TextStyle(
                      color: accentColor ?? palette.textMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.85,
                    ),
                  ),
                ],
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      );
    }

    final container = Container(
      margin: onTap == null ? margin : null,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor ?? palette.surface,
        borderRadius: resolvedRadius,
        border: Border.all(color: palette.border, width: 1),
      ),
      child: content,
    );

    if (onTap != null) {
      return Padding(
        padding: margin ?? EdgeInsets.zero,
        child: Material(
          color: Colors.transparent,
          borderRadius: resolvedRadius,
          child: InkWell(
            onTap: onTap,
            borderRadius: resolvedRadius,
            child: container,
          ),
        ),
      );
    }

    return container;
  }
}
