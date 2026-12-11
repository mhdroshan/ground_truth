import 'package:flutter/material.dart';

/// Layer 1: Primitive Design Tokens (Quiet Minimalism + Field Clarity)
/// Raw palette, spacing, radius, and motion values without semantic binding.
class GtPrimitives {
  // Neutrals — Light
  static const Color paper = Color(0xFFF8FAFC);
  static const Color white = Color(0xFFFFFFFF);
  static const Color mist50 = Color(0xFFF1F5F9);
  static const Color mist100 = Color(0xFFE2E8F0);
  static const Color line200 = Color(0xFFE2E8F0);
  static const Color line300 = Color(0xFFCBD5E1);
  static const Color controlLineLight = Color(0xFF64748B);
  static const Color slate400 = Color(0xFF525E70);
  static const Color slate600 = Color(0xFF475569);
  static const Color obsidian900 = Color(0xFF0F172A);
  static const Color obsidian950 = Color(0xFF0B1120);

  // Neutrals — Dark
  static const Color nightBg = Color(0xFF0B0F14);
  static const Color nightSurface = Color(0xFF11161E);
  static const Color nightElevated = Color(0xFF1A2230);
  static const Color nightSubtle = Color(0xFF161D28);
  static const Color nightLine = Color(0xFF232D3F);
  static const Color nightLineStrong = Color(0xFF334155);
  static const Color controlLineDark = Color(0xFF64748B);
  static const Color nightTextPrimary = Color(0xFFF1F5F9);
  static const Color nightTextSecondary = Color(0xFFA0AEC0);
  static const Color nightTextMuted = Color(0xFF8B9BB0);

  // Clean Cobalt (Primary Action Accent)
  static const Color cobalt700 = Color(0xFF1D4ED8);
  static const Color cobalt600 = Color(0xFF2563EB);
  static const Color cobalt400 = Color(0xFF60A5FA);
  static const Color cobalt50 = Color(0xFFEFF6FF);
  static const Color cobalt200 = Color(0xFFBFDBFE);
  static const Color cobaltDarkBg = Color(0xFF13233E);
  static const Color cobaltDarkBorder = Color(0xFF1E3A6E);

  // Verified Emerald (On-Site Presence)
  static const Color emerald700 = Color(0xFF047857);
  static const Color emerald600 = Color(0xFF059669);
  static const Color emerald400 = Color(0xFF34D399);
  static const Color emerald50 = Color(0xFFECFDF5);
  static const Color emerald200 = Color(0xFFA7F3D0);
  static const Color emeraldDarkBg = Color(0xFF0C2920);
  static const Color emeraldDarkBorder = Color(0xFF14533D);

  // Alert Vermilion (Critical / Restricted)
  static const Color red700 = Color(0xFFB91C1C);
  static const Color red600 = Color(0xFFDC2626);
  static const Color red400 = Color(0xFFF87171);
  static const Color red50 = Color(0xFFFEF2F2);
  static const Color red200 = Color(0xFFFECACA);
  static const Color redDarkBg = Color(0xFF2D1418);
  static const Color redDarkBorder = Color(0xFF6E2229);

  // Caution Amber (Warning)
  static const Color amber700 = Color(0xFFB45309);
  static const Color amber600 = Color(0xFFD97706);
  static const Color amber400 = Color(0xFFFBBF24);
  static const Color amber50 = Color(0xFFFFFBEB);
  static const Color amber200 = Color(0xFFFDE68A);
  static const Color amberDarkBg = Color(0xFF2C200B);
  static const Color amberDarkBorder = Color(0xFF664B14);

  // Spacing Scale (4 / 8dp rhythm)
  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceMd = 16;
  static const double spaceLg = 24;
  static const double spaceXl = 32;
  static const double space2Xl = 48;

  // Soft Architectural Radius Scale
  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 20;
  static const double radiusPill = 999;

  // Motion Durations
  static const Duration durationInstant = Duration(milliseconds: 110);
  static const Duration durationFast = Duration(milliseconds: 180);
  static const Duration durationNormal = Duration(milliseconds: 240);
}

/// Layer 2: Semantic Design Tokens (`ThemeExtension`)
/// Automatically adapts between Light and Dark themes.
@immutable
class GtPalette extends ThemeExtension<GtPalette> {
  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceSubtle;
  final Color surfaceElevated;
  final Color border;
  final Color borderStrong;
  final Color borderControl;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color ink;
  final Color onInk;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color accentBorder;
  final Color verified;
  final Color onVerified;
  final Color verifiedSoft;
  final Color verifiedBorder;
  final Color danger;
  final Color onDanger;
  final Color dangerSoft;
  final Color dangerBorder;
  final Color warning;
  final Color onWarning;
  final Color warningSoft;
  final Color warningBorder;
  final Color heroSurface;
  final Color heroBorder;
  final Color heroText;
  final Color heroSubtext;

  const GtPalette({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceSubtle,
    required this.surfaceElevated,
    required this.border,
    required this.borderStrong,
    required this.borderControl,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.ink,
    required this.onInk,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.accentBorder,
    required this.verified,
    required this.onVerified,
    required this.verifiedSoft,
    required this.verifiedBorder,
    required this.danger,
    required this.onDanger,
    required this.dangerSoft,
    required this.dangerBorder,
    required this.warning,
    required this.onWarning,
    required this.warningSoft,
    required this.warningBorder,
    required this.heroSurface,
    required this.heroBorder,
    required this.heroText,
    required this.heroSubtext,
  });

  bool get isDark => brightness == Brightness.dark;

  static const GtPalette light = GtPalette(
    brightness: Brightness.light,
    background: GtPrimitives.paper,
    surface: GtPrimitives.white,
    surfaceSubtle: GtPrimitives.mist50,
    surfaceElevated: GtPrimitives.white,
    border: GtPrimitives.line200,
    borderStrong: GtPrimitives.line300,
    borderControl: GtPrimitives.controlLineLight,
    divider: GtPrimitives.mist100,
    textPrimary: GtPrimitives.obsidian900,
    textSecondary: GtPrimitives.slate600,
    textMuted: GtPrimitives.slate400,
    ink: GtPrimitives.obsidian950,
    onInk: GtPrimitives.white,
    accent: GtPrimitives.cobalt700,
    onAccent: GtPrimitives.white,
    accentSoft: GtPrimitives.cobalt50,
    accentBorder: GtPrimitives.cobalt200,
    verified: GtPrimitives.emerald700,
    onVerified: GtPrimitives.white,
    verifiedSoft: GtPrimitives.emerald50,
    verifiedBorder: GtPrimitives.emerald200,
    danger: GtPrimitives.red700,
    onDanger: GtPrimitives.white,
    dangerSoft: GtPrimitives.red50,
    dangerBorder: GtPrimitives.red200,
    warning: GtPrimitives.amber700,
    onWarning: GtPrimitives.white,
    warningSoft: GtPrimitives.amber50,
    warningBorder: GtPrimitives.amber200,
    heroSurface: Color(0xFF0F172A),
    heroBorder: Color(0xFF1E293B),
    heroText: GtPrimitives.white,
    heroSubtext: Color(0xFFCBD5E1),
  );

  static const GtPalette dark = GtPalette(
    brightness: Brightness.dark,
    background: GtPrimitives.nightBg,
    surface: GtPrimitives.nightSurface,
    surfaceSubtle: GtPrimitives.nightSubtle,
    surfaceElevated: GtPrimitives.nightElevated,
    border: GtPrimitives.nightLine,
    borderStrong: GtPrimitives.nightLineStrong,
    borderControl: GtPrimitives.controlLineDark,
    divider: GtPrimitives.nightLine,
    textPrimary: GtPrimitives.nightTextPrimary,
    textSecondary: GtPrimitives.nightTextSecondary,
    textMuted: GtPrimitives.nightTextMuted,
    ink: GtPrimitives.nightTextPrimary,
    onInk: GtPrimitives.nightBg,
    accent: GtPrimitives.cobalt400,
    onAccent: GtPrimitives.nightBg,
    accentSoft: GtPrimitives.cobaltDarkBg,
    accentBorder: GtPrimitives.cobaltDarkBorder,
    verified: GtPrimitives.emerald400,
    onVerified: GtPrimitives.nightBg,
    verifiedSoft: GtPrimitives.emeraldDarkBg,
    verifiedBorder: GtPrimitives.emeraldDarkBorder,
    danger: GtPrimitives.red400,
    onDanger: GtPrimitives.nightBg,
    dangerSoft: GtPrimitives.redDarkBg,
    dangerBorder: GtPrimitives.redDarkBorder,
    warning: GtPrimitives.amber400,
    onWarning: GtPrimitives.nightBg,
    warningSoft: GtPrimitives.amberDarkBg,
    warningBorder: GtPrimitives.amberDarkBorder,
    heroSurface: Color(0xFF11161E),
    heroBorder: Color(0xFF232D3F),
    heroText: GtPrimitives.nightTextPrimary,
    heroSubtext: Color(0xFF94A3B8),
  );

  @override
  GtPalette copyWith({
    Brightness? brightness,
    Color? background,
    Color? surface,
    Color? surfaceSubtle,
    Color? surfaceElevated,
    Color? border,
    Color? borderStrong,
    Color? borderControl,
    Color? divider,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? ink,
    Color? onInk,
    Color? accent,
    Color? onAccent,
    Color? accentSoft,
    Color? accentBorder,
    Color? verified,
    Color? onVerified,
    Color? verifiedSoft,
    Color? verifiedBorder,
    Color? danger,
    Color? onDanger,
    Color? dangerSoft,
    Color? dangerBorder,
    Color? warning,
    Color? onWarning,
    Color? warningSoft,
    Color? warningBorder,
    Color? heroSurface,
    Color? heroBorder,
    Color? heroText,
    Color? heroSubtext,
  }) {
    return GtPalette(
      brightness: brightness ?? this.brightness,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      borderControl: borderControl ?? this.borderControl,
      divider: divider ?? this.divider,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      ink: ink ?? this.ink,
      onInk: onInk ?? this.onInk,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentSoft: accentSoft ?? this.accentSoft,
      accentBorder: accentBorder ?? this.accentBorder,
      verified: verified ?? this.verified,
      onVerified: onVerified ?? this.onVerified,
      verifiedSoft: verifiedSoft ?? this.verifiedSoft,
      verifiedBorder: verifiedBorder ?? this.verifiedBorder,
      danger: danger ?? this.danger,
      onDanger: onDanger ?? this.onDanger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      dangerBorder: dangerBorder ?? this.dangerBorder,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningSoft: warningSoft ?? this.warningSoft,
      warningBorder: warningBorder ?? this.warningBorder,
      heroSurface: heroSurface ?? this.heroSurface,
      heroBorder: heroBorder ?? this.heroBorder,
      heroText: heroText ?? this.heroText,
      heroSubtext: heroSubtext ?? this.heroSubtext,
    );
  }

  @override
  GtPalette lerp(ThemeExtension<GtPalette>? other, double t) {
    if (other is! GtPalette) return this;
    return GtPalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      borderControl: Color.lerp(borderControl, other.borderControl, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      onInk: Color.lerp(onInk, other.onInk, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      accentBorder: Color.lerp(accentBorder, other.accentBorder, t)!,
      verified: Color.lerp(verified, other.verified, t)!,
      onVerified: Color.lerp(onVerified, other.onVerified, t)!,
      verifiedSoft: Color.lerp(verifiedSoft, other.verifiedSoft, t)!,
      verifiedBorder: Color.lerp(verifiedBorder, other.verifiedBorder, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      onDanger: Color.lerp(onDanger, other.onDanger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      dangerBorder: Color.lerp(dangerBorder, other.dangerBorder, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      warningBorder: Color.lerp(warningBorder, other.warningBorder, t)!,
      heroSurface: Color.lerp(heroSurface, other.heroSurface, t)!,
      heroBorder: Color.lerp(heroBorder, other.heroBorder, t)!,
      heroText: Color.lerp(heroText, other.heroText, t)!,
      heroSubtext: Color.lerp(heroSubtext, other.heroSubtext, t)!,
    );
  }
}

/// Safe BuildContext extension for semantic theme tokens.
extension GtThemeContext on BuildContext {
  GtPalette get gt {
    final ext = Theme.of(this).extension<GtPalette>();
    if (ext != null) return ext;
    return Theme.of(this).brightness == Brightness.dark
        ? GtPalette.dark
        : GtPalette.light;
  }
}

/// Legacy static alias tokens kept in sync with the minimal palette.
class AppColors {
  static const Color background = GtPrimitives.paper;
  static const Color backgroundAtmosphere = GtPrimitives.mist50;
  static const Color surface = GtPrimitives.white;
  static const Color surfaceElevated = GtPrimitives.paper;
  static const Color surfaceMuted = GtPrimitives.mist50;
  static const Color surfaceGlass = Color(0xF2FFFFFF);
  static const Color surfaceUltraGlass = Color(0xCCFFFFFF);

  static const Color liquidGlassFill = Color(0xF5FFFFFF);
  static const Color liquidGlassBorder = Color(0xFFE2E8F0);
  static const Color liquidGlassBorderSubtle = GtPrimitives.line200;
  static const Color liquidGlassGlow = Color(0x0A0F172A);
  static const Color liquidGlassSpecular = Color(0xFFFFFFFF);
  static const Color liquidGlassTint = Color(0x061D4ED8);

  static const Color bentoSurface = GtPrimitives.white;
  static const Color bentoSurfaceSecondary = GtPrimitives.mist50;
  static const Color bentoSurfaceDark = GtPrimitives.obsidian950;
  static const Color bentoBorder = GtPrimitives.line200;
  static const Color bentoBorderActive = GtPrimitives.line300;
  static const Color bentoDivider = GtPrimitives.mist100;

  static const Color border = GtPrimitives.line200;
  static const Color borderSubtle = GtPrimitives.mist100;
  static const Color borderHighContrast = GtPrimitives.line300;

  static const Color primaryNavy = GtPrimitives.obsidian900;
  static const Color primaryNavyDark = GtPrimitives.obsidian950;
  static const Color primaryBlue = GtPrimitives.cobalt700;
  static const Color primaryBlueLight = GtPrimitives.cobalt50;
  static const Color primaryBlueHover = Color(0xFF1E40AF);
  static const Color electricBlue = GtPrimitives.cobalt600;
  static const Color radarCyan = GtPrimitives.cobalt700;
  static const Color accentBlue = GtPrimitives.cobalt700;

  static const Color verifiedGreen = GtPrimitives.emerald700;
  static const Color verifiedGreenDark = Color(0xFF065F46);
  static const Color verifiedGreenBg = GtPrimitives.emerald50;
  static const Color verifiedGreenText = Color(0xFF065F46);
  static const Color verifiedGreenBorder = GtPrimitives.emerald200;
  static const Color liquidEmerald = GtPrimitives.emerald600;
  static const Color liquidEmeraldGlow = Color(0x1F059669);

  static const Color alertRed = GtPrimitives.red600;
  static const Color alertRedBg = GtPrimitives.red50;
  static const Color alertAmber = GtPrimitives.amber700;
  static const Color alertAmberBg = GtPrimitives.amber50;
  static const Color solarAmber = Color(0xFFF59E0B);
  static const Color hyperCrimson = Color(0xFFEF4444);

  static const Color upvote = GtPrimitives.emerald700;
  static const Color downvote = GtPrimitives.red600;

  static const Color textPrimary = GtPrimitives.obsidian900;
  static const Color textSecondary = GtPrimitives.slate600;
  static const Color textMuted = GtPrimitives.slate400;
  static const Color textDisabled = GtPrimitives.line300;

  static const Color tagBg = GtPrimitives.mist50;
  static const Color tagText = GtPrimitives.slate600;

  static const LinearGradient liquidGlassGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
  );

  static const LinearGradient liquidHeroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
  );

  static const LinearGradient electricPillGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [GtPrimitives.cobalt700, GtPrimitives.cobalt600],
  );

  static const LinearGradient emeraldPillGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [GtPrimitives.emerald700, GtPrimitives.emerald600],
  );

  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x050F172A),
      blurRadius: 10,
      offset: Offset(0, 2),
    ),
  ];

  static const List<BoxShadow> elevatedShadow = [
    BoxShadow(
      color: Color(0x0A0F172A),
      blurRadius: 20,
      offset: Offset(0, 6),
    ),
  ];

  static const List<BoxShadow> glassShadow = [
    BoxShadow(
      color: Color(0x0D0F172A),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];
}
