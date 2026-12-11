import 'package:flutter/material.dart';
import '../../models/post_model.dart';
import '../../theme/app_colors.dart';

class PollWidget extends StatelessWidget {
  final List<PollOption> options;
  final String? userVotedOptionId;
  final bool isInsideGeofence;
  final bool isOwnPost;
  final Function(String optionId) onVote;

  const PollWidget({
    super.key,
    required this.options,
    this.userVotedOptionId,
    this.isInsideGeofence = true,
    this.isOwnPost = false,
    required this.onVote,
  });

  static const List<String> _optionLetters = ['A', 'B', 'C', 'D', 'E', 'F'];

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final totalVotes = options.fold<int>(0, (sum, opt) => sum + opt.votes);
    final hasVoted = userVotedOptionId != null;
    final showResults = !isInsideGeofence || hasVoted;
    final canVote = isInsideGeofence;

    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceSubtle,
        borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
        border: Border.all(color: palette.border, width: 1),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.how_to_vote_outlined, size: 15, color: palette.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    'Poll',
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: !isInsideGeofence
                        ? palette.surface
                        : (hasVoted ? palette.verifiedSoft : palette.accentSoft),
                    borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
                    border: Border.all(
                      color: !isInsideGeofence
                          ? palette.border
                          : (hasVoted ? palette.verifiedBorder : palette.accentBorder),
                      width: 0.9,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        !isInsideGeofence
                            ? Icons.lock_outline_rounded
                            : (hasVoted ? Icons.check_circle_rounded : Icons.my_location_rounded),
                        size: 11,
                        color: !isInsideGeofence
                            ? palette.textMuted
                            : (hasVoted ? palette.verified : palette.accent),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          !isInsideGeofence
                              ? 'View Only'
                              : (hasVoted ? 'Voted' : 'On-Site Vote'),
                          style: TextStyle(
                            color: !isInsideGeofence
                                ? palette.textMuted
                                : (hasVoted ? palette.verified : palette.accent),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...options.asMap().entries.map((entry) {
            final idx = entry.key;
            final option = entry.value;
            final isSelected = userVotedOptionId == option.id;
            final percentage = totalVotes > 0 ? (option.votes / totalVotes) : 0.0;
            final letter = idx < _optionLetters.length ? _optionLetters[idx] : '${idx + 1}';

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Semantics(
                button: true,
                selected: isSelected,
                inMutuallyExclusiveGroup: true,
                excludeSemantics: true,
                label: showResults
                    ? 'Poll option $letter: ${option.text}, ${(percentage * 100).toStringAsFixed(0)} percent, ${option.votes} votes'
                    : 'Poll option $letter: ${option.text}',
                hint: !canVote
                    ? 'Voting restricted outside zone.'
                    : (hasVoted ? 'Tap to change vote' : 'Tap to vote'),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => onVote(option.id),
                    borderRadius: BorderRadius.circular(GtPrimitives.radiusSm),
                    child: AnimatedContainer(
                      duration: disableAnimations ? Duration.zero : GtPrimitives.durationFast,
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(GtPrimitives.radiusSm),
                        border: Border.all(
                          color: isSelected
                              ? palette.verified
                              : (showResults ? palette.border : palette.borderStrong),
                          width: isSelected ? 1.5 : 1.0,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          if (showResults)
                            Positioned.fill(
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: percentage.clamp(totalVotes > 0 ? 0.02 : 0.0, 1.0),
                                child: AnimatedContainer(
                                  duration: disableAnimations
                                      ? Duration.zero
                                      : const Duration(milliseconds: 350),
                                  curve: Curves.easeOutCubic,
                                  color: isSelected
                                      ? palette.verifiedSoft
                                      : palette.surfaceSubtle,
                                ),
                              ),
                            ),
                          Container(
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            child: Row(
                              children: [
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? palette.verified
                                        : palette.surfaceSubtle,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected ? palette.verified : palette.borderStrong,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: isSelected
                                      ? Icon(Icons.check, size: 14, color: palette.onVerified)
                                      : Text(
                                          letter,
                                          style: TextStyle(
                                            color: palette.textSecondary,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    option.text,
                                    style: TextStyle(
                                      color: isSelected ? palette.verified : palette.textPrimary,
                                      fontSize: 13.5,
                                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (showResults) ...[
                                  const SizedBox(width: 10),
                                  Text(
                                    '${(percentage * 100).toStringAsFixed(0)}%',
                                    style: TextStyle(
                                      color: isSelected ? palette.verified : palette.textPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: const [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
