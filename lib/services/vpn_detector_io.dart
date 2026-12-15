import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const MethodChannel _vpnChannel = MethodChannel('com.groundtruth.groundtruth/vpn');

/// True when running under `flutter test`.
bool get isVpnTestEnvironment => Platform.environment.containsKey('FLUTTER_TEST');

/// Returns true if a network interface name corresponds to a VPN tunnel.
bool isVpnInterfaceName(String name) {
  final lower = name.toLowerCase();
  return lower.contains('tun') && !lower.startsWith('utun') ||
      lower.contains('tap') ||
      lower.contains('ppp') ||
      lower.contains('pptp') ||
      lower.contains('l2tp') ||
      lower.contains('ipsec') ||
      lower.startsWith('wg');
}

/// Checks whether a VPN connection is currently active on this device.
Future<bool> isVpnActive() async {
  if (Platform.environment.containsKey('FLUTTER_TEST')) {
    return false;
  }

  if (Platform.isAndroid || Platform.isIOS) {
    try {
      final result = await _vpnChannel.invokeMethod<bool>('isVpnActive');
      if (result != null) return result;
    } on MissingPluginException {
      // Fall through to interface inspection if native channel is unavailable.
    } catch (e) {
      debugPrint('VPN channel check error: $e');
    }
  }

  try {
    final interfaces = await NetworkInterface.list(
      includeLoopback: false,
      includeLinkLocal: false,
    );
    for (final interface in interfaces) {
      if (isVpnInterfaceName(interface.name)) {
        return true;
      }
    }
  } catch (e) {
    debugPrint('NetworkInterface VPN check error: $e');
  }

  return false;
}
