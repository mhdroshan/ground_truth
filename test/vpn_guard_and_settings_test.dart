import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:groundtruth/providers/app_state.dart';
import 'package:groundtruth/providers/location_service.dart';
import 'package:groundtruth/screens/settings_screen.dart';
import 'package:groundtruth/services/vpn_detector_io.dart';
import 'package:groundtruth/theme/app_theme.dart';
import 'package:groundtruth/widgets/common/vpn_guard.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SettingsScreen privacy & location options', () {
    testWidgets('hides Device Check and VPN Warning toggles', (tester) async {
      final appState = AppState();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => LocationService()),
            ChangeNotifierProvider.value(value: appState),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Location Tagging'), findsOneWidget);
      expect(find.text('Anonymous Posting'), findsOneWidget);
      expect(find.text('Device Check'), findsNothing);
      expect(find.text('VPN Warning'), findsNothing);
    });
  });

  group('VPN interface name detection', () {
    test('detects common VPN tunnel interfaces and ignores normal interfaces', () {
      expect(isVpnInterfaceName('tun0'), isTrue);
      expect(isVpnInterfaceName('tap0'), isTrue);
      expect(isVpnInterfaceName('ppp0'), isTrue);
      expect(isVpnInterfaceName('wg0'), isTrue);
      expect(isVpnInterfaceName('ipsec0'), isTrue);
      expect(isVpnInterfaceName('l2tp0'), isTrue);

      expect(isVpnInterfaceName('en0'), isFalse);
      expect(isVpnInterfaceName('wlan0'), isFalse);
      expect(isVpnInterfaceName('eth0'), isFalse);
      expect(isVpnInterfaceName('utun0'), isFalse);
    });
  });

  group('VpnGuard', () {
    testWidgets('blocks app usage when VPN is detected and unblocks when cleared',
        (tester) async {
      bool vpnActive = true;
      int buttonTaps = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) {
            return VpnGuard(
              checkVpnOverride: () async => vpnActive,
              child: child!,
            );
          },
          home: Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => buttonTaps++,
                child: const Text('Use App'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Blocking screen is shown
      expect(find.text('VPN Detected'), findsOneWidget);
      expect(find.text('Check Again'), findsOneWidget);

      // Underlying app button cannot be tapped
      await tester.tap(find.text('Use App'), warnIfMissed: false);
      expect(buttonTaps, 0);

      // Disable VPN and tap Check Again
      vpnActive = false;
      await tester.tap(find.text('Check Again'));
      await tester.pumpAndSettle();

      expect(find.text('VPN Detected'), findsNothing);
      await tester.tap(find.text('Use App'));
      expect(buttonTaps, 1);
    });

    testWidgets('re-checks VPN on app resume and blocks if enabled',
        (tester) async {
      bool vpnActive = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) {
            return VpnGuard(
              checkVpnOverride: () async => vpnActive,
              child: child!,
            );
          },
          home: const Scaffold(
            body: Center(child: Text('App Content')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('VPN Detected'), findsNothing);

      // Simulate user enabling VPN in OS settings and returning to app
      vpnActive = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text('VPN Detected'), findsOneWidget);
    });
  });
}
