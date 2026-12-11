import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/event_model.dart';
import '../../theme/app_colors.dart';
import '../../screens/create_post_screen.dart';
import '../../screens/event_detail_screen.dart';

/// Compact On-Site Banner for active geofence zones matching the user's location.
/// Keeps the home feed clean while giving 1-tap access to post or open the zone.
class LiveLocationTagsSlider extends StatefulWidget {
  final List<EventModel> events;

  const LiveLocationTagsSlider({
    super.key,
    required this.events,
  });

  @override
  State<LiveLocationTagsSlider> createState() => _LiveLocationTagsSliderState();
}

class _LiveLocationTagsSliderState extends State<LiveLocationTagsSlider> {
  Timer? _autoSlideTimer;
  int _currentPage = 0;

  int get _itemCount => widget.events.length;
  bool get _isMulti => _itemCount > 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _stopAutoSlide();
    } else if (_isMulti && _autoSlideTimer == null) {
      _startAutoSlide();
    }
  }

  @override
  void didUpdateWidget(covariant LiveLocationTagsSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.events.length != widget.events.length) {
      _stopAutoSlide();
      if (_currentPage >= widget.events.length) {
        _currentPage = 0;
      }
      if (_isMulti && !MediaQuery.disableAnimationsOf(context)) {
        _startAutoSlide();
      }
    }
  }

  @override
  void dispose() {
    _stopAutoSlide();
    super.dispose();
  }

  void _startAutoSlide() {
    _stopAutoSlide();
    if (!_isMulti) return;

    _autoSlideTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
      setState(() {
        _currentPage = (_currentPage + 1) % _itemCount;
      });
    });
  }

  void _stopAutoSlide() {
    _autoSlideTimer?.cancel();
    _autoSlideTimer = null;
  }

  void _stepPage(int delta) {
    if (!_isMulti) return;
    _stopAutoSlide();
    setState(() {
      _currentPage = (_currentPage + delta + _itemCount) % _itemCount;
    });
    if (!MediaQuery.disableAnimationsOf(context)) {
      _startAutoSlide();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.events.isEmpty) {
      return const SizedBox.shrink();
    }

    final palette = context.gt;
    final event = widget.events[_currentPage.clamp(0, _itemCount - 1)];

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      decoration: BoxDecoration(
        color: palette.verifiedSoft,
        borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
        border: Border.all(color: palette.verifiedBorder, width: 1),
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => EventDetailScreen(eventId: event.id),
            ),
          );
        },
        borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 10, 8),
          child: Builder(
            builder: (context) {
              final isLargeText = MediaQuery.textScalerOf(context).scale(14) >= 22;
              final infoRow = Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: palette.verified,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                event.tagName,
                                style: TextStyle(
                                  color: palette.verified,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (_isMulti) ...[
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  '${_currentPage + 1}/$_itemCount',
                                  style: TextStyle(
                                    color: palette.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                        Text(
                          'On-site · ${event.title}',
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 11.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              );

              final reportButton = ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: palette.verified,
                  foregroundColor: palette.onVerified,
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(GtPrimitives.radiusSm),
                  ),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CreatePostScreen(event: event),
                    ),
                  );
                },
                child: const Text('Report', style: TextStyle(fontSize: 12.5)),
              );

              final navButtons = <Widget>[
                if (_isMulti) ...[
                  IconButton(
                    tooltip: 'Previous on-site zone',
                    onPressed: () => _stepPage(-1),
                    icon: Icon(Icons.chevron_left_rounded,
                        size: 20, color: palette.textSecondary),
                  ),
                  IconButton(
                    tooltip: 'Next on-site zone',
                    onPressed: () => _stepPage(1),
                    icon: Icon(Icons.chevron_right_rounded,
                        size: 20, color: palette.textSecondary),
                  ),
                ],
              ];

              if (isLargeText) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    infoRow,
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        ...navButtons,
                        const SizedBox(width: 4),
                        Flexible(child: reportButton),
                      ],
                    ),
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: infoRow),
                  ...navButtons,
                  const SizedBox(width: 4),
                  reportButton,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
