import 'package:flutter/material.dart';

enum AppThemeType {
  light,
  dark,
  orix,
  logo,
  earth,
  system,
}

/// Lavender Soft UI color system.
///
/// Two themes (light and dark) share the same semantic token names so every
/// screen can reference tokens instead of raw color literals.
class AppColors {
  AppColors._();

  // Dynamic theme state updated from MyApp root.
  static bool isDark = true;
  static AppThemeType activeThemeType = AppThemeType.dark;

  // === Light Theme ===
  static const Color lightBackground = Color(0xFFF7F5FF);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceSecondary = Color(0xFFFAF9FF);
  static const Color lightPrimary = Color(0xFF873DF0);
  static const Color lightPrimaryDark = Color(0xFF7028D9);
  static const Color lightPrimaryLight = Color(0xFFF0E7FF);
  static const Color lightPrimaryBorder = Color(0xFFE5D8FF);
  static const Color lightHeading = Color(0xD917152F);
  static const Color lightText = Color(0xD925243A);
  static const Color lightSecondaryText = Color(0xFF73738A);
  static const Color lightDisabledText = Color(0xFFB2B0C1);
  static const Color lightDivider = Color(0xFFEAE7F2);
  static const Color lightInputBackground = Color(0xFFFAF9FF);
  static const Color lightSuccess = Color(0xFF20A46B);
  static const Color lightWarning = Color(0xFFFFA526);
  static const Color lightError = Color(0xFFE05252);
  static const Color lightReward = Color(0xFFFFC247);

  // === Dark Theme ===
  static const Color darkBackground = Color(0xFF0D1020);
  static const Color darkSurface = Color(0xFF171C30);
  static const Color darkSurfaceSecondary = Color(0xFF202840);
  static const Color darkPrimary = Color(0xFF9A6BFF);
  static const Color darkPrimaryDark = Color(0xFF8750E8);
  static const Color darkPrimaryLight = Color(0xFF32264D);
  static const Color darkPrimaryBorder = Color(0xFF44365F);
  static const Color darkHeading = Color(0xB3F4F2FF);
  static const Color darkText = Color(0xB3D3D5E2);
  static const Color darkSecondaryText = Color(0xFF9298AD);
  static const Color darkDisabledText = Color(0xFF626A80);
  static const Color darkDivider = Color(0xFF30364B);
  static const Color darkInputBackground = Color(0xFF202840);
  static const Color darkSuccess = Color(0xFF35C58A);
  static const Color darkWarning = Color(0xFFFFB547);
  static const Color darkError = Color(0xFFFF7070);
  static const Color darkReward = Color(0xFFF5C84B);

  // === Active Semantic Tokens ===
  // Resolve against [isDark] so widgets can stay palette-agnostic.

  static Color get primaryColor => isDark ? darkPrimary : lightPrimary;
  static Color get primaryDark => isDark ? darkPrimaryDark : lightPrimaryDark;

  /// Legacy accent token. Bright primary used for icons/highlights on both themes.
  static Color get primaryLight => isDark ? darkPrimary : lightPrimary;

  /// Doc token "Primary Light": selected/soft backgrounds.
  static Color get primaryContainer => isDark ? darkPrimaryLight : lightPrimaryLight;
  static Color get primaryBorder => isDark ? darkPrimaryBorder : lightPrimaryBorder;

  static Color get secondaryColor => primaryColor;

  static Color get backgroundColor => isDark ? darkBackground : lightBackground;
  static Color get surfaceColor => isDark ? darkSurface : lightSurface;
  static Color get surfaceSecondaryColor =>
      isDark ? darkSurfaceSecondary : lightSurfaceSecondary;
  static Color get inputBackgroundColor =>
      isDark ? darkInputBackground : lightInputBackground;
  static Color get dividerColor => isDark ? darkDivider : lightDivider;

  static Color get headingColor => isDark ? darkHeading : lightHeading;
  static Color get textPrimary => isDark ? darkText : lightText;
  static Color get textSecondary =>
      isDark ? darkSecondaryText : lightSecondaryText;
  static Color get textMuted => isDark ? darkDisabledText : lightDisabledText;
  static Color get disabledTextColor =>
      isDark ? darkDisabledText : lightDisabledText;

  static Color get errorColor => isDark ? darkError : lightError;
  static Color get successColor => isDark ? darkSuccess : lightSuccess;
  static Color get warningColor => isDark ? darkWarning : lightWarning;
  static Color get rewardColor => isDark ? darkReward : lightReward;

  // === Light Theme Legacy Const Tokens ===

  static const Color lightBackgroundColor = lightBackground;
  static const Color lightSurfaceColor = lightSurface;
  static const Color lightSurfaceVariant = lightInputBackground;
  static const Color lightBorderColor = lightPrimaryBorder;
  static const Color lightTextPrimary = lightHeading;
  static const Color lightTextSecondary = lightSecondaryText;
  static const Color lightTextMuted = lightDisabledText;

  // === Context-Aware Helpers ===
  // Use these in non-const widget trees that need to respond to the active theme.

  /// Returns whether the current context is in dark mode.
  static bool isDarkMode(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// Returns the surface color for the current theme (card/dialog backgrounds).
  static Color surface(BuildContext context) =>
      isDarkMode(context) ? darkSurface : lightSurface;

  /// Returns the secondary surface color for the current theme.
  static Color surfaceSecondary(BuildContext context) =>
      isDarkMode(context) ? darkSurfaceSecondary : lightSurfaceSecondary;

  /// Returns the background color for the current theme (screen backgrounds).
  static Color background(BuildContext context) =>
      isDarkMode(context) ? darkBackground : lightBackground;

  /// Returns the border/divider color for the current theme.
  static Color borderColor(BuildContext context) =>
      isDarkMode(context) ? darkPrimaryBorder : lightPrimaryBorder;

  /// Returns the divider color for the current theme.
  static Color divider(BuildContext context) =>
      isDarkMode(context) ? darkDivider : lightDivider;

  /// Returns the primary heading text color for the current theme.
  static Color headingTextColor(BuildContext context) =>
      isDarkMode(context) ? darkHeading : lightHeading;

  /// Returns the primary text color for the current theme.
  static Color textPrimaryColor(BuildContext context) =>
      isDarkMode(context) ? darkText : lightText;

  /// Returns the secondary text color for the current theme.
  static Color textSecondaryColor(BuildContext context) =>
      isDarkMode(context) ? darkSecondaryText : lightSecondaryText;

  /// Returns the muted/disabled text color for the current theme.
  static Color textMutedColor(BuildContext context) =>
      isDarkMode(context) ? darkDisabledText : lightDisabledText;

  /// Returns the selected/soft background color for the current theme.
  static Color primaryContainerColor(BuildContext context) =>
      isDarkMode(context) ? darkPrimaryLight : lightPrimaryLight;

  /// Returns the primary border color for the current theme.
  static Color primaryBorderColor(BuildContext context) =>
      isDarkMode(context) ? darkPrimaryBorder : lightPrimaryBorder;

  /// Returns the input field background color for the current theme.
  static Color inputBackgroundColorOf(BuildContext context) =>
      isDarkMode(context) ? darkInputBackground : lightInputBackground;

  /// Returns the primary accent color appropriate for the current theme.
  static Color primaryAccentColor(BuildContext context) =>
      isDarkMode(context) ? darkPrimary : lightPrimary;

  /// Returns the hint/placeholder text color.
  static Color hintColor(BuildContext context) =>
      (isDarkMode(context) ? darkSecondaryText : lightSecondaryText)
          .withValues(alpha: 0.65);

  /// Returns the border/divider color for inputs/containers.
  static Color inputBorderColor(BuildContext context) =>
      isDarkMode(context) ? darkPrimaryBorder : lightPrimaryBorder;

  /// Returns the background color for quick action cards.
  static Color quickActionCardColor(BuildContext context) =>
      surface(context);

  /// Returns the shadow color for quick action cards (kept minimal).
  static Color quickActionShadowColor(BuildContext context, Color accentColor) =>
      isDarkMode(context)
          ? Colors.transparent
          : const Color(0xFF17152F).withValues(alpha: 0.04);

  /// Returns the border color for quick action cards.
  static Color quickActionBorderColor(BuildContext context) =>
      borderColor(context);

  /// Returns the subtle background fill color for interactive items.
  static Color subtleFillColor(BuildContext context) =>
      isDarkMode(context) ? darkSurfaceSecondary : lightPrimaryLight;

  /// Returns the background color for decrement/minus buttons in water logs.
  static Color waterLogMinusButtonColor(BuildContext context) =>
      primaryContainerColor(context);

  /// Returns the text color for selected choice chips.
  static Color selectedChipTextColor(BuildContext context) => Colors.white;

  /// Returns the drop shadow color for elevated surfaces (kept minimal).
  static Color shadowColor(BuildContext context) =>
      isDarkMode(context)
          ? Colors.black.withValues(alpha: 0.25)
          : const Color(0xFF17152F).withValues(alpha: 0.06);

  /// Returns the inactive thumb color for switches.
  static Color switchInactiveThumbColor(BuildContext context) =>
      isDarkMode(context) ? darkDisabledText : lightDisabledText;

  /// Returns the inactive track color for switches.
  static Color switchInactiveTrackColor(BuildContext context) =>
      isDarkMode(context) ? darkDivider : lightDivider;

  /// Returns the segmented button selected background color.
  static Color segmentedSelectedBgColor(BuildContext context) =>
      primaryContainerColor(context);

  /// Returns the background surface color with opacity for settings container.
  static Color settingsContainerColor(BuildContext context) =>
      surface(context).withValues(alpha: isDarkMode(context) ? 0.85 : 0.9);

  /// Returns the border color for active category toggle buttons.
  static Color activeToggleBorderColor(BuildContext context) =>
      primaryBorderColor(context);

  /// Returns the text color for pill badges.
  static Color pillBadgeTextColor(BuildContext context) =>
      headingTextColor(context);

  /// Returns the category input text color.
  static Color categoryTextColor(BuildContext context, {required bool isEditing}) =>
      isDarkMode(context)
          ? (isEditing ? darkSecondaryText : darkText)
          : (isEditing ? lightSecondaryText : lightText);

  // === Common Gradients ===

  static LinearGradient get backgroundGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [backgroundColor, surfaceSecondaryColor],
      );

  static const LinearGradient lightBackgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [lightBackground, lightSurfaceSecondary],
  );

  static LinearGradient get primaryGradient => LinearGradient(
        colors: [primaryColor, primaryDark],
      );

  /// Returns the background gradient for the current theme.
  static LinearGradient resolvedBackgroundGradient(BuildContext context) =>
      isDarkMode(context)
          ? const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [darkBackground, darkSurfaceSecondary],
            )
          : lightBackgroundGradient;
}
