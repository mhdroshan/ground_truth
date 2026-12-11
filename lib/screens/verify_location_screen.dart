import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/event_model.dart';
import '../providers/location_service.dart';
import '../theme/app_colors.dart';
import '../widgets/map/tactical_radar_map.dart';
import '../widgets/common/minimal_widgets.dart';
import 'create_post_screen.dart';

class VerifyLocationScreen extends StatelessWidget {
  final EventModel event;

  const VerifyLocationScreen({super.key, required this.event});

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final locationService = context.watch<LocationService>();
    final eval = locationService.evaluateVerificationForEvent(event);

    return Scaffold(
      backgroundColor: palette.surface,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: Icon(Icons.arrow_back_rounded, color: palette.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Location Check'),
      ),
      body: SingleChildScrollView(
        child: ResponsiveContainer(
          maxWidth: 680,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TacticalRadarMap(
                event: event,
                userLocation: locationService.currentLocation,
                height: 240,
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Readiness',
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${eval.confidenceScore.toStringAsFixed(0)}%',
                    style: TextStyle(
                      color: eval.isInsideGeofence ? palette.verified : palette.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (eval.confidenceScore / 100).clamp(0.05, 1.0),
                  minHeight: 5,
                  backgroundColor: palette.surfaceSubtle,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    eval.isInsideGeofence ? palette.verified : palette.ink,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
                  border: Border.all(color: palette.border),
                ),
                child: Column(
                  children: [
                    _buildChecklistRow(
                      context,
                      'GPS Signal',
                      eval.accuracyPassed ? 'Strong' : 'Weak',
                      eval.accuracyPassed,
                    ),
                    Divider(height: 1, color: palette.divider),
                    _buildChecklistRow(
                      context,
                      'Device Check',
                      eval.rootJailbreakPassed && eval.mockLocationPassed ? 'Passed' : 'Failed',
                      eval.rootJailbreakPassed && eval.mockLocationPassed,
                    ),
                    Divider(height: 1, color: palette.divider),
                    _buildChecklistRow(
                      context,
                      'Inside Zone',
                      eval.isInsideGeofence ? 'Yes' : 'No',
                      eval.isInsideGeofence,
                    ),
                    Divider(height: 1, color: palette.divider),
                    _buildChecklistRow(
                      context,
                      'Ready to Post',
                      eval.canPost ? 'Yes' : 'No',
                      eval.canPost,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: double.infinity, minHeight: 50),
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        eval.isInsideGeofence ? palette.verified : palette.surfaceSubtle,
                    foregroundColor:
                        eval.isInsideGeofence ? palette.onVerified : palette.textPrimary,
                    side: BorderSide(
                      color: eval.isInsideGeofence ? palette.verified : palette.border,
                    ),
                  ),
                  onPressed: eval.isInsideGeofence
                      ? () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => CreatePostScreen(event: event),
                            ),
                          );
                        }
                      : () {
                          showGtSnackBar(
                            context,
                            tone: GtSnackTone.danger,
                            icon: Icons.lock_outline_rounded,
                            message: 'Move inside ${event.tagName} (${event.formattedRadius}) to post.',
                          );
                        },
                  icon: Icon(
                    eval.isInsideGeofence
                        ? Icons.arrow_forward_rounded
                        : Icons.lock_outline_rounded,
                    size: 18,
                  ),
                  label: Text(
                    eval.isInsideGeofence ? 'Continue' : 'Outside Zone',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChecklistRow(
    BuildContext context,
    String title,
    String status,
    bool isSuccess,
  ) {
    final palette = context.gt;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: isSuccess ? palette.verifiedSoft : palette.dangerSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isSuccess ? Icons.check_rounded : Icons.close_rounded,
              color: isSuccess ? palette.verified : palette.danger,
              size: 14,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            status,
            style: TextStyle(
              color: isSuccess ? palette.verified : palette.danger,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
