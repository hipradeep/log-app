import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../widgets/full_screen_page.dart';
import '../widgets/app_text_action_button.dart';
import '../models/activity.dart';
import '../models/check_in.dart';
import '../models/hour_log_entry.dart';
import '../models/task.dart';
import '../controllers/activity_details_controller.dart';
import '../widgets/app_provider.dart';
import '../services/activity_service.dart';
import '../services/hour_log_service.dart';
import '../services/service_locator.dart';
import '../widgets/activity_streak_card.dart';
import '../widgets/expandable_description.dart';
import '../widgets/restart_activity_sheet.dart';
import 'activity_streak_history_screen.dart';
import 'manage_labels_screen.dart';
import 'add_activity_screen.dart';

class ActivityDetailsScreen extends StatefulWidget {
  final String activityId;
  final bool showEditIcon;

  const ActivityDetailsScreen({
    super.key,
    required this.activityId,
    this.showEditIcon = true,
  });

  @override
  State<ActivityDetailsScreen> createState() => _ActivityDetailsScreenState();
}

class _ActivityDetailsScreenState extends State<ActivityDetailsScreen> {
  static const ColorFilter _grayscaleFilter = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  final ActivityService _activityService = getIt<ActivityService>();
  late final ActivityDetailsController _controller;
  late final Stream<List<HourLogEntry>> _hourLogsStream;

  @override
  void initState() {
    super.initState();
    _controller = ActivityDetailsController(activityId: widget.activityId);
    _hourLogsStream = getIt<HourLogService>().getHourLogsStream();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _formatScheduledTime(String timeStr) {
    try {
      final parts = timeStr.split(':');
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      final t = TimeOfDay(hour: hour, minute: minute);
      final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
      final m = t.minute.toString().padLeft(2, '0');
      final period = t.period == DayPeriod.am ? 'AM' : 'PM';
      return '$h:$m $period';
    } catch (_) {
      return timeStr;
    }
  }

  String _getTrackingTypeLabel(String trackingType) {
    switch (trackingType) {
      case 'multiple':
        return 'Checklist';
      case 'single':
      default:
        return 'Single';
    }
  }

  IconData _getTrackingTypeIcon(String trackingType) {
    switch (trackingType) {
      case 'multiple':
        return Icons.checklist_rounded;
      case 'single':
      default:
        return Icons.check_circle_outline_rounded;
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category.trim().toLowerCase()) {
      case 'habit':
        return Icons.autorenew_rounded;
      case 'work':
        return Icons.work_outline_rounded;
      case 'health':
        return Icons.favorite_border_rounded;
      case 'goal':
        return Icons.flag_outlined;
      case 'study':
        return Icons.menu_book_rounded;
      case 'other':
        return Icons.grid_view_rounded;
      default:
        return Icons.label_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // CRITICAL: Registers this component to rebuild on theme switch
    return AppProvider<ActivityDetailsController>(
      notifier: _controller,
      child: Builder(
        builder: (context) {
          final controller = AppProvider.watch<ActivityDetailsController>(context);
          if (controller.isLoading) {
            return Scaffold(
              body: Center(
                child: CircularProgressIndicator(
                  color: AppTheme.primaryAccentColor(context),
                ),
              ),
            );
          }
          if (controller.errorMessage != null) {
            return Scaffold(
              body: Center(
                child: Text(
                  'Error loading activity: ${controller.errorMessage}',
                  style: AppTextStyles.bodyRegular.copyWith(
                    color: AppTheme.errorColor,
                  ),
                ),
              ),
            );
          }
          final activity = controller.activity;
          if (activity == null) {
            return Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Activity not found',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppTheme.headingTextColor(context),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: AppComponents.primaryButtonStyle(
                        brightness: Theme.of(context).brightness,
                      ),
                      child: const Text('Go Back'),
                    ),
                  ],
                ),
              ),
            );
          }

          return _buildDetailsScreen(activity, controller.checkIns, controller.tasks);
        },
      ),
    );
  }

  Widget _buildDetailsScreen(Activity activity, List<CheckIn> checkIns, List<Task> tasks) {
    final typeIcon = _getTrackingTypeIcon(activity.trackingType);

    return FullScreenPage(
      showScaffold: true,
      isScrollable: true,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.compactScreenHorizontalPadding,
      ),
      title: 'Activity Details',
      titleStyle: AppTextStyles.heading2,
      showBackButton: true,
      actions: (widget.showEditIcon && activity.isActive)
          ? [
              AppTextActionButton(
                label: 'Edit',
                onPressed: () => _navigateToEditActivity(activity),
              ),
            ]
          : (activity.isArchived
              ? [
                  PopupMenuButton<String>(
                    tooltip: 'Archived Options',
                    icon: Icon(
                      Icons.settings_outlined,
                      size: AppDimensions.iconSm,
                      color: AppTheme.primaryAccentColor(context),
                    ),
                    color: AppColors.surface(context),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.cardRadius,
                    ),
                    onSelected: (value) {
                      if (value == 'toggle_history') {
                        _activityService.toggleShowPastHistory(
                          activity.id,
                          !activity.showPastHistory,
                        );
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem<String>(
                        value: 'toggle_history',
                        child: Row(
                          children: [
                            Icon(
                              activity.showPastHistory
                                  ? Icons.check_box_rounded
                                  : Icons.check_box_outline_blank_rounded,
                              size: AppDimensions.iconSm,
                              color: activity.showPastHistory
                                  ? AppTheme.primaryAccentColor(context)
                                  : AppTheme.textSecondaryColor(context),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              'Show Past History',
                              style: AppTextStyles.label.copyWith(
                                color: AppTheme.headingTextColor(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ]
              : null),
      children: [
        // 1. Activity Information Card
        _wrapArchivedColorless(
          activity,
          _buildActivityInfoCard(activity, typeIcon),
        ),
        const SizedBox(height: AppSpacing.md),

        // 2. Streak Overview
        if (activity.isActive)
          RepaintBoundary(
            child: ActivityStreakCard(
              activity: activity,
              checkIns: checkIns,
              tasks: tasks,
            ),
          )
        else
          _wrapArchivedColorless(
            activity,
            _InactiveMaxStreakCard(
              activity: activity,
              checkIns: checkIns,
              tasks: tasks,
            ),
          ),

        // 3. Tasks
        if (activity.hasSubTasks) ...[
          const SizedBox(height: AppSpacing.md),
          _wrapArchivedColorless(
            activity,
            _buildTaskListSection(activity, tasks, checkIns),
          ),
        ],

        // 4. Schedule & Settings
        const SizedBox(height: AppSpacing.md),
        _wrapArchivedColorless(
          activity,
          _buildScheduleDetailsCard(activity),
        ),

        // 5. This Month Calendar + View All Months (+ Start Again when inactive)
        const SizedBox(height: AppSpacing.md),
        _ActivityMonthCalendarSection(
          activity: activity,
          checkIns: checkIns,
          tasks: tasks,
          onArchive: (!activity.isActive && !activity.isArchived)
              ? () async {
                  final navigator = Navigator.of(context);
                  final archived = await _confirmDeleteActivity(activity);
                  if (archived && mounted) {
                    navigator.pop();
                  }
                }
              : null,
          onStartAgain: (!activity.isActive && !activity.isArchived)
              ? () => _startActivityAgain(activity)
              : null,
          onUnarchive: activity.isArchived
              ? () => _unarchiveActivity(activity)
              : null,
        ),

        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }

  Widget _wrapArchivedColorless(Activity activity, Widget child) {
    if (!activity.isArchived) return child;
    return ColorFiltered(
      colorFilter: _grayscaleFilter,
      child: child,
    );
  }

  Widget _buildActivityInfoCard(Activity activity, IconData typeIcon) {
    final primaryAccent = AppTheme.primaryAccentColor(context);
    final description = activity.description?.trim() ?? '';

    return ClipRRect(
      borderRadius: AppRadius.largeCardRadius,
      child: Container(
        width: double.infinity,
        decoration: AppComponents.largeCardDecoration(context).copyWith(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.surface(context),
              AppColors.surface(context),
              AppColors.primaryContainerColor(context).withValues(alpha: 0.45),
            ],
            stops: const [0.0, 0.58, 1.0],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _ActivityCardWavePainter(
                    waveColor: AppTheme.primaryAccentColor(context)
                        .withValues(alpha: 0.08),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        alignment: Alignment.center,
                        decoration: AppComponents.iconContainerDecoration(context),
                        child: activity.symbolValue != null &&
                                activity.symbolValue!.isNotEmpty
                            ? HourLogLabelConfig.buildSymbol(
                                activity.symbolValue!,
                                size: 24,
                                color: primaryAccent,
                              )
                            : Icon(
                                typeIcon,
                                color: primaryAccent,
                                size: AppDimensions.iconSm,
                              ),
                      ),
                      Container(
                        width: AppDimensions.borderWidth,
                        height: 32,
                        margin: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        color: AppColors.divider(context),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activity.name,
                              style: AppTextStyles.heading2,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.xs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                AppComponents.compactPillBadge(
                                  label: _getTrackingTypeLabel(
                                    activity.trackingType,
                                  ).toUpperCase(),
                                  backgroundColor:
                                      AppColors.primaryContainerColor(context),
                                  foregroundColor: primaryAccent,
                                  icon: typeIcon,
                                ),
                                AppComponents.compactPillBadge(
                                  label: '+${activity.points} XP',
                                  backgroundColor: AppTheme.rewardColor
                                      .withValues(alpha: 0.18),
                                  foregroundColor:
                                      AppTheme.headingTextColor(context),
                                  icon: Icons.star_rounded,
                                  iconColor: AppTheme.rewardColor,
                                ),
                                if (activity.category != null &&
                                    activity.category!.trim().isNotEmpty)
                                  AppComponents.compactPillBadge(
                                    label: activity.category!.toUpperCase(),
                                    backgroundColor:
                                        AppColors.surfaceSecondary(context),
                                    foregroundColor:
                                        AppTheme.textSecondaryColor(context),
                                    borderColor: AppColors.divider(context),
                                    icon: _getCategoryIcon(activity.category!),
                                    iconColor:
                                        AppTheme.textSecondaryColor(context),
                                  ),
                                if (!activity.isActive)
                                  AppComponents.compactPillBadge(
                                    label: 'INACTIVE',
                                    backgroundColor:
                                        AppTheme.textSecondaryColor(context)
                                            .withValues(alpha: 0.14),
                                    foregroundColor:
                                        AppTheme.textSecondaryColor(context),
                                    borderColor:
                                        AppTheme.textSecondaryColor(context)
                                            .withValues(alpha: 0.3),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    ExpandableDescription(
                      text: description,
                      style: AppTextStyles.bodyRegular.copyWith(
                        color: AppTheme.textPrimaryColor(context),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScheduleDetailsCard(Activity activity) {
    final start = activity.startDate;
    final end = activity.endDate;
    final divider = Divider(
      height: 1,
      indent: 28,
      thickness: AppDimensions.borderWidth,
      color: AppColors.divider(context),
    );

    final rows = <Widget>[
      _buildRepeatDaysRow(activity.repeatDays),
      divider,
      _buildDetailRow(
        icon: Icons.calendar_today_rounded,
        label: 'Start Date',
        value: start != null ? DateFormat('MMM d, yyyy').format(start) : 'Not set',
      ),
      divider,
      _buildDetailRow(
        icon: Icons.event_rounded,
        label: 'End Date',
        value: end != null ? DateFormat('MMM d, yyyy').format(end) : 'Ongoing',
      ),
      divider,
      _buildDetailRow(
        icon: Icons.notifications_active_rounded,
        label: 'Reminder Enabled',
        value: activity.reminderEnabled ? 'Yes' : 'No',
      ),
      if (activity.trackingType != 'multiple') ...[
        divider,
        _buildDetailRow(
          icon: Icons.access_time_rounded,
          label: 'Reminder Time',
          value: activity.scheduledTime != null
              ? _formatScheduledTime(activity.scheduledTime!)
              : 'Not set',
        ),
      ],
      divider,
      _buildDetailRow(
        icon: Icons.flag_rounded,
        label: 'Weight / Priority',
        value: activity.weight >= 3.0
            ? 'High'
            : (activity.weight >= 2.0 ? 'Medium' : 'Low'),
      ),
      divider,
      _buildDetailRow(
        icon: Icons.stars_rounded,
        label: 'Base Reward',
        value: '+${activity.points} XP',
      ),
    ];

    if (activity.isPomodoroFocusEnabled) {
      rows.addAll([
        divider,
        _buildDetailRow(
          icon: Icons.timer_rounded,
          label: 'Focus Duration',
          value: '${activity.focusDuration} min',
        ),
      ]);
    }

    if (activity.defaultDurationMinutes != null) {
      rows.addAll([
        divider,
        _buildDetailRow(
          icon: Icons.schedule_rounded,
          label: 'Default Log Duration',
          value: activity.defaultDurationMinutes! < 60
              ? '${activity.defaultDurationMinutes} min'
              : '${activity.defaultDurationMinutes! ~/ 60}h',
        ),
        divider,
        StreamBuilder<List<HourLogEntry>>(
          stream: _hourLogsStream,
          builder: (context, snapshot) {
            int totalMinutes = 0;
            final entries = snapshot.data ?? const <HourLogEntry>[];
            for (final e in entries) {
              if (e.activityId == activity.id && e.durationMinutes > 0) {
                totalMinutes += e.durationMinutes;
              }
            }
            final h = totalMinutes ~/ 60;
            final m = totalMinutes % 60;
            final formatted = h == 0
                ? '${m}m'
                : (m == 0 ? '${h}h' : '${h}h ${m.toString().padLeft(2, '0')}m');
            return _buildDetailRow(
              icon: Icons.hourglass_bottom_rounded,
              label: 'Logged Hours',
              value: formatted,
            );
          },
        ),
      ]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppComponents.sectionHeader(
          context,
          title: 'Schedule & Settings',
          icon: Icons.settings_rounded,
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: AppComponents.cardDecoration(context),
          child: Column(children: rows),
        ),
      ],
    );
  }

  Widget _buildRepeatDaysRow(List<int> repeatDays) {
    final selectedSet = repeatDays.toSet();
    const dayOrder = [7, 1, 2, 3, 4, 5, 6];
    const dayLetters = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    final primaryAccent = AppTheme.primaryAccentColor(context);
    final primaryContainer = AppColors.primaryContainerColor(context);
    final dividerColor = AppColors.divider(context);
    final mutedColor = AppTheme.textMutedColor(context);

    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppDimensions.settingRowHeight,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(
              Icons.repeat_rounded,
              size: AppDimensions.iconSm,
              color: AppTheme.textSecondaryColor(context),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Repeat Days',
                style: AppTextStyles.label.copyWith(
                  color: AppTheme.textPrimaryColor(context),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              children: List.generate(dayOrder.length, (i) {
                final isSelected = selectedSet.contains(dayOrder[i]);
                return Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected ? primaryContainer : null,
                    border: Border.all(
                      color: isSelected ? primaryAccent : dividerColor,
                      width: isSelected ? 1.2 : AppDimensions.borderWidth,
                    ),
                  ),
                  child: Text(
                    dayLetters[i],
                    style: AppTextStyles.micro.copyWith(
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? primaryAccent : mutedColor,
                      height: 1.0,
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskListSection(
    Activity activity,
    List<Task> tasks,
    List<CheckIn> checkIns,
  ) {
    if (activity.trackingType != 'multiple' || activity.subTaskTemplates.isEmpty) {
      return const SizedBox.shrink();
    }

    final now = DateTime.now();
    final todayKey = ActivityStreakCard.dateKey(
      DateTime(now.year, now.month, now.day),
    );
    Task? todayTask;
    for (final task in tasks) {
      if (ActivityStreakCard.dateKey(task.timestamp) == todayKey &&
          task.subTasks.isNotEmpty) {
        todayTask = task;
        break;
      }
    }

    final completedTitles = <String>{};
    if (todayTask != null) {
      for (final subTask in todayTask.subTasks) {
        if (subTask.checked) {
          completedTitles.add(subTask.title);
        }
      }
    } else {
      for (final checkIn in checkIns) {
        if (checkIn.checked &&
            !checkIn.skipped &&
            ActivityStreakCard.dateKey(checkIn.timestamp) == todayKey &&
            checkIn.subTaskName != null) {
          completedTitles.add(checkIn.subTaskName!.split('|').first);
        }
      }
    }

    final rows = <Widget>[];
    for (var i = 0; i < activity.subTaskTemplates.length; i++) {
      final template = activity.subTaskTemplates[i];
      final parts = template.split('|');
      final title = parts.first;
      final timeStr = parts.length > 1 ? parts.last : null;
      final formattedTime = (timeStr != null && timeStr.isNotEmpty)
          ? _formatScheduledTime(timeStr)
          : null;
      final isCompleted = completedTitles.contains(title);

      if (i > 0) {
        rows.add(
          Divider(
            height: 1,
            indent: 30,
            thickness: AppDimensions.borderWidth,
            color: AppColors.divider(context),
          ),
        );
      }

      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            children: [
              _TaskCheckbox(checked: isCompleted),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isCompleted
                        ? AppTheme.successColor
                        : AppTheme.headingTextColor(context),
                    decoration: isCompleted ? TextDecoration.lineThrough : null,
                    decorationColor: isCompleted ? AppTheme.successColor : null,
                  ),
                ),
              ),
              if (formattedTime != null) ...[
                const SizedBox(width: AppSpacing.sm),
                AppComponents.compactPillBadge(
                  label: formattedTime,
                  backgroundColor: AppColors.primaryContainerColor(context),
                  foregroundColor: AppTheme.primaryAccentColor(context),
                  icon: Icons.notifications_active_rounded,
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppComponents.sectionHeader(
          context,
          title: 'Tasks List',
          icon: Icons.format_list_bulleted_rounded,
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: AppComponents.cardDecoration(context),
          child: Column(children: rows),
        ),
      ],
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    Color? iconColor,
  }) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppDimensions.settingRowHeight,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(
              icon,
              size: AppDimensions.iconSm,
              color: iconColor ?? AppTheme.textSecondaryColor(context),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: AppTextStyles.label.copyWith(
                        color: AppTheme.textPrimaryColor(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Text(
                    value,
                    textAlign: TextAlign.right,
                    style: AppTextStyles.label.copyWith(
                      color: AppTheme.headingTextColor(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }



  Future<bool> _restartActivityWithSheet(Activity activity) async {
    final selection = await RestartActivitySheet.show(context);
    if (selection == null) return false;
    await _activityService.restartActivity(
      activity.id,
      startDate: selection.startDate,
      endDate: selection.endDate,
    );
    return true;
  }

  Future<void> _startActivityAgain(Activity activity) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final restarted = await _restartActivityWithSheet(activity);
      if (restarted && mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('"${activity.name}" is active again.')),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Failed to start activity: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _unarchiveActivity(Activity activity) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface(context),
        title: Text(
          'Unarchive "${activity.name}"?',
          style: AppTextStyles.heading3,
        ),
        content: Text(
          'This activity will be moved back to Paused Activities.',
          style: AppTextStyles.bodyRegular,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: AppTextStyles.label),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Unarchive',
              style: AppTextStyles.label.copyWith(
                color: AppTheme.primaryAccentColor(context),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await _activityService.unarchiveActivity(activity.id);
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('"${activity.name}" moved to Paused Activities.'),
          ),
        );
        navigator.pop();
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Failed to unarchive activity: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  void _navigateToEditActivity(Activity activity) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddActivityScreen(
          onAdd: (name, trackingType, targetCount, {
            List<int> repeatDays = const [1, 2, 3, 4, 5, 6, 7],
            String? scheduledTime,
            DateTime? startDate,
            DateTime? endDate,
            List<String> subTaskTemplates = const [],
            String? description,
            bool reminderEnabled = true,
            double weight = 1.0,
            int points = 10,
            int focusDuration = 25,
            int? defaultDurationMinutes,
            bool isPomodoroFocusEnabled = false,
            String? category,
            String? symbolType,
            String? symbolValue,
          }) {},
          initialActivity: activity,
          onEdit: (name, trackingType, targetCount, {
            List<int> repeatDays = const [1, 2, 3, 4, 5, 6, 7],
            String? scheduledTime,
            DateTime? startDate,
            DateTime? endDate,
            List<String> subTaskTemplates = const [],
            String? description,
            bool reminderEnabled = true,
            double weight = 1.0,
            int points = 10,
            int focusDuration = 25,
            int? defaultDurationMinutes,
            bool isPomodoroFocusEnabled = false,
            String? category,
            String? symbolType,
            String? symbolValue,
          }) async {
            final messenger = ScaffoldMessenger.of(context);
            try {
              await _activityService.updateActivity(
                activity.id, name, trackingType, targetCount,
                repeatDays: repeatDays,
                scheduledTime: scheduledTime,
                startDate: startDate,
                endDate: endDate,
                subTaskTemplates: subTaskTemplates,
                description: description,
                reminderEnabled: reminderEnabled,
                weight: weight,
                points: points,
                focusDuration: focusDuration,
                defaultDurationMinutes: defaultDurationMinutes,
                isPomodoroFocusEnabled: isPomodoroFocusEnabled,
                category: category,
                symbolType: symbolType,
                symbolValue: symbolValue,
              );
              messenger.showSnackBar(
                const SnackBar(content: Text('Activity updated in Firestore.')),
              );
            } catch (e) {
              messenger.showSnackBar(
                SnackBar(content: Text('Failed to update activity: $e'), backgroundColor: AppTheme.errorColor),
              );
            }
          },
          onDelete: () async {
            final navigator = Navigator.of(context);
            final deleted = await _confirmDeleteActivity(activity);
            if (deleted) {
              // Pop the AddActivityScreen first
              navigator.pop();
              // Pop the ActivityDetailsScreen since the activity is deleted
              navigator.pop();
            }
          },
          onToggleActive: () async {
            final navigator = Navigator.of(context);
            final messenger = ScaffoldMessenger.of(context);
            try {
              if (activity.isActive) {
                await _activityService.toggleActivity(activity.id, false);
              } else {
                final restarted = await _restartActivityWithSheet(activity);
                if (!restarted) return;
              }
              navigator.pop(); // close AddActivityScreen
            } catch (e) {
              messenger.showSnackBar(
                SnackBar(content: Text('Failed to update activity: $e'), backgroundColor: AppTheme.errorColor),
              );
            }
          },
          onPause: (resumeAt) async {
            final navigator = Navigator.of(context);
            final messenger = ScaffoldMessenger.of(context);
            try {
              await _activityService.toggleActivity(
                activity.id,
                false,
                resumeAt: resumeAt,
              );
              navigator.pop(); // close AddActivityScreen
            } catch (e) {
              messenger.showSnackBar(
                SnackBar(content: Text('Failed to pause activity: $e'), backgroundColor: AppTheme.errorColor),
              );
            }
          },
        ),
      ),
    );
  }

  Future<bool> _confirmDeleteActivity(Activity activity) async {
    final messenger = ScaffoldMessenger.of(context);
    bool showPastHistory = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface(context),
          title: Text(
            'Archive "${activity.name}"?',
            style: AppTextStyles.heading3,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'This activity will be moved to Archived Activities. All past history and records will be kept.',
                style: AppTextStyles.bodyRegular,
              ),
              const SizedBox(height: AppSpacing.md),
              InkWell(
                borderRadius: AppRadius.inputRadius,
                onTap: () => setDialogState(
                  () => showPastHistory = !showPastHistory,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Checkbox(
                        value: showPastHistory,
                        activeColor: AppTheme.primaryAccentColor(context),
                        onChanged: (v) => setDialogState(
                          () => showPastHistory = v ?? true,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Show Past History',
                          style: AppTextStyles.label.copyWith(
                            color: AppTheme.textPrimaryColor(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('Cancel', style: AppTextStyles.label),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                'Archive',
                style: AppTextStyles.label.copyWith(color: AppTheme.errorColor),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      try {
        await _activityService.deleteActivity(
          activity.id,
          showPastHistory: showPastHistory,
        );
        messenger.showSnackBar(
          const SnackBar(content: Text('Activity archived.')),
        );
        return true;
      } catch (e) {
        messenger.showSnackBar(
          SnackBar(content: Text('Failed to archive activity: $e'), backgroundColor: AppTheme.errorColor),
        );
        return false;
      }
    }
    return false;
  }
}

class _InactiveMaxStreakCard extends StatelessWidget {
  final Activity activity;
  final List<CheckIn> checkIns;
  final List<Task> tasks;

  const _InactiveMaxStreakCard({
    required this.activity,
    required this.checkIns,
    required this.tasks,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dailyProgress =
        ActivityStreakCard.buildDailyProgressMap(activity, checkIns, tasks);
    final (_, maxStreak) = ActivityStreakCard.computeStreaks(
      activity,
      checkIns,
      tasks,
      dailyProgress,
      today,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.cardPadding),
      decoration: AppComponents.cardDecoration(context),
      child: Row(
        children: [
          Icon(
            Icons.local_fire_department_rounded,
            size: AppDimensions.iconMd,
            color: AppTheme.warningColor,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Longest Streak', style: AppTextStyles.caption),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '$maxStreak',
                      style: AppTextStyles.heading2.copyWith(
                        color: AppTheme.primaryAccentColor(context),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      maxStreak == 1 ? 'day' : 'days',
                      style: AppTextStyles.label,
                    ),
                  ],
                ),
                if (activity.pausedAt != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Paused on ${DateFormat('MMM d, yyyy').format(activity.pausedAt!)}',
                    style: AppTextStyles.bodyRegular.copyWith(
                      color: AppTheme.textSecondaryColor(context),
                    ),
                  ),
                ],
                if (activity.resumeAt != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Auto-resumes on ${DateFormat('MMM d, yyyy').format(activity.resumeAt!)}',
                    style: AppTextStyles.bodyRegular.copyWith(
                      color: AppTheme.primaryAccentColor(context),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityMonthCalendarSection extends StatefulWidget {
  final Activity activity;
  final List<CheckIn> checkIns;
  final List<Task> tasks;
  final VoidCallback? onArchive;
  final VoidCallback? onStartAgain;
  final VoidCallback? onUnarchive;

  const _ActivityMonthCalendarSection({
    required this.activity,
    required this.checkIns,
    required this.tasks,
    this.onArchive,
    this.onStartAgain,
    this.onUnarchive,
  });

  @override
  State<_ActivityMonthCalendarSection> createState() =>
      _ActivityMonthCalendarSectionState();
}

class _ActivityMonthCalendarSectionState
    extends State<_ActivityMonthCalendarSection> {
  static final DateFormat _monthLabelFormat = DateFormat('MMMM yyyy');

  late DateTime _today;
  late DateTime _visibleMonth;
  late DateTime _minMonth;
  late DateTime _maxMonth;
  late Map<int, double> _dailyProgress;
  late Set<int> _skippedDays;

  @override
  void initState() {
    super.initState();
    _syncCalendarState(resetVisibleMonth: true);
  }

  @override
  void didUpdateWidget(covariant _ActivityMonthCalendarSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final activityChanged = widget.activity.id != oldWidget.activity.id ||
        widget.activity.isActive != oldWidget.activity.isActive ||
        widget.activity.pausedAt != oldWidget.activity.pausedAt;
    _syncCalendarState(resetVisibleMonth: activityChanged);
  }

  void _syncCalendarState({required bool resetVisibleMonth}) {
    final activity = widget.activity;
    final now = DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    final refDate = (!activity.isActive && activity.pausedAt != null)
        ? activity.pausedAt!
        : _today;
    final targetMonth = DateTime(refDate.year, refDate.month, 1);
    _maxMonth = targetMonth;

    DateTime earliest = activity.startDate ?? _today;
    for (final checkIn in widget.checkIns) {
      if (checkIn.timestamp.isBefore(earliest)) {
        earliest = checkIn.timestamp;
      }
    }
    for (final task in widget.tasks) {
      if (task.timestamp.isBefore(earliest)) {
        earliest = task.timestamp;
      }
    }
    final earliestMonth = DateTime(earliest.year, earliest.month, 1);
    _minMonth = earliestMonth.isAfter(_maxMonth) ? _maxMonth : earliestMonth;

    if (resetVisibleMonth ||
        _visibleMonth.isBefore(_minMonth) ||
        _visibleMonth.isAfter(_maxMonth)) {
      _visibleMonth = targetMonth;
    }

    _dailyProgress = ActivityStreakCard.buildDailyProgressMap(
      activity,
      widget.checkIns,
      widget.tasks,
    );
    _skippedDays = ActivityStreakCard.buildSkippedDaysSet(widget.checkIns);
  }

  void _goToMonth(DateTime candidate) {
    if (candidate.isBefore(_minMonth) || candidate.isAfter(_maxMonth)) return;
    setState(() {
      _visibleMonth = candidate;
    });
  }

  @override
  Widget build(BuildContext context) {
    final activity = widget.activity;
    final canGoPrevious = _visibleMonth.isAfter(_minMonth);
    final canGoNext = _visibleMonth.isBefore(_maxMonth);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!activity.isArchived) ...[
          AppComponents.sectionHeader(
            context,
            title: activity.isActive ? 'This Month' : 'Paused Month',
            icon: activity.isActive
                ? Icons.calendar_month_rounded
                : Icons.pause_circle_rounded,
          ),
          const SizedBox(height: AppSpacing.sm),
          RepaintBoundary(
            child: ActivityMonthCalendarCard(
              monthDate: _visibleMonth,
              monthLabel: _monthLabelFormat.format(_visibleMonth),
              today: _today,
              dailyProgress: _dailyProgress,
              skippedDays: _skippedDays,
              showMonthNavigation: true,
              onPreviousMonth: canGoPrevious
                  ? () => _goToMonth(
                        DateTime(
                          _visibleMonth.year,
                          _visibleMonth.month - 1,
                          1,
                        ),
                      )
                  : null,
              onNextMonth: canGoNext
                  ? () => _goToMonth(
                        DateTime(
                          _visibleMonth.year,
                          _visibleMonth.month + 1,
                          1,
                        ),
                      )
                  : null,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Material(
          color: Colors.transparent,
          borderRadius: AppRadius.pillRadius,
          child: Ink(
            height: AppDimensions.primaryButtonHeight,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: AppRadius.pillRadius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppTheme.primaryAccentColor(context),
                  AppTheme.primaryDark,
                ],
              ),
              boxShadow: AppTheme.isDarkMode(context)
                  ? const []
                  : [
                      BoxShadow(
                        color: AppTheme.primaryAccentColor(context)
                            .withValues(alpha: 0.24),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: InkWell(
              borderRadius: AppRadius.pillRadius,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ActivityStreakHistoryScreen(
                      activity: activity,
                      checkIns: widget.checkIns,
                      tasks: widget.tasks,
                    ),
                  ),
                );
              },
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      activity.isArchived ? 'View History' : 'View All Months',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: Theme.of(context).colorScheme.onPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: Theme.of(context).colorScheme.onPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (widget.onUnarchive != null) ...[
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: widget.onUnarchive,
              style: AppComponents.secondaryButtonStyle(
                brightness: Theme.of(context).brightness,
              ),
              icon: const Icon(
                Icons.unarchive_outlined,
                size: AppDimensions.iconSm,
              ),
              label: const Text('Unarchive'),
            ),
          ),
        ],
        if (widget.onStartAgain != null) ...[
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: widget.onStartAgain,
              style: AppComponents.secondaryButtonStyle(
                brightness: Theme.of(context).brightness,
              ),
              icon: const Icon(
                Icons.play_arrow_rounded,
                size: AppDimensions.iconSm,
              ),
              label: const Text('Start Again'),
            ),
          ),
        ],
        if (widget.onArchive != null) ...[
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: widget.onArchive,
              style: AppComponents.secondaryButtonStyle(
                brightness: Theme.of(context).brightness,
              ).copyWith(
                backgroundColor: WidgetStatePropertyAll(
                  AppTheme.errorColor.withValues(alpha: 0.12),
                ),
                foregroundColor: WidgetStatePropertyAll(AppTheme.errorColor),
              ),
              icon: const Icon(
                Icons.archive_outlined,
                size: AppDimensions.iconSm,
              ),
              label: const Text('Archive'),
            ),
          ),
        ],
      ],
    );
  }
}

class _TaskCheckbox extends StatelessWidget {
  final bool checked;

  const _TaskCheckbox({required this.checked});

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.primaryAccentColor(context);
    return Semantics(
      checked: checked,
      child: Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          color: checked ? primary : null,
          border: Border.all(
            color: checked
                ? primary
                : AppTheme.textSecondaryColor(context).withValues(alpha: 0.55),
            width: 1.5,
          ),
        ),
        child: checked
            ? Icon(
                Icons.check_rounded,
                size: 15,
                color: Theme.of(context).colorScheme.onPrimary,
              )
            : null,
      ),
    );
  }
}

class _ActivityCardWavePainter extends CustomPainter {
  final Color waveColor;

  const _ActivityCardWavePainter({required this.waveColor});

  @override
  void paint(Canvas canvas, Size size) {
    final primaryPaint = Paint()
      ..color = waveColor
      ..style = PaintingStyle.fill;

    final primaryPath = Path()
      ..moveTo(size.width * 0.62, size.height)
      ..cubicTo(
        size.width * 0.68,
        size.height * 0.64,
        size.width * 0.78,
        size.height * 0.22,
        size.width,
        size.height * 0.26,
      )
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(primaryPath, primaryPaint);

    final secondaryPaint = Paint()
      ..color = waveColor.withValues(alpha: waveColor.a * 0.7)
      ..style = PaintingStyle.fill;

    final secondaryPath = Path()
      ..moveTo(size.width * 0.48, size.height)
      ..cubicTo(
        size.width * 0.58,
        size.height * 0.70,
        size.width * 0.74,
        size.height * 0.66,
        size.width * 0.86,
        size.height,
      )
      ..close();

    canvas.drawPath(secondaryPath, secondaryPaint);
  }

  @override
  bool shouldRepaint(covariant _ActivityCardWavePainter oldDelegate) {
    return oldDelegate.waveColor != waveColor;
  }
}


