import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';

/// Constrains page content on wide displays (tablet / desktop / web) for
/// optimal readability and adaptive horizontal margins.
class ResponsiveContainer extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  const ResponsiveContainer({
    super.key,
    required this.child,
    this.maxWidth = 740,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: padding != null ? Padding(padding: padding!, child: child) : child,
      ),
    );
  }
}

/// Clean minimal section header with optional trailing action.
class GtSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? iconColor;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  const GtSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.iconColor,
    this.trailing,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;

    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: iconColor ?? palette.textSecondary),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Clean minimal empty state with concise messaging and optional single CTA.
class GtEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  const GtEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 44),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: palette.surfaceSubtle,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 24, color: palette.textMuted),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
              textAlign: TextAlign.center,
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 18),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Semantic pill badge pairing icon + text + optional tabular figure (never color alone).
class GtStatusChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color foreground;
  final Color background;
  final Color borderColor;
  final bool uppercase;
  final double fontSize;
  final EdgeInsetsGeometry? padding;
  final bool softWrap;

  const GtStatusChip({
    super.key,
    required this.label,
    this.icon,
    required this.foreground,
    required this.background,
    required this.borderColor,
    this.uppercase = false,
    this.fontSize = 11,
    this.padding,
    this.softWrap = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(
          softWrap ? GtPrimitives.radiusMd : GtPrimitives.radiusPill,
        ),
        border: Border.all(color: borderColor, width: 0.9),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isBounded = constraints.maxWidth.isFinite;
          final textWidget = Text(
            uppercase ? label.toUpperCase() : label,
            textAlign: softWrap ? TextAlign.center : null,
            maxLines: (!softWrap && isBounded) ? 1 : null,
            overflow: (!softWrap && isBounded) ? TextOverflow.ellipsis : null,
            style: TextStyle(
              color: foreground,
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              letterSpacing: uppercase ? 0.45 : 0.0,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          );

          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: fontSize + 2, color: foreground),
                const SizedBox(width: 4),
              ],
              if (softWrap || isBounded) Flexible(child: textWidget) else textWidget,
            ],
          );
        },
      ),
    );
  }
}

/// Minimal pill chip for filters and categories with >=48dp touch target.
class GtFilterChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  const GtFilterChip({
    super.key,
    required this.label,
    this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Center(
              widthFactor: 1.0,
              child: AnimatedContainer(
                duration: disableAnimations ? Duration.zero : GtPrimitives.durationFast,
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: selected ? palette.ink : palette.surfaceSubtle,
                  borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
                  border: Border.all(
                    color: selected ? palette.ink : palette.border,
                    width: 1,
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final labelWidget = Text(
                      label,
                      maxLines: constraints.maxWidth.isFinite ? 2 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selected ? palette.onInk : palette.textPrimary,
                        fontSize: 12.5,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    );
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(
                            icon,
                            size: 14,
                            color: selected ? palette.onInk : palette.textSecondary,
                          ),
                          const SizedBox(width: 6),
                        ],
                        if (constraints.maxWidth.isFinite)
                          Flexible(child: labelWidget)
                        else
                          labelWidget,
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Clean minimal search bar with subtle background fill and clear trigger.
class GtSearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback? onClear;
  final String hintText;
  final String query;

  const GtSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.hintText,
    required this.query,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;

    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceSubtle,
        borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
        border: Border.all(color: palette.border, width: 1),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          Icon(Icons.search_rounded, color: palette.textMuted, size: 19),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                labelText: hintText,
                floatingLabelBehavior: FloatingLabelBehavior.never,
                hintText: hintText,
                hintStyle: TextStyle(color: palette.textMuted, fontSize: 13.5),
                labelStyle: TextStyle(color: palette.textMuted, fontSize: 13.5),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          if (query.isNotEmpty)
            IconButton(
              tooltip: 'Clear search',
              icon: Icon(Icons.close_rounded, size: 18, color: palette.textMuted),
              onPressed: () {
                controller.clear();
                onChanged('');
                onClear?.call();
              },
            )
          else
            const SizedBox(width: 8),
        ],
      ),
    );
  }
}

/// Minimalist segmented selector bar.
class GtSegmentedBar extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final List<IconData>? icons;

  const GtSegmentedBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.icons,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.surfaceSubtle,
        borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
        border: Border.all(color: palette.border, width: 1),
      ),
      child: Row(
        children: labels.asMap().entries.map((entry) {
          final idx = entry.key;
          final label = entry.value;
          final isSelected = idx == selectedIndex;

          return Expanded(
            child: Semantics(
              button: true,
              selected: isSelected,
              inMutuallyExclusiveGroup: true,
              excludeSemantics: true,
              label: '$label, tab ${idx + 1} of ${labels.length}',
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => onChanged(idx),
                  borderRadius: BorderRadius.circular(GtPrimitives.radiusSm),
                  child: AnimatedContainer(
                    duration: disableAnimations ? Duration.zero : GtPrimitives.durationFast,
                    curve: Curves.easeOutCubic,
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? palette.surface : Colors.transparent,
                      borderRadius: BorderRadius.circular(GtPrimitives.radiusSm),
                      border: isSelected
                          ? Border.all(color: palette.borderStrong, width: 0.9)
                          : null,
                      boxShadow: isSelected && !palette.isDark
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (icons != null && idx < icons!.length) ...[
                          Icon(
                            icons![idx],
                            size: 15,
                            color: isSelected ? palette.textPrimary : palette.textSecondary,
                          ),
                          const SizedBox(width: 5),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isSelected ? palette.textPrimary : palette.textSecondary,
                              fontSize: 12.5,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Unified minimal modal bottom sheet container with safe-area compliance and drag handle.
class GtSheetWrapper extends StatelessWidget {
  final Widget child;
  final double? height;
  final double? maxHeight;
  final EdgeInsetsGeometry? padding;

  const GtSheetWrapper({
    super.key,
    required this.child,
    this.height,
    this.maxHeight,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          height: height,
          constraints: maxHeight != null ? BoxConstraints(maxHeight: maxHeight!) : null,
          padding: padding ?? const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: BoxDecoration(
            color: palette.surface.withValues(alpha: palette.isDark ? 0.96 : 0.98),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: palette.border, width: 1),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: height == null ? MainAxisSize.min : MainAxisSize.max,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: palette.borderStrong,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                if (height != null) Expanded(child: child) else Flexible(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact counter metric with tabular figures.
class GtStatMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const GtStatMetric({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;

    return MergeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? palette.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: palette.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

enum GtSnackTone { neutral, verified, danger, warning, accent }

/// Accessible snackbar helper with high-contrast ink pairs in both Light & Dark themes.
void showGtSnackBar(
  BuildContext context, {
  required String message,
  GtSnackTone tone = GtSnackTone.neutral,
  IconData? icon,
  SnackBarAction? action,
  Duration duration = const Duration(seconds: 3),
}) {
  final palette = context.gt;
  final (Color bg, Color fg) = switch (tone) {
    GtSnackTone.neutral => (palette.ink, palette.onInk),
    GtSnackTone.verified => (palette.verified, palette.onVerified),
    GtSnackTone.danger => (palette.danger, palette.onDanger),
    GtSnackTone.warning => (palette.warning, palette.onWarning),
    GtSnackTone.accent => (palette.accent, palette.onAccent),
  };

  final fixedAction = action == null
      ? null
      : SnackBarAction(
          label: action.label,
          textColor: fg,
          onPressed: action.onPressed,
        );

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      duration: duration,
      backgroundColor: bg,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
      ),
      content: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: fg, size: 18),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: fg,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      action: fixedAction,
    ),
  );
}

/// Clean hairline underline tabs.
class GtUnderlineTabs extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final Color? activeIndicatorColor;

  const GtUnderlineTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.activeIndicatorColor,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final cursorColor = activeIndicatorColor ?? palette.accent;

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(bottom: BorderSide(color: palette.divider, width: 1)),
      ),
      child: Row(
        children: labels.asMap().entries.map((entry) {
          final idx = entry.key;
          final label = entry.value;
          final isSelected = idx == selectedIndex;

          return Expanded(
            child: Semantics(
              button: true,
              selected: isSelected,
              inMutuallyExclusiveGroup: true,
              excludeSemantics: true,
              label: '$label, tab ${idx + 1} of ${labels.length}',
              child: InkWell(
                onTap: () => onChanged(idx),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(6, 12, 6, 9),
                        child: Text(
                          label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isSelected ? palette.textPrimary : palette.textSecondary,
                            fontSize: 13.5,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            letterSpacing: -0.15,
                          ),
                        ),
                      ),
                      AnimatedContainer(
                        duration: disableAnimations ? Duration.zero : GtPrimitives.durationFast,
                        curve: Curves.easeOutCubic,
                        width: isSelected ? 28 : 0,
                        height: 3,
                        decoration: BoxDecoration(
                          color: isSelected ? cursorColor : Colors.transparent,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Clean minimal step header for forms & flows.
class GtStepRailHeader extends StatelessWidget {
  final String stepNumber;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const GtStepRailHeader({
    super.key,
    required this.stepNumber,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: palette.surfaceSubtle,
            shape: BoxShape.circle,
          ),
          child: Text(
            stepNumber,
            style: GtTypography.telemetry(
              context,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  ?trailing,
                ],
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Minimal live radar dot/sweep indicator.
class GtRadarSweepVisual extends StatefulWidget {
  final Color accentColor;
  final bool isUnlocked;
  final double size;

  const GtRadarSweepVisual({
    super.key,
    required this.accentColor,
    this.isUnlocked = false,
    this.size = 48,
  });

  @override
  State<GtRadarSweepVisual> createState() => _GtRadarSweepVisualState();
}

class _GtRadarSweepVisualState extends State<GtRadarSweepVisual>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _hasSwept = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 0.88;
      _hasSwept = true;
    } else if (!_hasSwept) {
      _hasSwept = true;
      _controller.animateTo(0.88, curve: Curves.easeOutCubic);
    }
  }

  @override
  void didUpdateWidget(covariant GtRadarSweepVisual oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isUnlocked != oldWidget.isUnlocked &&
        !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0.0).then((_) {
        if (mounted) {
          _controller.value = 0.88;
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: _RadarSweepPainter(
                progress: _controller.value,
                color: widget.accentColor,
                isUnlocked: widget.isUnlocked,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RadarSweepPainter extends CustomPainter {
  final double progress;
  final Color color;
  final bool isUnlocked;

  _RadarSweepPainter({
    required this.progress,
    required this.color,
    required this.isUnlocked,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = math.min(size.width, size.height) / 2 - 2;

    final ringPaint = Paint()
      ..color = color.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (final factor in const [0.42, 0.72, 1.0]) {
      canvas.drawCircle(center, maxRadius * factor, ringPaint);
    }

    final angle = progress * math.pi * 2;
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi / 2.4,
        colors: [
          color.withValues(alpha: 0.0),
          color.withValues(alpha: isUnlocked ? 0.28 : 0.18),
        ],
        transform: GradientRotation(angle),
      ).createShader(Rect.fromCircle(center: center, radius: maxRadius));
    canvas.drawCircle(center, maxRadius, sweepPaint);

    canvas.drawCircle(
      center,
      4.0,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _RadarSweepPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.isUnlocked != isUnlocked;
  }
}
