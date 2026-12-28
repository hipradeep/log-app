import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../widgets/app_spacers.dart';

/// Full-screen onboarding prompt shown on first landing when notification
/// permission is not yet granted. Returns `true` if the user chose to turn on
/// notifications, or `false` if dismissed.
class NotificationPermissionScreen extends StatelessWidget {
  const NotificationPermissionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final primaryAccent = AppTheme.primaryAccentColor(context);
    final isDark = AppTheme.isDarkMode(context);

    return Scaffold(
      backgroundColor: AppColors.background(context),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.screenHorizontalPadding,
            vertical: AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const VGapSm(),
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: AppComponents.iconContainerDecoration(context),
                child: Icon(
                  Icons.notifications_none_rounded,
                  size: AppDimensions.iconMd,
                  color: primaryAccent,
                ),
              ),
              const VGapLg(),
              Text(
                'Get Notified',
                style: AppTextStyles.heading1.copyWith(
                  color: AppTheme.headingTextColor(context),
                ),
              ),
              const VGapSm(),
              Text(
                'Stay on top of your daily habits, water intake, focus sessions, and budget alerts.',
                style: AppTextStyles.bodyRegular.copyWith(
                  color: AppTheme.textSecondaryColor(context),
                ),
              ),
              const VGapXl(),
              Expanded(
                child: Center(
                  child: _NotificationPreviewMockup(isDark: isDark),
                ),
              ),
              const VGapLg(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: AppComponents.primaryButtonStyle(
                    brightness: Theme.of(context).brightness,
                  ),
                  child: const Text('Turn On Notifications'),
                ),
              ),
              const VGapSm(),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.textSecondaryColor(context),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
                    ),
                    textStyle: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  child: const Text('Not Right Now'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationPreviewMockup extends StatelessWidget {
  final bool isDark;

  const _NotificationPreviewMockup({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final borderColor = AppColors.primaryBorderColor(context);
    final primaryAccent = AppTheme.primaryAccentColor(context);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Subtle phone outline behind the notification cards
          Positioned.fill(
            left: 26,
            right: 26,
            top: 4,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(36),
                ),
                border: Border.all(
                  color: borderColor.withValues(alpha: isDark ? 0.55 : 0.85),
                  width: 3,
                ),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.surface(context).withValues(alpha: 0.65),
                    AppColors.background(context).withValues(alpha: 0.0),
                  ],
                ),
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  margin: const EdgeInsets.only(top: 14),
                  width: 72,
                  height: 18,
                  decoration: BoxDecoration(
                    color: borderColor.withValues(alpha: 0.55),
                    borderRadius: AppRadius.pillRadius,
                  ),
                ),
              ),
            ),
          ),
          // 3 stacked notification preview cards
          Padding(
            padding: const EdgeInsets.only(top: 42),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _PreviewNotificationCard(
                  icon: Icons.checklist_rounded,
                  accentColor: primaryAccent,
                  title: 'Morning Routine',
                  subtitle: 'Time for your daily checklist!',
                  time: '2m',
                ),
                const SizedBox(height: AppSpacing.md),
                _PreviewNotificationCard(
                  icon: Icons.water_drop_rounded,
                  accentColor: AppTheme.successColor,
                  title: 'Hydration Reminder',
                  subtitle: 'Log a glass of water to stay on track.',
                  time: '15m',
                ),
                const SizedBox(height: AppSpacing.md),
                _PreviewNotificationCard(
                  icon: Icons.notifications_active_rounded,
                  accentColor: AppTheme.warningColor,
                  title: 'Budget Alert (70%)',
                  subtitle: 'You reached 70% of your Monthly limit.',
                  time: '1h',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewNotificationCard extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final String time;

  const _PreviewNotificationCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: AppComponents.cardDecoration(context),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: AppComponents.iconContainerDecoration(
              context,
              color: accentColor.withValues(alpha: 0.14),
            ),
            child: Icon(
              icon,
              size: AppDimensions.iconSm,
              color: accentColor,
            ),
          ),
          const HGapMd(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppTheme.headingTextColor(context),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.label.copyWith(
                    color: AppTheme.textSecondaryColor(context),
                  ),
                ),
              ],
            ),
          ),
          const HGapSm(),
          Text(
            time,
            style: AppTextStyles.caption.copyWith(
              color: AppTheme.textMutedColor(context),
            ),
          ),
        ],
      ),
    );
  }
}
