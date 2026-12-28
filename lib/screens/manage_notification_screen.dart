import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/theme/app_theme.dart';
import '../widgets/full_screen_page.dart';
import '../widgets/app_spacers.dart';
import '../widgets/notification_permission_dialogs.dart';
import '../services/notification_service.dart';

class ManageNotificationScreen extends StatefulWidget {
  const ManageNotificationScreen({super.key});

  @override
  State<ManageNotificationScreen> createState() => _ManageNotificationScreenState();
}

class _ManageNotificationScreenState extends State<ManageNotificationScreen>
    with WidgetsBindingObserver {
  bool _osEnabled = false;
  bool _appEnabled = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final osEnabled = await NotificationService.isOsNotificationsEnabled();
    final appEnabled = await NotificationService.isAppNotificationsEnabled();
    if (mounted) {
      setState(() {
        _osEnabled = osEnabled;
        _appEnabled = appEnabled;
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleAppNotifications(bool value) async {
    if (!_osEnabled) {
      if (!mounted) return;
      final openSettings = await showNotificationSettingsDialog(
        context,
        message:
            'Notification permission is disabled. Open system settings and allow notifications for LOG to enable reminders.',
      );
      if (openSettings) {
        await openAppSettings();
      }
      await _refresh();
      return;
    }

    await NotificationService.setAppNotificationsEnabled(value);
    if (mounted) {
      setState(() {
        _appEnabled = value;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value
                ? 'App notifications enabled.'
                : 'App notifications disabled.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FullScreenPage(
      title: 'Manage Notification',
      titleStyle: AppTextStyles.heading2,
      showBackButton: true,
      isScrollable: true,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.compactScreenHorizontalPadding,
      ),
      children: [
        const VGapSm(),
        _buildNotificationSection(context),
        const VGapXl(),
      ],
    );
  }

  Widget _buildNotificationSection(BuildContext context) {
    final primaryAccent = AppTheme.primaryAccentColor(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppComponents.sectionHeader(
          context,
          title: 'Notifications',
          icon: Icons.notifications_active_rounded,
        ),
        const VGapSm(),
        Container(
          width: double.infinity,
          decoration: AppComponents.cardDecoration(context),
          child: Column(
            children: [
              _SwitchItem(
                icon: Icons.notifications_active_outlined,
                iconColor: primaryAccent,
                title: 'App Notifications',
                subtitle: !_osEnabled
                    ? 'Permission denied. Open system settings to enable notifications.'
                    : (_appEnabled
                        ? 'Allow LOG to show reminders and alerts'
                        : 'Disabled in app. Turn on to receive reminders and alerts.'),
                value: _osEnabled && _appEnabled,
                onChanged: (_isLoading || !_osEnabled)
                    ? null
                    : _toggleAppNotifications,
              ),
              if (!_isLoading && !_osEnabled) ...[
                const _Divider(),
                _MenuItem(
                  icon: Icons.settings_rounded,
                  iconColor: AppTheme.warningColor,
                  title: 'Open Notification Settings',
                  subtitle:
                      'Permission is required before reminders can be enabled',
                  onTap: () async {
                    final openSettings = await showNotificationSettingsDialog(
                      context,
                      message:
                          'Notification permission is disabled. Open system settings and allow notifications for LOG.',
                    );
                    if (openSettings) {
                      await openAppSettings();
                    }
                    await _refresh();
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.cardRadius,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: AppComponents.iconContainerDecoration(
                context,
                color: iconColor.withValues(alpha: 0.14),
              ),
              child: Icon(
                icon,
                color: iconColor,
                size: AppDimensions.iconSm,
              ),
            ),
            const HGapMd(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppTheme.headingTextColor(context),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTextStyles.caption.copyWith(
                      color: AppTheme.textSecondaryColor(context),
                    ),
                  ),
                ],
              ),
            ),
            const HGapXs(),
            Icon(
              Icons.chevron_right_rounded,
              color: AppTheme.textMutedColor(context),
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

class _SwitchItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const _SwitchItem({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final primaryAccent = AppTheme.primaryAccentColor(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: AppComponents.iconContainerDecoration(
              context,
              color: iconColor.withValues(alpha: 0.14),
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: AppDimensions.iconSm,
            ),
          ),
          const HGapMd(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppTheme.headingTextColor(context),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTextStyles.caption.copyWith(
                    color: AppTheme.textSecondaryColor(context),
                  ),
                ),
              ],
            ),
          ),
          const HGapXs(),
          SizedBox(
            height: 26,
            child: Transform.scale(
              scale: 0.78,
              alignment: Alignment.centerRight,
              child: Switch.adaptive(
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                value: value,
                activeTrackColor: primaryAccent,
                activeThumbColor: Theme.of(context).colorScheme.onPrimary,
                inactiveThumbColor: AppTheme.switchInactiveThumbColor(context),
                inactiveTrackColor: AppTheme.switchInactiveTrackColor(context),
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 60,
      thickness: AppDimensions.borderWidth,
      color: AppColors.divider(context),
    );
  }
}
