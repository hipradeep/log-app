import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/theme/app_theme.dart';
import '../services/notification_service.dart';

Future<bool> showNotificationSettingsDialog(
  BuildContext context, {
  String title = 'Notification Permission Required',
  String message =
      'Notifications are disabled for LOG. Open system settings and allow notifications to enable this reminder.',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: AppColors.surface(dialogContext),
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.lg,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.largeCardRadius,
          side: BorderSide(
            color: AppColors.primaryBorderColor(dialogContext),
            width: AppDimensions.borderWidth,
          ),
        ),
        titlePadding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.sm,
        ),
        contentPadding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        actionsPadding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: AppComponents.iconContainerDecoration(dialogContext),
              child: Icon(
                Icons.notifications_off_rounded,
                color: AppTheme.primaryAccentColor(dialogContext),
                size: AppDimensions.iconSm,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.heading3.copyWith(
                  color: AppTheme.headingTextColor(dialogContext),
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: AppTextStyles.bodyRegular.copyWith(
            color: AppTheme.textSecondaryColor(dialogContext),
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.textSecondaryColor(dialogContext),
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: AppRadius.pillRadius,
              ),
              textStyle: AppTextStyles.label.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryAccentColor(dialogContext),
              foregroundColor: Theme.of(dialogContext).colorScheme.onPrimary,
              elevation: 0,
              minimumSize: const Size(0, 36),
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
            child: const Text('Open Settings'),
          ),
        ],
      );
    },
  );
  return result ?? false;
}

Future<bool> ensureNotificationPermissionForEnable(
  BuildContext context, {
  String reason =
      'Notifications are disabled for LOG. Open system settings and allow notifications to enable this reminder.',
}) async {
  final osEnabled = await NotificationService.isOsNotificationsEnabled();
  if (!osEnabled) {
    if (!context.mounted) return false;
    final openSettings = await showNotificationSettingsDialog(
      context,
      message: reason,
    );
    if (openSettings) {
      await openAppSettings();
    }
    return false;
  }

  final appEnabled = await NotificationService.isAppNotificationsEnabled();
  if (appEnabled) return true;
  if (!context.mounted) return false;

  final enableInApp = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppColors.surface(dialogContext),
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.lg,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.largeCardRadius,
        side: BorderSide(
          color: AppColors.primaryBorderColor(dialogContext),
          width: AppDimensions.borderWidth,
        ),
      ),
      titlePadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      contentPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      actionsPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: AppComponents.iconContainerDecoration(dialogContext),
            child: Icon(
              Icons.notifications_paused_rounded,
              color: AppTheme.primaryAccentColor(dialogContext),
              size: AppDimensions.iconSm,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              'App Notifications Disabled',
              style: AppTextStyles.heading3.copyWith(
                color: AppTheme.headingTextColor(dialogContext),
              ),
            ),
          ),
        ],
      ),
      content: Text(
        'App notifications are currently turned off in Manage Notification. Enable them to set this reminder?',
        style: AppTextStyles.bodyRegular.copyWith(
          color: AppTheme.textSecondaryColor(dialogContext),
          height: 1.45,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          style: TextButton.styleFrom(
            foregroundColor: AppTheme.textSecondaryColor(dialogContext),
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.pillRadius,
            ),
            textStyle: AppTextStyles.label.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.primaryAccentColor(dialogContext),
            foregroundColor: Theme.of(dialogContext).colorScheme.onPrimary,
            elevation: 0,
            minimumSize: const Size(0, 36),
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
          child: const Text('Enable'),
        ),
      ],
    ),
  );
  if (enableInApp == true) {
    await NotificationService.setAppNotificationsEnabled(true);
    return true;
  }
  return false;
}
