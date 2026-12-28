import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Lavender Soft UI typography system.
///
/// Every token uses Inter with a fixed size/weight from the design system.
class AppTextStyles {
  AppTextStyles._();

  static Color _heading(Brightness brightness) => brightness == Brightness.dark
      ? AppColors.darkHeading
      : AppColors.lightHeading;

  static Color _text(Brightness brightness) =>
      brightness == Brightness.dark ? AppColors.darkText : AppColors.lightText;

  static Color _secondary(Brightness brightness) =>
      brightness == Brightness.dark
          ? AppColors.darkSecondaryText
          : AppColors.lightSecondaryText;

  static TextStyle _style({
    required double size,
    required FontWeight weight,
    required Color color,
    double? height,
    double? letterSpacing,
  }) =>
      TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
      );

  // === Design-system tokens per brightness ===

  static TextStyle _display(Brightness b) => _style(
        size: 28,
        weight: FontWeight.w700,
        color: _heading(b),
        height: 1.2,
        letterSpacing: -0.4,
      );

  static TextStyle _heading1(Brightness b) => _style(
        size: 22,
        weight: FontWeight.w700,
        color: _heading(b),
        height: 1.25,
        letterSpacing: -0.2,
      );

  static TextStyle _heading2(Brightness b) => _style(
        size: 18,
        weight: FontWeight.w700,
        color: _heading(b),
        height: 1.3,
        letterSpacing: -0.1,
      );

  static TextStyle _heading3(Brightness b) => _style(
        size: 14,
        weight: FontWeight.w600,
        color: _heading(b),
        height: 1.35,
      );

  static TextStyle _bodyLarge(Brightness b) => _style(
        size: 15,
        weight: FontWeight.w500,
        color: _text(b),
        height: 1.45,
      );

  static TextStyle _bodyMedium(Brightness b) => _style(
        size: 14,
        weight: FontWeight.w500,
        color: _text(b),
        height: 1.45,
      );

  static TextStyle _bodyRegular(Brightness b) => _style(
        size: 14,
        weight: FontWeight.w400,
        color: _text(b),
        height: 1.5,
      );

  static TextStyle _label(Brightness b) => _style(
        size: 12,
        weight: FontWeight.w500,
        color: _secondary(b),
        height: 1.35,
      );

  static TextStyle _caption(Brightness b) => _style(
        size: 10,
        weight: FontWeight.w400,
        color: _secondary(b),
        height: 1.35,
      );

  static TextStyle _micro(Brightness b) => _style(
        size: 10,
        weight: FontWeight.w500,
        color: _secondary(b),
        height: 1.3,
      );

  static TextStyle _buttonLabel(Brightness b) => const TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.2,
      );

  static TextStyle _onboardingHeadline(Brightness b) => _style(
        size: 32,
        weight: FontWeight.w700,
        color: _heading(b),
        height: 1.15,
        letterSpacing: -0.6,
      );

  static TextStyle _onboardingBody(Brightness b) => _style(
        size: 16,
        weight: FontWeight.w400,
        color: _heading(b),
        height: 1.25,
        letterSpacing: 0,
      );
  static Brightness get _activeBrightness =>
      AppColors.isDark ? Brightness.dark : Brightness.light;

  // === Public tokens (resolve against current theme state) ===

  /// 32sp / 700 — Major numerical metrics.
  static TextStyle get display => _display(_activeBrightness);

  /// 24sp / 700 — Main screen titles.
  static TextStyle get heading1 => _heading1(_activeBrightness);

  /// 20sp / 700 — Section headings.
  static TextStyle get heading2 => _heading2(_activeBrightness);

  /// 18sp / 600 — Card headings.
  static TextStyle get heading3 => _heading3(_activeBrightness);

  /// 17sp / 500 — Important content.
  static TextStyle get bodyLarge => _bodyLarge(_activeBrightness);

  /// 16sp / 500 — Standard content.
  static TextStyle get bodyMedium => _bodyMedium(_activeBrightness);

  /// 15sp / 400 — Descriptions.
  static TextStyle get bodyRegular => _bodyRegular(_activeBrightness);

  /// 14sp / 500 — Form labels and metadata.
  static TextStyle get label => _label(_activeBrightness);

  /// 12sp / 400 — Secondary information.
  static TextStyle get caption => _caption(_activeBrightness);

  /// 11sp / 500 — Compact indicators.
  static TextStyle get micro => _micro(_activeBrightness);

  /// Primary button label (16sp, SemiBold, Inter).
  static TextStyle get buttonLabel => _buttonLabel(_activeBrightness);

  /// 8sp / 600 — Compact inline pill badges.
  static TextStyle get compactBadge => _micro(_activeBrightness).copyWith(
        fontSize: 8,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.25,
      );

  /// 32sp / 700 — Onboarding hero headline.
  static TextStyle get onboardingHeadline =>
      _onboardingHeadline(_activeBrightness);

  /// 16sp / 400 — Onboarding supporting body copy.
  static TextStyle get onboardingBody => _onboardingBody(_activeBrightness);

  /// Builds a centralized [TextTheme] for a given brightness.
  static TextTheme textTheme(Brightness brightness) {
    final base = (brightness == Brightness.dark
            ? ThemeData.dark().textTheme
            : ThemeData.light().textTheme)
        .apply(fontFamily: 'Inter');
    return base.copyWith(
      displayLarge: _display(brightness),
      displayMedium: _heading1(brightness),
      displaySmall: _heading2(brightness),
      headlineMedium: _heading2(brightness),
      headlineSmall: _heading3(brightness),
      titleLarge: _heading3(brightness),
      titleMedium: _bodyLarge(brightness),
      titleSmall: _label(brightness),
      bodyLarge: _bodyLarge(brightness),
      bodyMedium: _bodyMedium(brightness),
      bodySmall: _caption(brightness),
      labelLarge: _label(brightness),
      labelMedium: _micro(brightness),
      labelSmall: _micro(brightness),
    );
  }
}
