import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:groundtruth/main.dart';
import 'package:groundtruth/providers/app_state.dart';
import 'package:groundtruth/providers/location_service.dart';
import 'package:groundtruth/screens/alerts_screen.dart';
import 'package:groundtruth/screens/create_post_screen.dart';
import 'package:groundtruth/screens/create_tag_screen.dart';
import 'package:groundtruth/screens/edit_personal_info_screen.dart';
import 'package:groundtruth/screens/event_detail_screen.dart';
import 'package:groundtruth/screens/home_feed_screen.dart';
import 'package:groundtruth/screens/login_screen.dart';
import 'package:groundtruth/screens/main_navigation_shell.dart';
import 'package:groundtruth/screens/map_explorer_screen.dart';
import 'package:groundtruth/screens/profile_screen.dart';
import 'package:groundtruth/screens/read_screen.dart';
import 'package:groundtruth/screens/settings_screen.dart';
import 'package:groundtruth/screens/verify_location_screen.dart';
import 'package:groundtruth/screens/write_screen.dart';
import 'package:groundtruth/theme/app_theme.dart';
import 'package:groundtruth/widgets/common/minimal_widgets.dart';

class _MockHttpHeaders extends Fake implements HttpHeaders {
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  void forEach(void Function(String name, List<String> values) action) {}
}

class _MockHttpClientResponse extends Fake implements HttpClientResponse {
  static final _body = utf8.encode('{"data": []}');

  @override
  int get statusCode => 200;
  @override
  bool get isRedirect => false;
  @override
  String get reasonPhrase => 'OK';
  @override
  List<RedirectInfo> get redirects => const [];
  @override
  bool get persistentConnection => false;
  @override
  int get contentLength => _body.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  final HttpHeaders headers = _MockHttpHeaders();

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(_body).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}

class _MockHttpClientRequest extends Fake implements HttpClientRequest {
  @override
  final HttpHeaders headers = _MockHttpHeaders();
  @override
  bool followRedirects = true;
  @override
  int maxRedirects = 5;
  @override
  int contentLength = 0;
  @override
  bool persistentConnection = false;
  @override
  bool bufferOutput = true;

  @override
  void add(List<int> data) {}
  @override
  void write(Object? obj) {}
  @override
  Future addStream(Stream<List<int>> stream) async {}
  @override
  Future<HttpClientResponse> close() async => _MockHttpClientResponse();
}

class _TestHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _MockHttpClient();
}

class _MockHttpClient extends Fake implements HttpClient {
  @override
  bool autoUncompress = true;
  @override
  Duration? connectionTimeout;
  @override
  Duration idleTimeout = const Duration(seconds: 15);
  @override
  int? maxConnectionsPerHost;
  @override
  String? userAgent;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _MockHttpClientRequest();
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _MockHttpClientRequest();
  @override
  void close({bool force = false}) {}
}

void main() {
  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = _TestHttpOverrides();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (call) async {
      if (call.method == 'getApplicationCacheDirectory') {
        return Directory.systemTemp.path;
      }
      return null;
    });
  });

  tearDownAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, null);
    HttpOverrides.global = null;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget wrapWithProviders(
    Widget child, {
    required AppState appState,
    required LocationService locationService,
    ThemeMode themeMode = ThemeMode.light,
    MediaQueryData? mediaQuery,
  }) {
    final app = MaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      home: child,
    );

    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: locationService),
        ChangeNotifierProvider.value(value: appState),
      ],
      child: mediaQuery != null ? MediaQuery(data: mediaQuery, child: app) : app,
    );
  }

  group('Redesigned Theme & Persistence Tests', () {
    testWidgets('SettingsScreen switches ThemeMode between System, Light, and Dark and persists it',
        (WidgetTester tester) async {
      final appState = AppState(autoLoadRemote: false, autoRestoreSession: true);
      final locationService = LocationService();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: locationService),
            ChangeNotifierProvider.value(value: appState),
          ],
          child: const GroundTruthApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Default theme mode is system.
      expect(appState.themeMode, ThemeMode.system);
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.system,
      );

      // Open SettingsScreen via its dedicated route directly.
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: locationService),
            ChangeNotifierProvider.value(value: appState),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: appState.themeMode,
            home: Builder(
              builder: (context) => Consumer<AppState>(
                builder: (_, state, _) => const SettingsScreen(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('APPEARANCE'), findsOneWidget);
      expect(find.byType(GtSegmentedBar), findsOneWidget);

      // Tap "Dark" option inside APPEARANCE segmented control
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      expect(appState.themeMode, ThemeMode.dark);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('groundtruth_theme_mode'), 'dark');

      // Verify reloaded AppState restores persisted ThemeMode.dark
      final reloadedState = AppState(autoLoadRemote: false, autoRestoreSession: false);
      await reloadedState.loadPersistedSession();
      expect(reloadedState.themeMode, ThemeMode.dark);

      // Tap "Light" option inside SettingsScreen
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(appState.themeMode, ThemeMode.light);
      expect(prefs.getString('groundtruth_theme_mode'), 'light');
    });
  });

  group('Responsive Layout Shell Tests', () {
    testWidgets('MainNavigationShell renders bottom navigation pill on compact viewport (<840px)',
        (WidgetTester tester) async {
      final appState = AppState(autoLoadRemote: false, autoRestoreSession: false);
      final locationService = LocationService();

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        wrapWithProviders(
          const MainNavigationShell(),
          appState: appState,
          locationService: locationService,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsNothing);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Read'), findsOneWidget);
      expect(find.text('Write'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });

    testWidgets('MainNavigationShell renders NavigationRail on wide viewport (>=840px)',
        (WidgetTester tester) async {
      final appState = AppState(autoLoadRemote: false, autoRestoreSession: false);
      final locationService = LocationService();

      tester.view.physicalSize = const Size(1024, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        wrapWithProviders(
          const MainNavigationShell(),
          appState: appState,
          locationService: locationService,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Read'), findsOneWidget);
      expect(find.text('Write'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });
  });

  group('Accessibility Guidelines Sweep (Light, Dark & Reduced Motion)', () {
    Future<void> assertScreenAccessible(
      WidgetTester tester, {
      required Widget screen,
      required ThemeMode themeMode,
      LocationService? customLocationService,
      AppState? customAppState,
    }) async {
      final handle = tester.ensureSemantics();
      try {
        final appState =
            customAppState ?? AppState(autoLoadRemote: false, autoRestoreSession: false);
        final locationService = customLocationService ?? LocationService();

        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          wrapWithProviders(
            screen,
            appState: appState,
            locationService: locationService,
            themeMode: themeMode,
            mediaQuery: const MediaQueryData(
              size: Size(412, 915),
              disableAnimations: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      } finally {
        handle.dispose();
      }
    }

    testWidgets('SettingsScreen passes WCAG contrast & tap target guidelines in Light & Dark',
        (WidgetTester tester) async {
      await assertScreenAccessible(
        tester,
        screen: const SettingsScreen(),
        themeMode: ThemeMode.light,
      );
      await assertScreenAccessible(
        tester,
        screen: const SettingsScreen(),
        themeMode: ThemeMode.dark,
      );
    });

    testWidgets('LoginScreen passes WCAG contrast & tap target guidelines in Light & Dark',
        (WidgetTester tester) async {
      await assertScreenAccessible(
        tester,
        screen: const LoginScreen(),
        themeMode: ThemeMode.light,
      );
      await assertScreenAccessible(
        tester,
        screen: const LoginScreen(),
        themeMode: ThemeMode.dark,
      );
    });

    testWidgets('AlertsScreen passes WCAG contrast & tap target guidelines in Light & Dark',
        (WidgetTester tester) async {
      await assertScreenAccessible(
        tester,
        screen: const AlertsScreen(),
        themeMode: ThemeMode.light,
      );
      await assertScreenAccessible(
        tester,
        screen: const AlertsScreen(),
        themeMode: ThemeMode.dark,
      );
    });

    testWidgets('WriteScreen & ReadScreen pass tap target and contrast guidelines',
        (WidgetTester tester) async {
      await assertScreenAccessible(
        tester,
        screen: const WriteScreen(),
        themeMode: ThemeMode.light,
      );
      await assertScreenAccessible(
        tester,
        screen: const ReadScreen(),
        themeMode: ThemeMode.dark,
      );
    });

    testWidgets('HomeFeedScreen passes WCAG contrast & tap target guidelines in Light & Dark',
        (WidgetTester tester) async {
      await assertScreenAccessible(
        tester,
        screen: const HomeFeedScreen(),
        themeMode: ThemeMode.light,
      );
      await assertScreenAccessible(
        tester,
        screen: const HomeFeedScreen(),
        themeMode: ThemeMode.dark,
      );
    });

    testWidgets('ProfileScreen & EventDetailScreen & CreateTagScreen pass WCAG guidelines',
        (WidgetTester tester) async {
      final probeState = AppState(autoLoadRemote: false, autoRestoreSession: false);
      final firstEventId = probeState.events.first.id;

      await assertScreenAccessible(
        tester,
        screen: const ProfileScreen(),
        themeMode: ThemeMode.light,
      );
      await assertScreenAccessible(
        tester,
        screen: const ProfileScreen(),
        themeMode: ThemeMode.dark,
      );
      await assertScreenAccessible(
        tester,
        screen: EventDetailScreen(eventId: firstEventId),
        themeMode: ThemeMode.light,
      );
      await assertScreenAccessible(
        tester,
        screen: const CreateTagScreen(),
        themeMode: ThemeMode.light,
      );
    });

    testWidgets('On-site HomeFeedScreen, CreatePostScreen, MapExplorer & Utility Screens pass WCAG guidelines',
        (WidgetTester tester) async {
      final probeState = AppState(autoLoadRemote: false, autoRestoreSession: false);
      final firstEvent = probeState.events.first;
      final onSiteLoc = LocationService();
      onSiteLoc.setLocationFix(
        firstEvent.center.latitude,
        firstEvent.center.longitude,
        4.0,
        label: firstEvent.cleanLocation,
      );

      await assertScreenAccessible(
        tester,
        screen: const HomeFeedScreen(),
        themeMode: ThemeMode.light,
        customLocationService: onSiteLoc,
      );
      await assertScreenAccessible(
        tester,
        screen: const HomeFeedScreen(),
        themeMode: ThemeMode.dark,
        customLocationService: onSiteLoc,
      );
      await assertScreenAccessible(
        tester,
        screen: CreatePostScreen(event: firstEvent),
        themeMode: ThemeMode.light,
        customLocationService: onSiteLoc,
      );
      await assertScreenAccessible(
        tester,
        screen: const MapExplorerScreen(),
        themeMode: ThemeMode.light,
        customLocationService: onSiteLoc,
      );
      await assertScreenAccessible(
        tester,
        screen: const EditPersonalInfoScreen(),
        themeMode: ThemeMode.light,
      );
      await assertScreenAccessible(
        tester,
        screen: VerifyLocationScreen(event: firstEvent),
        themeMode: ThemeMode.light,
        customLocationService: onSiteLoc,
      );
      await assertScreenAccessible(
        tester,
        screen: const MainNavigationShell(),
        themeMode: ThemeMode.light,
        customLocationService: onSiteLoc,
      );
      await assertScreenAccessible(
        tester,
        screen: const MainNavigationShell(),
        themeMode: ThemeMode.dark,
        customLocationService: onSiteLoc,
      );
    });

    testWidgets('Redesigned screens withstand 2.0x text scaling without layout overflow',
        (WidgetTester tester) async {
      final appState = AppState(autoLoadRemote: false, autoRestoreSession: false);
      final firstEvent = appState.events.first;
      final locationService = LocationService();
      locationService.setLocationFix(
        firstEvent.center.latitude,
        firstEvent.center.longitude,
        4.0,
        label: firstEvent.cleanLocation,
      );

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final screen in <Widget>[
        const MainNavigationShell(),
        const HomeFeedScreen(),
        const WriteScreen(),
        const ReadScreen(),
        const ProfileScreen(),
        const SettingsScreen(),
        const AlertsScreen(),
        const LoginScreen(),
        EventDetailScreen(eventId: firstEvent.id),
        CreatePostScreen(event: firstEvent),
        const CreateTagScreen(),
        const EditPersonalInfoScreen(),
      ]) {
        await tester.pumpWidget(
          wrapWithProviders(
            screen,
            appState: appState,
            locationService: locationService,
            mediaQuery: const MediaQueryData(
              size: Size(390, 844),
              textScaler: TextScaler.linear(2.0),
              disableAnimations: true,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final err = tester.takeException();
        if (err != null) {
          fail('${screen.runtimeType} failed at 2.0x text scale: $err');
        }
      }
    });
  });
}
