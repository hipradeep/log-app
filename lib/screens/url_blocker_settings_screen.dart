import 'package:flutter/material.dart';
import '../controllers/url_blocker_controller.dart';
import '../core/theme/app_theme.dart';
import '../models/url_blocker_models.dart';
import '../widgets/app_spacers.dart';
import '../widgets/full_screen_page.dart';
import '../widgets/glass_modal_sheet.dart';

class UrlBlockerSettingsScreen extends StatefulWidget {
  final UrlBlockerController controller;

  const UrlBlockerSettingsScreen({
    super.key,
    required this.controller,
  });

  @override
  State<UrlBlockerSettingsScreen> createState() =>
      _UrlBlockerSettingsScreenState();
}

class _UrlBlockerSettingsScreenState extends State<UrlBlockerSettingsScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.refreshStatus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.controller.refreshStatus();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _showRestrictedSettingsHelp() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => GlassModalSheet(
        title: 'Enable Accessibility',
        isScrollable: true,
        subtitle: 'Required for app & path blocking on Android 13+',
        children: [
          const _HelpStepRow(
            number: '1',
            text:
                'Open Accessibility Settings -> LOG Focus Blocker and tap the toggle once. If Android shows "Restricted setting", tap OK.',
          ),
          const VGapSm(),
          const _HelpStepRow(
            number: '2',
            text:
                'Tap "Open App Info" below -> tap the 3-dot menu (⋮) -> select "Allow restricted settings".',
          ),
          const VGapSm(),
          const _HelpStepRow(
            number: '3',
            text:
                'Go back to Accessibility Settings and turn LOG Focus Blocker ON.',
          ),
          const VGapLg(),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    widget.controller.openAppInfoSettings();
                  },
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppTheme.borderColor(context)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                  ),
                  child: Text(
                    'Open App Info',
                    style: TextStyle(
                      color: AppTheme.textPrimaryColor(context),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const HGapSm(),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    widget.controller.openAccessibilitySettings();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                  ),
                  child: const Text(
                    'Accessibility',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
          const VGapSm(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 32;
    return FullScreenPage(
      showScaffold: true,
      isScrollable: true,
      title: 'Blocker Settings',
      showBackButton: true,
      padding: EdgeInsets.fromLTRB(20, 8, 20, bottomPadding),
      children: [
        ValueListenableBuilder<BlockerNativeStatus>(
          valueListenable: widget.controller.statusNotifier,
          builder: (context, status, _) {
            final dividerColor = AppTheme.borderColor(context);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SettingsSectionLabel('Network'),
                const VGapSm(),
                _SettingsGroupedCard(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Strict DNS (Block DoH)',
                                  style: AppTheme.bodyMedium.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimaryColor(context),
                                  ),
                                ),
                                const VGapXs(),
                                Text(
                                  status.privateDnsActive
                                      ? 'Private DNS detected — keep this ON'
                                      : 'Stops Chrome Secure DNS bypass',
                                  style: AppTheme.bodySmall.copyWith(
                                    fontSize: 12,
                                    color: status.privateDnsActive
                                        ? AppTheme.warningColor
                                        : AppTheme.textSecondaryColor(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const HGapSm(),
                          _SettingsSwitch(
                            value: status.strictDoH,
                            onChanged: widget.controller.setStrictDoH,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const VGapLg(),
                const _SettingsSectionLabel('Permissions'),
                const VGapSm(),
                _SettingsGroupedCard(
                  children: [
                    _PermissionStatusRow(
                      title: 'VPN DNS Firewall',
                      subtitle: 'Blocks domains across all browsers',
                      isGranted: status.vpnGranted,
                      actionLabel: 'Grant',
                      onTap: widget.controller.requestVpnPermission,
                    ),
                    Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: dividerColor,
                    ),
                    _PermissionStatusRow(
                      title: 'Accessibility Guard',
                      subtitle: 'Blocks native apps & Shorts/Reels',
                      isGranted: status.accessibilityEnabled,
                      actionLabel: 'Enable',
                      onTap: _showRestrictedSettingsHelp,
                    ),
                    Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: dividerColor,
                    ),
                    _PermissionStatusRow(
                      title: 'Unrestricted Battery',
                      subtitle: 'Keeps blocker running in background',
                      isGranted: status.batteryOptimizationIgnored,
                      actionLabel: 'Allow',
                      onTap:
                          widget.controller.requestIgnoreBatteryOptimizations,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SettingsSectionLabel extends StatelessWidget {
  final String text;
  const _SettingsSectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text.toUpperCase(),
        style: AppTheme.bodySmall.copyWith(
          color: AppTheme.textSecondaryColor(context),
          fontWeight: FontWeight.w700,
          fontSize: 11,
          letterSpacing: 0.9,
        ),
      ),
    );
  }
}

class _SettingsGroupedCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsGroupedCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface(context).withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(AppRadius.largeCard),
        border: Border.all(
          color: AppTheme.borderColor(context),
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

class _SettingsSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingsSwitch({
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final primaryAccent = AppTheme.primaryAccentColor(context);
    return Transform.scale(
      scale: 0.74,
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
    );
  }
}

class _PermissionStatusRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool isGranted;
  final String actionLabel;
  final VoidCallback onTap;

  const _PermissionStatusRow({
    required this.title,
    required this.subtitle,
    required this.isGranted,
    required this.actionLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimaryColor(context),
                  ),
                ),
                const VGapXs(),
                Text(
                  subtitle,
                  style: AppTheme.bodySmall.copyWith(
                    fontSize: 12,
                    color: AppTheme.textSecondaryColor(context),
                  ),
                ),
              ],
            ),
          ),
          const HGapSm(),
          if (isGranted)
            Icon(
              Icons.check_circle_rounded,
              size: 20,
              color: AppTheme.successColor,
            )
          else
            TextButton(
              onPressed: onTap,
              child: Text(
                actionLabel,
                style: TextStyle(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HelpStepRow extends StatelessWidget {
  final String number;
  final String text;

  const _HelpStepRow({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryColor,
            ),
          ),
        ),
        const HGapSm(),
        Expanded(
          child: Text(
            text,
            style: AppTheme.bodySmall.copyWith(
              color: AppTheme.textPrimaryColor(context),
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
