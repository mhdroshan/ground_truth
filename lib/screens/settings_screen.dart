import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/common/minimal_widgets.dart';
import '../widgets/common/safe_image.dart';
import 'edit_personal_info_screen.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _gpsTagging = true;
  bool _deviceIntegrity = true;
  bool _vpnDetection = false;
  bool _anonymousReporting = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final appState = context.watch<AppState>();
    final currentUser = appState.currentUser;

    return Scaffold(
      backgroundColor: palette.surface,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: Icon(Icons.arrow_back_rounded, color: palette.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Settings'),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: ResponsiveContainer(
              maxWidth: 680,
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Profile summary row
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const EditPersonalInfoScreen(),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      child: Row(
                        children: [
                          UserAvatarWidget(
                            avatarUrl: currentUser.avatarUrl,
                            radius: 24,
                            name: currentUser.name,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  currentUser.name,
                                  style: TextStyle(
                                    color: palette.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${currentUser.handle} · ${currentUser.tier}',
                                  style: TextStyle(
                                    color: palette.textSecondary,
                                    fontSize: 12.5,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded,
                              color: palette.textMuted, size: 20),
                        ],
                      ),
                    ),
                  ),
                  Divider(height: 1, color: palette.divider),

                  // Theme section
                  _buildSectionLabel(context, 'APPEARANCE'),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                    child: GtSegmentedBar(
                      labels: const ['System', 'Light', 'Dark'],
                      icons: const [
                        Icons.brightness_auto_outlined,
                        Icons.light_mode_outlined,
                        Icons.dark_mode_outlined,
                      ],
                      selectedIndex: appState.themeMode == ThemeMode.system
                          ? 0
                          : (appState.themeMode == ThemeMode.light ? 1 : 2),
                      onChanged: (idx) {
                        final modes = [ThemeMode.system, ThemeMode.light, ThemeMode.dark];
                        appState.setThemeMode(modes[idx]);
                      },
                    ),
                  ),
                  Divider(height: 1, color: palette.divider),

                  // Account section
                  _buildSectionLabel(context, 'ACCOUNT'),
                  _buildListTile(
                    context,
                    icon: Icons.person_outline_rounded,
                    title: 'Personal Info',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const EditPersonalInfoScreen(),
                        ),
                      );
                    },
                  ),
                  Divider(height: 1, color: palette.divider, indent: 56),
                  _buildListTile(
                    context,
                    icon: Icons.shield_outlined,
                    title: 'Security & Keys',
                  ),
                  Divider(height: 1, color: palette.divider, indent: 56),
                  _buildListTile(
                    context,
                    icon: Icons.badge_outlined,
                    title: 'Credentials',
                  ),
                  Divider(height: 1, color: palette.divider),

                  // Verification & Privacy section
                  _buildSectionLabel(context, 'PRIVACY & LOCATION'),
                  _buildSwitchRow(
                    context,
                    icon: Icons.my_location_rounded,
                    title: 'Location Tagging',
                    value: _gpsTagging,
                    onChanged: (val) => setState(() => _gpsTagging = val),
                  ),
                  Divider(height: 1, color: palette.divider, indent: 56),
                  _buildSwitchRow(
                    context,
                    icon: Icons.verified_user_outlined,
                    title: 'Device Check',
                    value: _deviceIntegrity,
                    onChanged: (val) => setState(() => _deviceIntegrity = val),
                  ),
                  Divider(height: 1, color: palette.divider, indent: 56),
                  _buildSwitchRow(
                    context,
                    icon: Icons.vpn_lock_outlined,
                    title: 'VPN Warning',
                    value: _vpnDetection,
                    onChanged: (val) => setState(() => _vpnDetection = val),
                  ),
                  Divider(height: 1, color: palette.divider, indent: 56),
                  _buildSwitchRow(
                    context,
                    icon: Icons.visibility_off_outlined,
                    title: 'Anonymous Posting',
                    value: _anonymousReporting,
                    onChanged: (val) => setState(() => _anonymousReporting = val),
                  ),
                  Divider(height: 1, color: palette.divider),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 36),
                    child: appState.isLoggedIn
                        ? ConstrainedBox(
                            constraints:
                                const BoxConstraints(minWidth: double.infinity, minHeight: 48),
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: palette.danger,
                                side: BorderSide(color: palette.dangerBorder),
                              ),
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: const Text('Log Out',
                                        style: TextStyle(fontWeight: FontWeight.w700)),
                                    content: Text('Log out of ${currentUser.name}?'),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(ctx),
                                        child: const Text('Cancel'),
                                      ),
                                      TextButton(
                                        onPressed: () {
                                          Navigator.pop(ctx);
                                          appState.logout();
                                          showGtSnackBar(
                                            context,
                                            message: 'Logged out',
                                          );
                                        },
                                        child: Text('Log Out',
                                            style: TextStyle(
                                                color: palette.danger,
                                                fontWeight: FontWeight.w700)),
                                      ),
                                    ],
                                  ),
                                );
                              },
                              child: const Text('Log Out'),
                            ),
                          )
                        : ConstrainedBox(
                            constraints:
                                const BoxConstraints(minWidth: double.infinity, minHeight: 48),
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                                );
                              },
                              child: const Text('Log In'),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
      child: Text(label, style: GtTypography.labelCaps(context)),
    );
  }

  Widget _buildListTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    VoidCallback? onTap,
  }) {
    final palette = context.gt;

    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  Icon(icon, color: palette.textSecondary, size: 20),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (onTap != null)
                    Icon(Icons.chevron_right_rounded, color: palette.textMuted, size: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSwitchRow(
    BuildContext context, {
    required IconData icon,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final palette = context.gt;

    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Row(
              children: [
                Icon(icon, color: palette.textSecondary, size: 20),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Switch(value: value, onChanged: onChanged),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
