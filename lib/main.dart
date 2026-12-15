import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'providers/app_state.dart';
import 'providers/location_service.dart';
import 'screens/main_navigation_shell.dart';
import 'theme/app_theme.dart';
import 'widgets/common/vpn_guard.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  final appState = AppState();
  // Restore persisted session before UI mount so eyewitness stays logged in seamlessly
  await appState.loadPersistedSession();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LocationService()),
        ChangeNotifierProvider.value(value: appState),
      ],
      child: const GroundTruthApp(),
    ),
  );
}

class GroundTruthApp extends StatelessWidget {
  final Future<bool> Function()? vpnCheckOverride;

  const GroundTruthApp({super.key, this.vpnCheckOverride});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.select<AppState, ThemeMode>((s) => s.themeMode);

    return MaterialApp(
      title: 'GroundTruth',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      builder: (context, child) {
        return VpnGuard(
          checkVpnOverride: vpnCheckOverride,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const MainNavigationShell(),
    );
  }
}
