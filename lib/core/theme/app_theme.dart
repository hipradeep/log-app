import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_components.dart';
import 'app_dimensions.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

export 'app_colors.dart';
export 'app_components.dart';
export 'app_dimensions.dart';
export 'app_radius.dart';
export 'app_spacing.dart';
export 'app_typography.dart';

/// App-wide Lavender Soft UI theme facade: layout constants, ThemeData
/// builders, and backward-compatible accessors delegating to the foundation
/// token classes.
class AppTheme {
  AppTheme._();

  // Dynamic theme state (source of truth lives in AppColors).
  static bool get isDark => AppColors.isDark;
  static set isDark(bool value) => AppColors.isDark = value;

  static AppThemeType get activeThemeType => AppColors.activeThemeType;
  static set activeThemeType(AppThemeType value) =>
      AppColors.activeThemeType = value;

  // === App Colors (delegated to AppColors) ===

  static Color get primaryColor => AppColors.primaryColor;
  static Color get primaryLight => AppColors.primaryLight;
  static Color get primaryDark => AppColors.primaryDark;
  static Color get primaryContainer => AppColors.primaryContainer;
  static Color get primaryBorder => AppColors.primaryBorder;
  static Color get secondaryColor => AppColors.secondaryColor;
  static Color get backgroundColor => AppColors.backgroundColor;
  static Color get surfaceColor => AppColors.surfaceColor;
  static Color get surfaceSecondaryColor => AppColors.surfaceSecondaryColor;
  static Color get inputBackgroundColor => AppColors.inputBackgroundColor;
  static Color get dividerColor => AppColors.dividerColor;
  static Color get headingColor => AppColors.headingColor;

  static Color get errorColor => AppColors.errorColor;
  static Color get successColor => AppColors.successColor;
  static Color get warningColor => AppColors.warningColor;
  static Color get rewardColor => AppColors.rewardColor;

  static Color get textPrimary => AppColors.textPrimary;
  static Color get textSecondary => AppColors.textSecondary;
  static Color get textMuted => AppColors.textMuted;
  static Color get disabledTextColor => AppColors.disabledTextColor;

  // Light Theme Surface Tokens (const legacy tokens)
  static const Color lightBackgroundColor = AppColors.lightBackgroundColor;
  static const Color lightSurfaceColor = AppColors.lightSurfaceColor;
  static const Color lightSurfaceVariant = AppColors.lightSurfaceVariant;
  static const Color lightBorderColor = AppColors.lightBorderColor;
  static const Color lightTextPrimary = AppColors.lightTextPrimary;
  static const Color lightTextSecondary = AppColors.lightTextSecondary;
  static const Color lightTextMuted = AppColors.lightTextMuted;

  // === Context-Aware Helpers (delegated to AppColors) ===

  static bool isDarkMode(BuildContext context) => AppColors.isDarkMode(context);

  static Color surface(BuildContext context) => AppColors.surface(context);

  static Color surfaceSecondary(BuildContext context) =>
      AppColors.surfaceSecondary(context);

  static Color background(BuildContext context) => AppColors.background(context);

  static Color borderColor(BuildContext context) =>
      AppColors.borderColor(context);

  static Color headingTextColor(BuildContext context) =>
      AppColors.headingTextColor(context);

  static Color textPrimaryColor(BuildContext context) =>
      AppColors.textPrimaryColor(context);

  static Color textSecondaryColor(BuildContext context) =>
      AppColors.textSecondaryColor(context);

  static Color textMutedColor(BuildContext context) =>
      AppColors.textMutedColor(context);

  static Color primaryContainerColor(BuildContext context) =>
      AppColors.primaryContainerColor(context);

  static Color primaryBorderColor(BuildContext context) =>
      AppColors.primaryBorderColor(context);

  static Color inputBackgroundColorOf(BuildContext context) =>
      AppColors.inputBackgroundColorOf(context);

  static Color primaryAccentColor(BuildContext context) =>
      AppColors.primaryAccentColor(context);

  static Color hintColor(BuildContext context) => AppColors.hintColor(context);

  static Color inputBorderColor(BuildContext context) =>
      AppColors.inputBorderColor(context);

  static Color quickActionCardColor(BuildContext context) =>
      AppColors.quickActionCardColor(context);

  static Color quickActionShadowColor(BuildContext context, Color accentColor) =>
      AppColors.quickActionShadowColor(context, accentColor);

  static Color quickActionBorderColor(BuildContext context) =>
      AppColors.quickActionBorderColor(context);

  static Color subtleFillColor(BuildContext context) =>
      AppColors.subtleFillColor(context);

  static Color waterLogMinusButtonColor(BuildContext context) =>
      AppColors.waterLogMinusButtonColor(context);

  static Color selectedChipTextColor(BuildContext context) =>
      AppColors.selectedChipTextColor(context);

  static Color shadowColor(BuildContext context) => AppColors.shadowColor(context);

  static Color switchInactiveThumbColor(BuildContext context) =>
      AppColors.switchInactiveThumbColor(context);

  static Color switchInactiveTrackColor(BuildContext context) =>
      AppColors.switchInactiveTrackColor(context);

  static Color segmentedSelectedBgColor(BuildContext context) =>
      AppColors.segmentedSelectedBgColor(context);

  static Color settingsContainerColor(BuildContext context) =>
      AppColors.settingsContainerColor(context);

  static Color activeToggleBorderColor(BuildContext context) =>
      AppColors.activeToggleBorderColor(context);

  static Color pillBadgeTextColor(BuildContext context) =>
      AppColors.pillBadgeTextColor(context);

  static Color categoryTextColor(
    BuildContext context, {
    required bool isEditing,
  }) =>
      AppColors.categoryTextColor(context, isEditing: isEditing);

  // === Layout Constants (legacy tokens kept for incremental migration) ===

  // Legacy horizontal padding used by un-migrated screens.
  static const EdgeInsets defaultScreenPadding =
      EdgeInsets.symmetric(horizontal: 24.0);

  // Standard padding inside cards and containers
  static const EdgeInsets defaultCardPadding = EdgeInsets.all(16.0);

  // Standard corner radius for buttons, cards, and text fields
  static const double defaultBorderRadius = AppRadius.card;
  static const double smallBorderRadius = 8.0;

  // Standard heights
  static const double buttonHeight = 56.0;

  // Legacy Spacing (Gaps between elements)
  static const double spacingXs = 4.0;
  static const double spacingSm = 8.0;
  static const double spacingMd = 16.0;
  static const double spacingLg = 24.0;
  static const double spacingXl = 32.0;
  static const double spacingXxl = 48.0;

  // Standard Icon Sizes
  static const double iconSizeXs = 16.0;
  static const double iconSizeSm = 20.0;
  static const double iconSizeMd = 24.0;
  static const double iconSizeLg = 32.0;
  static const double iconSizeXl = 48.0;
  static const double iconSizeXxl = 64.0;

  // Checkbox Sizes
  static const double taskCheckboxSize = 24.0;
  static const double subtaskCheckboxSize = 20.0;

  // Common Gradients (delegated to AppColors)
  static LinearGradient get backgroundGradient => AppColors.backgroundGradient;

  static const LinearGradient lightBackgroundGradient =
      AppColors.lightBackgroundGradient;

  static LinearGradient get primaryGradient => AppColors.primaryGradient;

  /// Returns the background gradient for the current theme.
  static LinearGradient resolvedBackgroundGradient(BuildContext context) =>
      AppColors.resolvedBackgroundGradient(context);

  // === Typography (delegated to AppTextStyles) ===
  // New design-system tokens.

  static TextStyle get display => AppTextStyles.display;
  static TextStyle get heading1 => AppTextStyles.heading1;
  static TextStyle get heading2 => AppTextStyles.heading2;
  static TextStyle get heading3 => AppTextStyles.heading3;
  static TextStyle get bodyRegular => AppTextStyles.bodyRegular;
  static TextStyle get label => AppTextStyles.label;
  static TextStyle get caption => AppTextStyles.caption;
  static TextStyle get micro => AppTextStyles.micro;
  static TextStyle get buttonLabel => AppTextStyles.buttonLabel;

  // Legacy aliases mapped to the nearest design-system token so existing
  // screens keep their density while the app migrates screen by screen.

  static TextStyle get headingLarge => AppTextStyles.display;
  static TextStyle get headingMedium => AppTextStyles.heading1;
  static TextStyle get headingSmall => AppTextStyles.heading3;
  static TextStyle get bodyLarge => AppTextStyles.bodyMedium;
  static TextStyle get bodyMedium => AppTextStyles.label;
  static TextStyle get bodySmall => AppTextStyles.caption;
  static TextStyle get bodyMicro => AppTextStyles.micro;

  static const PageTransitionsTheme _pageTransitionsTheme = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: ZoomPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: ZoomPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.linux: ZoomPageTransitionsBuilder(),
    },
  );

  static ColorScheme _scheme(Brightness brightness) {
    final bool dark = brightness == Brightness.dark;
    final Color primary = dark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final Color primaryContainer =
        dark ? AppColors.darkPrimaryLight : AppColors.lightPrimaryLight;
    final Color surface = dark ? AppColors.darkSurface : AppColors.lightSurface;
    final Color surfaceSecondary = dark
        ? AppColors.darkSurfaceSecondary
        : AppColors.lightSurfaceSecondary;
    final Color heading = dark ? AppColors.darkHeading : AppColors.lightHeading;
    final Color text = dark ? AppColors.darkText : AppColors.lightText;
    final Color secondaryText =
        dark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;
    final Color error = dark ? AppColors.darkError : AppColors.lightError;
    final Color outline =
        dark ? AppColors.darkPrimaryBorder : AppColors.lightPrimaryBorder;
    final Color divider = dark ? AppColors.darkDivider : AppColors.lightDivider;

    return ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: Colors.white,
      primaryContainer: primaryContainer,
      onPrimaryContainer: heading,
      secondary: primary,
      onSecondary: Colors.white,
      secondaryContainer: surfaceSecondary,
      onSecondaryContainer: text,
      error: error,
      onError: Colors.white,
      surface: surface,
      onSurface: text,
      onSurfaceVariant: secondaryText,
      outline: outline,
      outlineVariant: divider,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: heading,
      onInverseSurface: surface,
      inversePrimary: primaryContainer,
      surfaceTint: Colors.transparent,
    );
  }

  static ThemeData _buildTheme(Brightness brightness) {
    final bool dark = brightness == Brightness.dark;
    final Color primary = dark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final Color primaryContainer =
        dark ? AppColors.darkPrimaryLight : AppColors.lightPrimaryLight;
    final Color primaryBorder =
        dark ? AppColors.darkPrimaryBorder : AppColors.lightPrimaryBorder;
    final Color background =
        dark ? AppColors.darkBackground : AppColors.lightBackground;
    final Color surface = dark ? AppColors.darkSurface : AppColors.lightSurface;
    final Color surfaceSecondary = dark
        ? AppColors.darkSurfaceSecondary
        : AppColors.lightSurfaceSecondary;
    final Color inputBackground =
        dark ? AppColors.darkInputBackground : AppColors.lightInputBackground;
    final Color heading = dark ? AppColors.darkHeading : AppColors.lightHeading;
    final Color text = dark ? AppColors.darkText : AppColors.lightText;
    final Color secondaryText =
        dark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;
    final Color disabledText =
        dark ? AppColors.darkDisabledText : AppColors.lightDisabledText;
    final Color divider = dark ? AppColors.darkDivider : AppColors.lightDivider;
    final Color error = dark ? AppColors.darkError : AppColors.lightError;

    final ColorScheme scheme = _scheme(brightness);

    final OutlineInputBorder baseInputBorder = OutlineInputBorder(
      borderRadius: AppRadius.inputRadius,
      borderSide: BorderSide(
        color: primaryBorder,
        width: AppDimensions.borderWidth,
      ),
    );
    final OutlineInputBorder focusedInputBorder = OutlineInputBorder(
      borderRadius: AppRadius.inputRadius,
      borderSide: BorderSide(
        color: primary,
        width: AppDimensions.focusedBorderWidth,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'Inter',
      colorScheme: scheme,
      primaryColor: primary,
      scaffoldBackgroundColor: background,
      cardColor: surface,
      canvasColor: surface,
      dividerColor: divider,
      pageTransitionsTheme: _pageTransitionsTheme,
      textTheme: AppTextStyles.textTheme(brightness),
      iconTheme: IconThemeData(color: heading, size: AppDimensions.iconMd),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: heading,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: heading, size: AppDimensions.iconMd),
        titleTextStyle: AppTextStyles.heading3.copyWith(
          color: heading,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.cardRadius,
          side: BorderSide(
            color: primaryBorder,
            width: AppDimensions.borderWidth,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.largeCardRadius),
        titleTextStyle: AppTextStyles.heading3.copyWith(color: heading),
        contentTextStyle: AppTextStyles.bodyRegular.copyWith(color: text),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        modalBackgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.largeCard),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: divider,
        thickness: AppDimensions.borderWidth,
        space: 1,
      ),
      checkboxTheme: CheckboxThemeData(
        side: BorderSide(color: secondaryText, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary;
          return Colors.transparent;
        }),
        checkColor: const WidgetStatePropertyAll(Colors.white),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputBackground,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 16,
        ),
        border: baseInputBorder,
        enabledBorder: baseInputBorder,
        disabledBorder: baseInputBorder.copyWith(
          borderSide: BorderSide(
            color: primaryBorder.withValues(alpha: 0.5),
            width: AppDimensions.borderWidth,
          ),
        ),
        focusedBorder: focusedInputBorder,
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.inputRadius,
          borderSide: BorderSide(
            color: error,
            width: AppDimensions.borderWidth,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.inputRadius,
          borderSide: BorderSide(
            color: error,
            width: AppDimensions.focusedBorderWidth,
          ),
        ),
        labelStyle: AppTextStyles.label.copyWith(color: secondaryText),
        floatingLabelStyle: AppTextStyles.label.copyWith(color: primary),
        hintStyle: AppTextStyles.bodyMedium.copyWith(
          color: secondaryText.withValues(alpha: 0.65),
          fontWeight: FontWeight.w400,
        ),
        errorStyle: AppTextStyles.caption.copyWith(color: error),
        prefixIconColor: secondaryText,
        suffixIconColor: secondaryText,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: AppComponents.primaryButtonStyle(brightness: brightness),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          backgroundColor: Colors.transparent,
          minimumSize: const Size(0, AppDimensions.secondaryButtonHeight),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
          side: BorderSide(color: primaryBorder, width: AppDimensions.borderWidth),
          textStyle: AppTextStyles.buttonLabel.copyWith(color: primary),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(0, AppDimensions.minTouchTarget),
          textStyle: AppTextStyles.label.copyWith(
            color: primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: AppComponents.primaryButtonStyle(brightness: brightness),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceSecondary,
        selectedColor: primaryContainer,
        disabledColor: disabledText.withValues(alpha: 0.2),
        labelStyle: AppTextStyles.label.copyWith(color: text),
        secondaryLabelStyle: AppTextStyles.label.copyWith(color: primary),
        side: BorderSide(
          color: primaryBorder,
          width: AppDimensions.borderWidth,
        ),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.pillRadius),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: heading,
        contentTextStyle: AppTextStyles.bodyMedium.copyWith(
          color: surface,
          fontWeight: FontWeight.w400,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.cardRadius),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: secondaryText,
        textColor: text,
        titleTextStyle: AppTextStyles.bodyMedium.copyWith(color: text),
        subtitleTextStyle: AppTextStyles.label.copyWith(color: secondaryText),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.cardRadius),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return disabledText;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary;
          return divider;
        }),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: primary,
        selectionColor: primary.withValues(alpha: 0.25),
        selectionHandleColor: primary,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: primary),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.cardRadius),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: heading,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: AppTextStyles.caption.copyWith(color: surface),
      ),
    );
  }

  static ThemeData get darkTheme => _buildTheme(Brightness.dark);

  static ThemeData get lightTheme => _buildTheme(Brightness.light);
}
