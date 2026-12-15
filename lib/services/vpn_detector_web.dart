/// True when running under `flutter test`.
bool get isVpnTestEnvironment => false;

/// Web browsers cannot inspect OS network interfaces or VPN state directly.
Future<bool> isVpnActive() async => false;
