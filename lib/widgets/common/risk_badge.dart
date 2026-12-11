import 'package:flutter/material.dart';
import '../../models/event_model.dart';
import '../../theme/app_colors.dart';

/// Accessible Risk Badge pairing semantic icon + short label.
class RiskBadge extends StatelessWidget {
  final RiskLevel riskLevel;

  const RiskBadge({super.key, required this.riskLevel});

  IconData _iconFor(RiskLevel level) {
    switch (level) {
      case RiskLevel.critical:
        return Icons.error_outline_rounded;
      case RiskLevel.high:
        return Icons.warning_amber_rounded;
      case RiskLevel.moderate:
        return Icons.info_outline_rounded;
      case RiskLevel.low:
        return Icons.check_circle_outline_rounded;
    }
  }

  String _shortLabel(RiskLevel level) {
    switch (level) {
      case RiskLevel.critical:
        return 'Critical';
      case RiskLevel.high:
        return 'High';
      case RiskLevel.moderate:
        return 'Moderate';
      case RiskLevel.low:
        return 'Low';
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final Color fg;
    final Color bg;
    final Color border;

    switch (riskLevel) {
      case RiskLevel.critical:
        fg = palette.danger;
        bg = palette.dangerSoft;
        border = palette.dangerBorder;
        break;
      case RiskLevel.high:
        fg = palette.warning;
        bg = palette.warningSoft;
        border = palette.warningBorder;
        break;
      case RiskLevel.moderate:
        fg = palette.accent;
        bg = palette.accentSoft;
        border = palette.accentBorder;
        break;
      case RiskLevel.low:
        fg = palette.verified;
        bg = palette.verifiedSoft;
        border = palette.verifiedBorder;
        break;
    }

    final short = _shortLabel(riskLevel);

    return Semantics(
      label: 'Risk $short',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
          border: Border.all(color: border, width: 0.9),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_iconFor(riskLevel), size: 12, color: fg),
            const SizedBox(width: 4),
            Text(
              short,
              style: TextStyle(
                color: fg,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
