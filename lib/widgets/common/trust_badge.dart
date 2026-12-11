import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

/// Minimalist Trust Confidence Badge with tabular score and reduced-motion support.
class TrustBadge extends StatefulWidget {
  final double confidenceScore;
  final bool isGpsVerified;
  final bool isDeviceAttested;
  final bool isPulsing;
  final String label;
  final VoidCallback? onTap;

  const TrustBadge({
    super.key,
    required this.confidenceScore,
    this.isGpsVerified = true,
    this.isDeviceAttested = true,
    this.isPulsing = false,
    this.label = 'Verified',
    this.onTap,
  });

  @override
  State<TrustBadge> createState() => _TrustBadgeState();
}

class _TrustBadgeState extends State<TrustBadge> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _pulseAnimation = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant TrustBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPulsing != oldWidget.isPulsing) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (widget.isPulsing && !disableAnimations) {
      if (!_animController.isAnimating) {
        _animController.repeat(reverse: true);
      }
    } else {
      _animController.stop();
      _animController.value = 1.0;
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final shouldPulse = widget.isPulsing && !disableAnimations;

    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: palette.verifiedSoft,
        borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (shouldPulse)
            AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, _) {
                return Opacity(
                  opacity: _pulseAnimation.value,
                  child: Icon(
                    Icons.verified_rounded,
                    size: 12,
                    color: palette.verified,
                  ),
                );
              },
            )
          else
            Icon(
              Icons.verified_rounded,
              size: 12,
              color: palette.verified,
            ),
          const SizedBox(width: 4),
          Text(
            '${widget.confidenceScore.toStringAsFixed(0)}%',
            style: TextStyle(
              color: palette.verified,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );

    return Semantics(
      label: '${widget.label} ${widget.confidenceScore.toStringAsFixed(0)} percent confidence',
      button: widget.onTap != null,
      excludeSemantics: true,
      child: widget.onTap != null
          ? Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onTap,
                borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  child: Center(widthFactor: 1.0, heightFactor: 1.0, child: pill),
                ),
              ),
            )
          : pill,
    );
  }
}
