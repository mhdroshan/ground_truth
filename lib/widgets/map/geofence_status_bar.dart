import 'package:flutter/material.dart';
import '../../models/event_model.dart';
import '../../providers/location_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/geofence_math.dart';

class GeofenceStatusBar extends StatelessWidget {
  final EventModel event;
  final LocationService locationService;
  final VoidCallback? onInspectVerification;

  const GeofenceStatusBar({
    super.key,
    required this.event,
    required this.locationService,
    this.onInspectVerification,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final eval = locationService.evaluateVerificationForEvent(event);
    final isInside = eval.isInsideGeofence;
    final isClean = eval.mockLocationPassed && eval.rootJailbreakPassed;

    final Color bgColor;
    final Color borderColor;
    final Color accentColor;
    final IconData iconData;
    final String statusTitle;
    final String statusSubtitle;

    if (!isClean) {
      bgColor = palette.dangerSoft;
      borderColor = palette.dangerBorder;
      accentColor = palette.danger;
      iconData = Icons.gpp_bad_rounded;
      statusTitle = 'SECURITY INTEGRITY VIOLATION DETECTED';
      statusSubtitle = eval.mockLocationPassed
          ? 'Device environment compromised (Root/Jailbreak flagged)'
          : 'Mock GPS / Fake location provider active. Posting blocked.';
    } else if (isInside) {
      bgColor = palette.verifiedSoft;
      borderColor = palette.verifiedBorder;
      accentColor = palette.verified;
      iconData = Icons.verified_user_rounded;
      statusTitle = 'GEOFENCE VERIFIED · ON-SITE EYEWITNESS';
      statusSubtitle =
          'GNSS Precision <${locationService.gpsAccuracyMeters.toStringAsFixed(1)}m · Authorized to contribute posts & comments';
    } else {
      bgColor = palette.surfaceSubtle;
      borderColor = palette.border;
      accentColor = palette.warning;
      iconData = Icons.visibility_outlined;
      statusTitle = 'OBSERVER MODE (READ-ONLY)';
      statusSubtitle =
          'You are ${GeofenceMath.formatDistance(eval.distanceMeters)} away. Submissions restricted to physical eyewitnesses.';
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(iconData, color: accentColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          statusTitle,
                          style: TextStyle(
                            color: accentColor,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.55,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isInside && isClean) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'ACTIVE',
                            style: TextStyle(
                              color: accentColor,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    statusSubtitle,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 11.5,
                      height: 1.38,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (onInspectVerification != null) ...[
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Inspect verification checks',
              icon: Icon(Icons.chevron_right_rounded, color: palette.textPrimary),
              onPressed: onInspectVerification,
            ),
          ],
        ],
      ),
    );
  }
}
