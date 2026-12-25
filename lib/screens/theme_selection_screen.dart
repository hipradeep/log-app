import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../widgets/app_spacers.dart';
import '../widgets/full_screen_page.dart';
import '../controllers/theme_controller.dart';
import '../widgets/app_provider.dart';

class ThemeSelectionScreen extends StatelessWidget {
  const ThemeSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeController = AppProvider.watch<ThemeController>(context);
    
    final themes = [
      ThemeOption(
        type: AppThemeType.system,
        name: 'System Default',
        description: 'Follows your device light or dark setting.',
        primary: AppColors.primaryColor,
        secondary: AppColors.primaryDark,
        background: AppColors.backgroundColor,
        surface: AppColors.surfaceColor,
        isDark: AppTheme.isDark,
      ),
      ThemeOption(
        type: AppThemeType.dark,
        name: 'Lavender Dark',
        description: 'Soft lavender accents on deep midnight surfaces.',
        primary: AppColors.darkPrimary,
        secondary: AppColors.darkPrimaryDark,
        background: AppColors.darkBackground,
        surface: AppColors.darkSurface,
        isDark: true,
      ),
      ThemeOption(
        type: AppThemeType.light,
        name: 'Lavender Light',
        description: 'Gentle lavender tones on airy light surfaces.',
        primary: AppColors.lightPrimary,
        secondary: AppColors.lightPrimaryDark,
        background: AppColors.lightBackground,
        surface: AppColors.lightSurface,
        isDark: false,
      ),
    ];

    return FullScreenPage(
      title: 'Select Theme',
      showBackButton: true,
      isScrollable: true,
      children: [
        const VGapMd(),
        Padding(
          padding: EdgeInsets.zero,
          child:           Text(
            'CHOOSE YOUR STYLE',
            style: AppTheme.label.copyWith(
              color: AppTheme.primaryAccentColor(context),
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
        ),
        const VGapSm(),
        Padding(
          padding: EdgeInsets.zero,
          child: Text(
            'Personalize your workspace. Both themes share the same typography, spacing, and layout.',
            style: AppTheme.bodyRegular.copyWith(
              color: AppTheme.textSecondaryColor(context),
            ),
          ),
        ),
        const VGapLg(),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: themes.length,
          itemBuilder: (context, index) {
            final theme = themes[index];
            return ThemeCard(
              option: theme,
              isSelected: themeController.themeType == theme.type,
              onTap: () => themeController.setThemeType(theme.type),
            );
          },
        ),
        const VGapXxl(),
      ],
    );
  }
}

class ThemeOption {
  final AppThemeType type;
  final String name;
  final String description;
  final Color primary;
  final Color secondary;
  final Color background;
  final Color surface;
  final bool isDark;

  const ThemeOption({
    required this.type,
    required this.name,
    required this.description,
    required this.primary,
    required this.secondary,
    required this.background,
    required this.surface,
    required this.isDark,
  });
}

class ThemeCard extends StatelessWidget {
  final ThemeOption option;
  final bool isSelected;
  final VoidCallback onTap;

  const ThemeCard({
    super.key,
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = AppTheme.primaryAccentColor(context);
    
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      decoration: AppComponents.cardDecoration(context).copyWith(
        border: Border.all(
          color: isSelected ? activeColor : AppTheme.borderColor(context),
          width: isSelected ? 2.0 : 1.0,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.defaultBorderRadius),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            option.name,
                            style: AppTheme.heading3,
                          ),
                          const HGapSm(),
                          if (isSelected)
                            Icon(Icons.check_circle_rounded, color: activeColor, size: 16),
                        ],
                      ),
                      const VGapXs(),
                      Text(
                        option.description,
                        style: AppTheme.bodyRegular.copyWith(
                          color: AppTheme.textSecondaryColor(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const HGapMd(),
                _buildPalettePreview(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPalettePreview(BuildContext context) {
    return Container(
      width: 80,
      height: 48,
      decoration: BoxDecoration(
        color: option.background,
        borderRadius: AppRadius.inputRadius,
        border: Border.all(
          color: AppTheme.borderColor(context),
          width: 1,
        ),
      ),
      child: Stack(
        children: [
          // Surface preview
          Positioned(
            left: 8,
            right: 8,
            top: 8,
            bottom: 8,
            child: Container(
              decoration: BoxDecoration(
                color: option.surface,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    CircleAvatar(radius: 3, backgroundColor: option.primary),
                    CircleAvatar(radius: 3, backgroundColor: option.secondary),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
