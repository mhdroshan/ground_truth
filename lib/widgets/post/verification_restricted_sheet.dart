import 'package:flutter/material.dart';
import '../../models/event_model.dart';
import '../../theme/app_colors.dart';
import '../../utils/geofence_math.dart';
import '../common/minimal_widgets.dart';

class VerificationRestrictedSheet extends StatelessWidget {
  final EventModel event;
  final double distanceMeters;
  final VoidCallback? onOpenComments;
  final String? customTitle;
  final String? customMessage;

  const VerificationRestrictedSheet({
    super.key,
    required this.event,
    required this.distanceMeters,
    this.onOpenComments,
    this.customTitle,
    this.customMessage,
  });

  static void show(
    BuildContext context, {
    required EventModel event,
    required double distanceMeters,
    VoidCallback? onOpenComments,
    String? customTitle,
    String? customMessage,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => VerificationRestrictedSheet(
        event: event,
        distanceMeters: distanceMeters,
        onOpenComments: onOpenComments,
        customTitle: customTitle,
        customMessage: customMessage,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;

    return GtSheetWrapper(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.pop(context),
                icon: Icon(Icons.close_rounded, color: palette.textSecondary),
              ),
            ),
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: palette.warningSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.lock_outline_rounded, size: 24, color: palette.warning),
            ),
            const SizedBox(height: 14),
            Semantics(
              header: true,
              child: Text(
                customTitle ?? 'On-Site Only',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 8),
            GtStatusChip(
              label: '${event.tagName} · ${GeofenceMath.formatDistance(distanceMeters)} away',
              foreground: palette.accent,
              background: palette.accentSoft,
              borderColor: palette.accentBorder,
              softWrap: true,
            ),
            const SizedBox(height: 12),
            Text(
              customMessage ??
                  'Only people inside ${event.tagName} (${event.formattedRadius}) can post or vote.',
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
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  if (onOpenComments != null) onOpenComments!();
                },
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 17),
                label: const Text('Comment Instead'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
