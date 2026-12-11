import 'dart:async';
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';

class VoiceNotePlayer extends StatefulWidget {
  final int durationSeconds;
  final List<double>? waveform;

  const VoiceNotePlayer({
    super.key,
    required this.durationSeconds,
    this.waveform,
  });

  @override
  State<VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<VoiceNotePlayer> {
  bool _isPlaying = false;
  int _currentSeconds = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _togglePlay() {
    setState(() {
      _isPlaying = !_isPlaying;
    });

    if (_isPlaying) {
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (_currentSeconds >= widget.durationSeconds) {
          timer.cancel();
          setState(() {
            _isPlaying = false;
            _currentSeconds = 0;
          });
        } else {
          setState(() {
            _currentSeconds++;
          });
        }
      });
    } else {
      _timer?.cancel();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final bars = widget.waveform ??
        [0.3, 0.5, 0.8, 0.4, 0.9, 0.7, 0.3, 0.6, 0.8, 0.5, 0.4, 0.7, 0.9, 0.6, 0.3, 0.5];

    final progressRatio = widget.durationSeconds > 0
        ? (_currentSeconds / widget.durationSeconds).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: palette.surfaceSubtle,
        borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
        border: Border.all(color: palette.border, width: 1),
      ),
      child: Row(
        children: [
          Semantics(
            label: _isPlaying ? 'Pause voice note' : 'Play voice note',
            button: true,
            excludeSemantics: true,
            child: InkWell(
              onTap: _togglePlay,
              borderRadius: BorderRadius.circular(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Center(
                  widthFactor: 1.0,
                  heightFactor: 1.0,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: palette.verified,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: palette.onVerified,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 30,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: bars.asMap().entries.map((entry) {
                  final barIdx = entry.key;
                  final heightFraction = entry.value;
                  final barProgress = barIdx / bars.length;
                  final isPassed = barProgress <= progressRatio;

                  return AnimatedContainer(
                    duration: disableAnimations ? Duration.zero : GtPrimitives.durationFast,
                    width: 3,
                    height: 26 * heightFraction.clamp(0.25, 1.0),
                    decoration: BoxDecoration(
                      color: isPassed ? palette.ink : palette.borderControl,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: palette.border),
            ),
            child: Text(
              _formatTime(_isPlaying ? _currentSeconds : widget.durationSeconds),
              style: GtTypography.telemetry(
                context,
                fontSize: 10.5,
                color: palette.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
