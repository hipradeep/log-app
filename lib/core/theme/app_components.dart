import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_dimensions.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Reusable Lavender Soft UI component styles.
class AppComponents {
  AppComponents._();

  /// Standard card: surface fill, 1dp semantic border, 18dp radius, minimal shadow.
  static BoxDecoration cardDecoration(BuildContext context) {
    final bool dark = AppColors.isDarkMode(context);
    return BoxDecoration(
      color: AppColors.surface(context),
      borderRadius: AppRadius.cardRadius,
      border: Border.all(
        color: dark
            ? AppColors.darkPrimaryBorder
            : AppColors.lightPrimaryBorder,
        width: AppDimensions.borderWidth,
      ),
      boxShadow: dark
          ? const []
          : [
              BoxShadow(
                color: AppColors.lightHeading.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
    );
  }

  /// Large card: 24dp radius, same border surface language as [cardDecoration].
  static BoxDecoration largeCardDecoration(BuildContext context) {
    return cardDecoration(context).copyWith(
      borderRadius: AppRadius.largeCardRadius,
    );
  }

  /// Icon container: soft selected background with rounded corners.
  static BoxDecoration iconContainerDecoration(
    BuildContext context, {
    Color? color,
  }) {
    final Color fill = color ?? AppColors.primaryContainerColor(context);
    return BoxDecoration(
      color: fill,
      borderRadius: AppRadius.iconContainerRadius,
    );
  }

  /// Pill badge following contextual semantic colors.
  static BoxDecoration badgeDecoration(
    BuildContext context, {
    required Color color,
  }) {
    return BoxDecoration(
      color: color.withValues(alpha: 0.14),
      borderRadius: AppRadius.pillRadius,
      border: Border.all(
        color: color.withValues(alpha: 0.3),
        width: AppDimensions.borderWidth,
      ),
    );
  }

  /// Section header with optional leading icon and trailing widget.
  static Widget sectionHeader(
    BuildContext context, {
    required String title,
    IconData? icon,
    Widget? trailing,
  }) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(
            icon,
            size: AppDimensions.iconSection,
            color: AppColors.primaryAccentColor(context),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        Expanded(
          child: Text(
            title,
            style: AppTextStyles.heading3.copyWith(
              color: AppColors.headingTextColor(context),
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }

  /// Compact pill badge using global compact badge tokens.
  static Widget compactPillBadge({
    required String label,
    required Color backgroundColor,
    required Color foregroundColor,
    Color? borderColor,
    IconData? icon,
    Color? iconColor,
  }) {
    return pillBadge(
      label: label,
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      borderColor: borderColor,
      icon: icon,
      iconSize: AppDimensions.iconXs,
      iconColor: iconColor,
      textStyle: AppTextStyles.compactBadge,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.compactBadgeHorizontal,
        vertical: AppSpacing.compactBadgeVertical,
      ),
      minHeight: AppDimensions.compactBadgeHeight,
    );
  }

  /// Pill badge using global radius, height, and typography tokens.
  static Widget pillBadge({
    required String label,
    required Color backgroundColor,
    required Color foregroundColor,
    Color? borderColor,
    IconData? icon,
    double iconSize = 14.0,
    Color? iconColor,
    TextStyle? textStyle,
    EdgeInsetsGeometry? padding,
    double? minHeight,
  }) {
    final textWidget = Text(
      label,
      style: (textStyle ?? AppTextStyles.caption).copyWith(
        color: foregroundColor,
        fontWeight: FontWeight.w600,
        height: 1.1,
      ),
    );
    return Container(
      constraints: BoxConstraints(
        minHeight: minHeight ?? AppDimensions.badgeHeight,
      ),
      padding: padding ??
          const EdgeInsets.symmetric(
            horizontal: 10.0,
            vertical: 3.0,
          ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadius.pillRadius,
        border: borderColor == null
            ? null
            : Border.all(
                color: borderColor,
                width: AppDimensions.borderWidth,
              ),
      ),
      child: Center(
        widthFactor: 1.0,
        child: icon == null
            ? textWidget
            : Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: iconSize,
                    color: iconColor ?? foregroundColor,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  textWidget,
                ],
              ),
      ),
    );
  }

  /// Global input decoration for text fields.
  static InputDecoration inputDecoration(
    BuildContext context, {
    String? hintText,
    String? labelText,
    Widget? prefixIcon,
    Widget? suffixIcon,
    String? errorText,
    bool enabled = true,
  }) {
    final bool dark = AppColors.isDarkMode(context);
    final Color border = dark
        ? AppColors.darkPrimaryBorder
        : AppColors.lightPrimaryBorder;
    final Color focused = AppColors.primaryAccentColor(context);
    final Color surface = AppColors.inputBackgroundColorOf(context);
    final OutlineInputBorder baseBorder = OutlineInputBorder(
      borderRadius: AppRadius.inputRadius,
      borderSide: BorderSide(color: border, width: AppDimensions.borderWidth),
    );
    return InputDecoration(
      hintText: hintText,
      labelText: labelText,
      errorText: errorText,
      filled: true,
      fillColor: surface,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      prefixIconColor: AppColors.textSecondaryColor(context),
      suffixIconColor: AppColors.textSecondaryColor(context),
      hintStyle: AppTextStyles.bodyMedium.copyWith(
        color: AppColors.textSecondaryColor(context).withValues(alpha: 0.65),
        fontWeight: FontWeight.w400,
      ),
      labelStyle: AppTextStyles.label.copyWith(
        color: AppColors.textSecondaryColor(context),
      ),
      floatingLabelStyle: AppTextStyles.label.copyWith(color: focused),
      errorStyle: AppTextStyles.caption.copyWith(
        color: AppColors.errorColor,
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: 16,
      ),
      border: baseBorder,
      enabledBorder: enabled
          ? baseBorder
          : baseBorder.copyWith(
              borderSide: BorderSide(
                color: border.withValues(alpha: 0.5),
                width: AppDimensions.borderWidth,
              ),
            ),
      disabledBorder: baseBorder.copyWith(
        borderSide: BorderSide(
          color: border.withValues(alpha: 0.5),
          width: AppDimensions.borderWidth,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadius.inputRadius,
        borderSide: BorderSide(
          color: focused,
          width: AppDimensions.focusedBorderWidth,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: AppRadius.inputRadius,
        borderSide: BorderSide(
          color: AppColors.errorColor,
          width: AppDimensions.borderWidth,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: AppRadius.inputRadius,
        borderSide: BorderSide(
          color: AppColors.errorColor,
          width: AppDimensions.focusedBorderWidth,
        ),
      ),
    );
  }

  /// Primary button style (Primary background, white text, 24dp radius).
  static ButtonStyle primaryButtonStyle({Brightness brightness = Brightness.light}) {
    final bool dark = brightness == Brightness.dark;
    final Color primary = dark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final Color primaryDark =
        dark ? AppColors.darkPrimaryDark : AppColors.lightPrimaryDark;
    return ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return (dark
                  ? AppColors.darkDisabledText
                  : AppColors.lightDisabledText)
              .withValues(alpha: 0.4);
        }
        if (states.contains(WidgetState.pressed)) return primaryDark;
        return primary;
      }),
      foregroundColor: const WidgetStatePropertyAll(Colors.white),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      minimumSize: const WidgetStatePropertyAll(
        Size(0, AppDimensions.primaryButtonHeight),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
      ),
      textStyle: WidgetStatePropertyAll(
        AppTextStyles.buttonLabel.copyWith(color: Colors.white),
      ),
    );
  }

  /// Secondary button style (Primary Light background, Primary text).
  static ButtonStyle secondaryButtonStyle({Brightness brightness = Brightness.light}) {
    final bool dark = brightness == Brightness.dark;
    final Color primary = dark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final Color container =
        dark ? AppColors.darkPrimaryLight : AppColors.lightPrimaryLight;
    return ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return (dark
                  ? AppColors.darkDisabledText
                  : AppColors.lightDisabledText)
              .withValues(alpha: 0.3);
        }
        return container;
      }),
      foregroundColor: WidgetStatePropertyAll(primary),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      minimumSize: const WidgetStatePropertyAll(
        Size(0, AppDimensions.secondaryButtonHeight),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
      ),
      textStyle: WidgetStatePropertyAll(
        AppTextStyles.buttonLabel.copyWith(color: primary),
      ),
    );
  }

  /// Centralized text input following Lavender Soft UI styling and sentence
  /// capitalization by default.
  static Widget textField(
    BuildContext context, {
    TextEditingController? controller,
    FocusNode? focusNode,
    String? hintText,
    String? labelText,
    Widget? prefixIcon,
    Widget? suffixIcon,
    String? errorText,
    TextStyle? style,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    TextCapitalization textCapitalization = TextCapitalization.sentences,
    int? minLines = 1,
    int? maxLines = 1,
    int? maxLength,
    bool autofocus = false,
    bool enabled = true,
    bool isDense = true,
    EdgeInsetsGeometry? contentPadding,
    ValueChanged<String>? onSubmitted,
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      enabled: enabled,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      minLines: minLines,
      maxLines: maxLines,
      maxLength: maxLength,
      onSubmitted: onSubmitted,
      onChanged: onChanged,
      style: style ??
          AppTextStyles.bodyRegular.copyWith(
            color: AppColors.textPrimaryColor(context),
          ),
      decoration: inputDecoration(
        context,
        hintText: hintText,
        labelText: labelText,
        prefixIcon: prefixIcon,
        suffixIcon: suffixIcon,
        errorText: errorText,
        enabled: enabled,
      ).copyWith(
        isDense: isDense,
        counterStyle: AppTextStyles.micro.copyWith(
          color: AppColors.textSecondaryColor(context),
        ),
        contentPadding: contentPadding ??
            const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 10,
            ),
      ),
    );
  }
}

/// Compact pill-shaped filled action button for app bars (e.g. Save).
class AppBarFilledButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const AppBarFilledButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.backgroundColor,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor:
            backgroundColor ?? AppColors.primaryAccentColor(context),
        foregroundColor:
            foregroundColor ?? Theme.of(context).colorScheme.onPrimary,
        minimumSize: const Size(0, AppDimensions.appBarActionHeight),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.pillRadius,
        ),
        textStyle: AppTextStyles.label.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      child: Text(label),
    );
  }
}

/// Brand wordmark ("Log.") matching `assets/images/log_logo.svg` and
/// adapting automatically to Light and Dark Lavender Soft UI themes.
class AppLogLogo extends StatelessWidget {
  final double fontSize;

  const AppLogLogo({
    super.key,
    this.fontSize = 32,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDarkMode(context);
    return Image.asset(
      isDark ? 'assets/images/log_logo_dark.png' : 'assets/images/log_logo.png',
      height: fontSize * 1.15,
      fit: BoxFit.contain,
      alignment: Alignment.centerLeft,
      filterQuality: FilterQuality.high,
      opacity: AlwaysStoppedAnimation<double>(isDark ? 0.70 : 0.85),
    );
  }
}
