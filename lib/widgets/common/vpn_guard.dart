import 'dart:async';
import 'package:flutter/material.dart';
import '../../services/vpn_detector_helper.dart';
import '../../theme/app_colors.dart';
import 'minimal_widgets.dart';

/// Blocks access to the entire app whenever a VPN connection is detected.
class VpnGuard extends StatefulWidget {
  final Widget child;
  final Future<bool> Function()? checkVpnOverride;

  const VpnGuard({
    super.key,
    required this.child,
    this.checkVpnOverride,
  });

  @override
  State<VpnGuard> createState() => _VpnGuardState();
}

class _VpnGuardState extends State<VpnGuard> with WidgetsBindingObserver {
  bool _isVpnDetected = false;
  bool _isChecking = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkVpn();
    if (widget.checkVpnOverride == null && !isVpnTestEnvironment) {
      _pollTimer = Timer.periodic(
        const Duration(seconds: 3),
        (_) => _checkVpn(),
      );
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkVpn();
    }
  }

  Future<void> _checkVpn() async {
    if (_isChecking) return;
    _isChecking = true;
    try {
      final detected = await (widget.checkVpnOverride ?? isVpnActive)();
      if (!mounted) return;
      if (detected != _isVpnDetected) {
        setState(() => _isVpnDetected = detected);
      }
    } finally {
      _isChecking = false;
    }
  }

  Future<void> _manualRetry() async {
    if (_isChecking) return;
    setState(() => _isChecking = true);
    try {
      final detected = await (widget.checkVpnOverride ?? isVpnActive)();
      if (!mounted) return;
      setState(() {
        _isVpnDetected = detected;
        _isChecking = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _isChecking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ExcludeSemantics(
          excluding: _isVpnDetected,
          child: IgnorePointer(
            ignoring: _isVpnDetected,
            child: widget.child,
          ),
        ),
        if (_isVpnDetected)
          Positioned.fill(
            child: PopScope(
              canPop: false,
              child: _VpnBlockedScreen(
                isChecking: _isChecking,
                onRetry: _manualRetry,
              ),
            ),
          ),
      ],
    );
  }
}

class _VpnBlockedScreen extends StatelessWidget {
  final bool isChecking;
  final VoidCallback onRetry;

  const _VpnBlockedScreen({
    required this.isChecking,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Center(
          child: ResponsiveContainer(
            maxWidth: 420,
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: palette.dangerSoft,
                    borderRadius: BorderRadius.circular(GtPrimitives.radiusLg),
                    border: Border.all(color: palette.dangerBorder),
                  ),
                  child: Icon(
                    Icons.vpn_lock_rounded,
                    color: palette.danger,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'VPN Detected',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'GroundTruth requires a direct network connection to verify your physical location. Please disable your VPN or proxy to continue using the app.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 14.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 26),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: double.infinity,
                    minHeight: 48,
                  ),
                  child: ElevatedButton.icon(
                    onPressed: isChecking ? null : onRetry,
                    icon: isChecking
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(isChecking ? 'Checking...' : 'Check Again'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
