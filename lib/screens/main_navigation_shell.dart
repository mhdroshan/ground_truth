import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../providers/location_service.dart';
import '../theme/app_colors.dart';
import 'home_feed_screen.dart';
import 'map_explorer_screen.dart';
import 'read_screen.dart';
import 'write_screen.dart';
import 'profile_screen.dart';

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 0;

  static const double _wideLayoutBreakpoint = 840.0;
  static const double _extendedRailBreakpoint = 1020.0;

  final List<Widget> _screens = const [
    HomeFeedScreen(),
    ReadScreen(),
    WriteScreen(),
    ProfileScreen(),
  ];

  static const List<_NavDestination> _destinations = [
    _NavDestination(
      label: 'Home',
      outlineIcon: Icons.home_outlined,
      filledIcon: Icons.home_rounded,
    ),
    _NavDestination(
      label: 'Read',
      outlineIcon: Icons.explore_outlined,
      filledIcon: Icons.explore_rounded,
    ),
    _NavDestination(
      label: 'Write',
      outlineIcon: Icons.edit_outlined,
      filledIcon: Icons.edit_rounded,
    ),
    _NavDestination(
      label: 'Profile',
      outlineIcon: Icons.person_outline_rounded,
      filledIcon: Icons.person_rounded,
    ),
  ];

  void _selectDestination(int index) {
    if (_currentIndex == index) return;
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final appState = context.watch<AppState>();
    final locationService = context.watch<LocationService>();
    final hasOnSiteZone =
        appState.getEventsUserIsInside(locationService.currentLocation).isNotEmpty;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= _wideLayoutBreakpoint;
        final isExtended = constraints.maxWidth >= _extendedRailBreakpoint;

        if (isWide) {
          return Scaffold(
            backgroundColor: palette.background,
            body: Row(
              children: [
                _buildWideSidebar(
                  context,
                  extended: isExtended,
                  hasOnSiteZone: hasOnSiteZone,
                  locationService: locationService,
                ),
                VerticalDivider(width: 1, thickness: 1, color: palette.divider),
                Expanded(
                  child: IndexedStack(
                    index: _currentIndex,
                    children: _screens,
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          backgroundColor: palette.background,
          body: IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),
          bottomNavigationBar: _buildFloatingDock(
            context,
            hasOnSiteZone: hasOnSiteZone,
          ),
        );
      },
    );
  }

  Widget _buildWideSidebar(
    BuildContext context, {
    required bool extended,
    required bool hasOnSiteZone,
    required LocationService locationService,
  }) {
    final palette = context.gt;

    return NavigationRail(
      selectedIndex: _currentIndex,
      onDestinationSelected: _selectDestination,
      backgroundColor: palette.surface,
      extended: extended,
      minWidth: 78,
      minExtendedWidth: 228,
      labelType: extended ? NavigationRailLabelType.none : NavigationRailLabelType.all,
      indicatorColor: palette.accentSoft,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
        side: BorderSide(color: palette.accentBorder, width: 0.9),
      ),
      leading: Padding(
        padding: EdgeInsets.fromLTRB(extended ? 16 : 0, 18, extended ? 16 : 0, 20),
        child: extended
            ? SizedBox(
                width: 196,
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(
                          'assets/images/logo.png',
                          width: 28,
                          height: 28,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'GroundTruth',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.35,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              )
            : ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/images/logo.png',
                    width: 28,
                    height: 28,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
      ),
      trailing: Padding(
        padding: EdgeInsets.fromLTRB(extended ? 16 : 0, 16, extended ? 16 : 0, 18),
        child: extended
            ? SizedBox(
                width: 196,
                child: Semantics(
                  button: true,
                  excludeSemantics: true,
                  label: 'Open zones map',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const MapExplorerScreen(),
                        ),
                      );
                    },
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: hasOnSiteZone
                            ? palette.verifiedSoft
                            : palette.surfaceSubtle,
                        borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
                        border: Border.all(
                          color: hasOnSiteZone
                              ? palette.verifiedBorder
                              : palette.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: hasOnSiteZone
                                  ? palette.verified
                                  : (locationService.hasRealGpsFix
                                      ? palette.accent
                                      : palette.textMuted),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              hasOnSiteZone
                                  ? 'On-site · Map'
                                  : (locationService.hasRealGpsFix
                                      ? 'Live GPS · Map'
                                      : 'Zones Map'),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: hasOnSiteZone
                                    ? palette.verified
                                    : palette.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Icon(
                            Icons.map_outlined,
                            size: 16,
                            color: hasOnSiteZone
                                ? palette.verified
                                : palette.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            : IconButton(
                tooltip: 'Zones Map',
                icon: Icon(Icons.map_outlined, color: palette.textSecondary, size: 22),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const MapExplorerScreen(),
                    ),
                  );
                },
              ),
      ),
      selectedIconTheme: IconThemeData(color: palette.accent, size: 22),
      unselectedIconTheme: IconThemeData(color: palette.textSecondary, size: 22),
      selectedLabelTextStyle: TextStyle(
        color: palette.accent,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelTextStyle: TextStyle(
        color: palette.textSecondary,
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
      ),
      destinations: _destinations.asMap().entries.map((entry) {
        final idx = entry.key;
        final d = entry.value;
        final showDot = idx == 2 && hasOnSiteZone;
        return NavigationRailDestination(
          icon: _buildNavIcon(context, d.outlineIcon, showDot: showDot),
          selectedIcon: _buildNavIcon(context, d.filledIcon, showDot: showDot),
          label: Text(d.label),
        );
      }).toList(),
    );
  }

  Widget _buildFloatingDock(
    BuildContext context, {
    required bool hasOnSiteZone,
  }) {
    final palette = context.gt;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: palette.isDark
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.36),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Material(
                color: (palette.isDark ? palette.surfaceElevated : palette.surface)
                    .withValues(alpha: palette.isDark ? 0.90 : 0.94),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: palette.isDark ? palette.borderStrong : palette.border,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: _destinations.asMap().entries.map((entry) {
                      return _buildDockItem(
                        context,
                        entry.key,
                        entry.value,
                        showDot: entry.key == 2 && hasOnSiteZone,
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDockItem(
    BuildContext context,
    int index,
    _NavDestination dest, {
    bool showDot = false,
  }) {
    final palette = context.gt;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final isSelected = _currentIndex == index;
    final itemColor = isSelected ? palette.accent : palette.textSecondary;

    return Expanded(
      child: Semantics(
        selected: isSelected,
        button: true,
        inMutuallyExclusiveGroup: true,
        label: showDot ? '${dest.label} tab, on-site ready' : '${dest.label} tab',
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _selectDestination(index),
            borderRadius: BorderRadius.circular(22),
            child: AnimatedContainer(
              duration: disableAnimations ? Duration.zero : GtPrimitives.durationFast,
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 52),
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
              decoration: BoxDecoration(
                color: isSelected ? palette.accentSoft : Colors.transparent,
                borderRadius: BorderRadius.circular(22),
                border: isSelected
                    ? Border.all(color: palette.accentBorder, width: 0.9)
                    : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildNavIcon(
                    context,
                    isSelected ? dest.filledIcon : dest.outlineIcon,
                    color: itemColor,
                    size: 21,
                    showDot: showDot,
                    ringColor: isSelected ? palette.accentSoft : palette.surface,
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      dest.label,
                      maxLines: 1,
                      softWrap: false,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: itemColor,
                        fontSize: 11,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        letterSpacing: isSelected ? -0.1 : 0.0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavIcon(
    BuildContext context,
    IconData iconData, {
    Color? color,
    double size = 22,
    bool showDot = false,
    Color? ringColor,
  }) {
    final palette = context.gt;
    final iconWidget = Icon(iconData, color: color, size: size);
    if (!showDot) return iconWidget;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        iconWidget,
        Positioned(
          right: -3,
          top: -2,
          child: ExcludeSemantics(
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: palette.verified,
                shape: BoxShape.circle,
                border: Border.all(
                  color: ringColor ?? palette.surface,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NavDestination {
  final String label;
  final IconData outlineIcon;
  final IconData filledIcon;

  const _NavDestination({
    required this.label,
    required this.outlineIcon,
    required this.filledIcon,
  });
}
