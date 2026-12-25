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

  String _getRepeatDaysLabel(List<int> days) {
    const dayLabelsShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    if (days.length == 7) return 'Every day';
    return days.map((d) => dayLabelsShort[d - 1][0]).join(', ');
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
        return 'Multiple Tasks';
      case 'single':
      default:
        return 'Single Habit';
    }
  }

  IconData _getTrackingTypeIcon(String trackingType) {
    switch (trackingType) {
      case 'multiple':
        return Icons.repeat_rounded;
      case 'single':
      default:
        return Icons.bolt_rounded;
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
          : null,
      children: [
        // 1. Activity Information Card
        _buildActivityInfoCard(activity, typeIcon),
        const SizedBox(height: AppSpacing.xxl),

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
          _InactiveMaxStreakCard(
            activity: activity,
            checkIns: checkIns,
            tasks: tasks,
          ),

        // 3. Tasks
        if (activity.hasSubTasks) ...[
          const SizedBox(height: AppSpacing.xxl),
          _buildTaskListSection(activity, tasks, checkIns),
        ],

        // 4. Schedule & Settings
        const SizedBox(height: AppSpacing.xxl),
        _buildScheduleDetailsCard(activity),

        // 5. This Month Calendar + View All Months (+ Start Again when inactive)
        const SizedBox(height: AppSpacing.xxl),
        _ActivityMonthCalendarSection(
          activity: activity,
          checkIns: checkIns,
          tasks: tasks,
          onStartAgain: activity.isActive
              ? null
              : () => _startActivityAgain(activity),
        ),

        const SizedBox(height: AppSpacing.xxxl),
      ],
    );
  }

  Widget _buildActivityInfoCard(Activity activity, IconData typeIcon) {
    final primaryAccent = AppTheme.primaryAccentColor(context);
    final description = activity.description?.trim() ?? '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.cardPadding),
      decoration: AppComponents.largeCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: AppComponents.iconContainerDecoration(context),
                child: activity.symbolValue != null && activity.symbolValue!.isNotEmpty
                    ? HourLogLabelConfig.buildSymbol(
                        activity.symbolValue!,
                        size: 26,
                        color: primaryAccent,
                      )
                    : Icon(
                        typeIcon,
                        color: primaryAccent,
                        size: AppDimensions.iconMd,
                      ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity.name,
                      style: AppTextStyles.heading2,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AppComponents.pillBadge(
                          label: _getTrackingTypeLabel(activity.trackingType),
                          backgroundColor: AppColors.primaryContainerColor(context),
                          foregroundColor: primaryAccent,
                        ),
                        AppComponents.pillBadge(
                          label: '+${activity.points} XP',
                          backgroundColor: AppTheme.rewardColor,
                          foregroundColor: AppColors.lightHeading,
                        ),
                        if (!activity.isActive)
                          AppComponents.pillBadge(
                            label: 'Inactive',
                            backgroundColor: AppTheme.textSecondaryColor(context)
                                .withValues(alpha: 0.14),
                            foregroundColor: AppTheme.textSecondaryColor(context),
                            borderColor: AppTheme.textSecondaryColor(context)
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
            const SizedBox(height: AppSpacing.lg),
            ExpandableDescription(
              text: description,
              style: AppTextStyles.bodyRegular.copyWith(
                color: AppTheme.textPrimaryColor(context),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildScheduleDetailsCard(Activity activity) {
    final start = activity.startDate;
    final end = activity.endDate;
    final divider = Divider(
      height: 1,
      thickness: AppDimensions.borderWidth,
      color: AppColors.divider(context),
    );

    final rows = <Widget>[
      _buildDetailRow(
        icon: Icons.calendar_today_rounded,
        label: 'Repeat Days',
        value: _getRepeatDaysLabel(activity.repeatDays),
      ),
      divider,
      _buildDetailRow(
        icon: Icons.date_range_rounded,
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
        icon: Icons.access_time_rounded,
        label: 'Reminder Time',
        value: activity.scheduledTime != null
            ? _formatScheduledTime(activity.scheduledTime!)
            : 'Not set',
      ),
      divider,
      _buildDetailRow(
        icon: Icons.notifications_active_rounded,
        label: 'Reminder Enabled',
        value: activity.reminderEnabled ? 'Yes' : 'No',
      ),
      divider,
      _buildDetailRow(
        icon: Icons.stars_rounded,
        iconColor: AppTheme.rewardColor,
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

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimensions.cardPadding),
      decoration: AppComponents.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppComponents.sectionHeader(
            context,
            title: 'Schedule & Settings',
            icon: Icons.settings_rounded,
          ),
          const SizedBox(height: AppSpacing.xs),
          ...rows,
        ],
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
            thickness: AppDimensions.borderWidth,
            color: AppColors.divider(context),
          ),
        );
      }

      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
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
                AppComponents.pillBadge(
                  label: formattedTime,
                  backgroundColor: AppColors.primaryContainerColor(context),
                  foregroundColor: AppTheme.primaryAccentColor(context),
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
          title: 'Tasks',
          icon: Icons.playlist_add_check_rounded,
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppDimensions.cardPadding),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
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
                      color: AppTheme.textSecondaryColor(context),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Text(
                  value,
                  textAlign: TextAlign.right,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppTheme.headingTextColor(context),
                  ),
                ),
              ],
            ),
          ),
        ],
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface(context),
        title: Text(
          'Delete "${activity.name}"?',
          style: AppTextStyles.heading3,
        ),
        content: Text(
          'Are you sure you want to delete this activity? All associated daily progress will be removed.',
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
              'Delete',
              style: AppTextStyles.label.copyWith(color: AppTheme.errorColor),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _activityService.deleteActivity(activity.id);
        messenger.showSnackBar(
          const SnackBar(content: Text('Activity deleted from Firestore.')),
        );
        return true;
      } catch (e) {
        messenger.showSnackBar(
          SnackBar(content: Text('Failed to delete activity: $e'), backgroundColor: AppTheme.errorColor),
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
  final VoidCallback? onStartAgain;

  const _ActivityMonthCalendarSection({
    required this.activity,
    required this.checkIns,
    required this.tasks,
    this.onStartAgain,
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
        AppComponents.sectionHeader(
          context,
          title: activity.isActive ? 'This Month' : 'Paused Month',
          icon: activity.isActive
              ? Icons.calendar_month_rounded
              : Icons.pause_circle_rounded,
        ),
        const SizedBox(height: AppSpacing.md),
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
                      DateTime(_visibleMonth.year, _visibleMonth.month - 1, 1),
                    )
                : null,
            onNextMonth: canGoNext
                ? () => _goToMonth(
                      DateTime(_visibleMonth.year, _visibleMonth.month + 1, 1),
                    )
                : null,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () {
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
            style: AppComponents.primaryButtonStyle(
              brightness: Theme.of(context).brightness,
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('View All Months'),
                SizedBox(width: AppSpacing.sm),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: AppDimensions.iconSm,
                ),
              ],
            ),
          ),
        ),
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
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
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


