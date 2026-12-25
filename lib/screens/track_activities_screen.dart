import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../widgets/full_screen_page.dart';
import '../widgets/app_bar_icon_button.dart';
import '../widgets/app_spacers.dart';
import 'manage_labels_screen.dart';
import 'add_activity_screen.dart';
import 'activity_details_screen.dart';
import '../models/activity.dart';
import '../models/check_in.dart';
import '../models/task.dart';
import '../controllers/track_activities_controller.dart';
import '../widgets/app_provider.dart';
import '../widgets/app_empty_state.dart';

class TrackActivitiesScreen extends StatefulWidget {
  const TrackActivitiesScreen({super.key});

  @override
  State<TrackActivitiesScreen> createState() => _TrackActivitiesScreenState();
}

class _TrackActivitiesScreenState extends State<TrackActivitiesScreen> {
  late final TrackActivitiesController _controller;
  bool _archivedExpanded = false;
  
  @override
  void initState() {
    super.initState();
    _controller = TrackActivitiesController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // CRITICAL: Registers this component to rebuild on theme switch
    return AppProvider<TrackActivitiesController>(
      notifier: _controller,
      child: Builder(
        builder: (context) {
          final controller = AppProvider.watch<TrackActivitiesController>(context);
          return FullScreenPage(
            showScaffold: true,
            isScrollable: false,
            title: 'Track Activities',
            titleStyle: AppTextStyles.heading2,
            showBackButton: true,
            padding: EdgeInsets.zero,
            actions: [
              AppBarIconButton(
                icon: Icons.add_rounded,
                tooltip: 'Add Activity',
                onTap: _navigateToAddActivity,
              ),
            ],

            children: [
              Expanded(
                child: controller.isLoading
                    ? Center(
                        child: CircularProgressIndicator(
                          color: AppTheme.primaryAccentColor(context),
                        ),
                      )
                    : (controller.errorMessage != null
                        ? Center(
                            child: Text(
                              controller.errorMessage!,
                              style: AppTextStyles.bodyRegular.copyWith(
                                color: AppTheme.errorColor,
                              ),
                            ),
                          )
                        : (controller.activities.isEmpty
                            ? _buildEmptyState()
                            : SingleChildScrollView(
                                physics: const BouncingScrollPhysics(
                                  parent: AlwaysScrollableScrollPhysics(),
                                ),
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    left: AppDimensions
                                        .compactScreenHorizontalPadding,
                                    right: AppDimensions
                                        .compactScreenHorizontalPadding,
                                    top: AppSpacing.sm,
                                    bottom: MediaQuery.paddingOf(context).bottom +
                                        AppSpacing.xxl,
                                  ),
                                  child: _buildList(
                                    controller.activities,
                                    controller.checkIns,
                                    controller.tasks,
                                  ),
                                ),
                              ))),
              ),
            ],
          );
        }
      ),
    );
  }

  Widget _buildList(List<Activity> activities, List<CheckIn> checkIns, List<Task> tasks) {
    final active =
        activities.where((a) => a.isActive && !a.isArchived).toList();
    final inactive =
        activities.where((a) => !a.isActive && !a.isArchived).toList();
    final archived = activities.where((a) => a.isArchived).toList();

    bool isExpired(Activity activity) {
      if (activity.endDate != null) {
        final today = DateTime.now();
        final endMidnight = DateTime(activity.endDate!.year, activity.endDate!.month, activity.endDate!.day);
        final todayMidnight = DateTime(today.year, today.month, today.day);
        return todayMidnight.isAfter(endMidnight);
      }
      return false;
    }

    bool isToday(DateTime date) {
      final now = DateTime.now();
      return date.day == now.day && date.month == now.month && date.year == now.year;
    }

    String? getSortingTime(Activity activity) {
      if (activity.trackingType == 'multiple') {
        final todayTask = tasks.firstWhere(
          (s) => s.activityId == activity.id && isToday(s.timestamp) && s.subTasks.isNotEmpty,
          orElse: () => Task(id: '', activityId: '', taskName: '', timestamp: DateTime.now(), checked: false),
        );
        for (var template in activity.subTaskTemplates) {
          final parts = template.split('|');
          if (parts.length > 1) {
            final timeStr = parts.last;
            final isCheckedIn = todayTask.subTasks.any((st) => st.title == parts.first && st.checked);
            if (!isCheckedIn) {
              return timeStr;
            }
          }
        }
        // Fallback: first scheduled subtask's time
        for (var template in activity.subTaskTemplates) {
          final parts = template.split('|');
          if (parts.length > 1) {
            return parts.last;
          }
        }
      }
      return activity.scheduledTime;
    }

    int compareActive(Activity a, Activity b) {
      final aExpired = isExpired(a);
      final bExpired = isExpired(b);
      if (aExpired != bExpired) {
        return aExpired ? 1 : -1;
      }
      final aTime = getSortingTime(a);
      final bTime = getSortingTime(b);
      if (aTime != null && bTime != null) {
        return aTime.compareTo(bTime);
      }
      if (aTime != null && bTime == null) {
        return -1;
      }
      if (aTime == null && bTime != null) {
        return 1;
      }
      return a.timestamp.compareTo(b.timestamp);
    }

    int compareInactive(Activity a, Activity b) {
      final aExpired = isExpired(a);
      final bExpired = isExpired(b);
      if (aExpired != bExpired) {
        return aExpired ? 1 : -1;
      }
      final aTime = getSortingTime(a);
      final bTime = getSortingTime(b);
      if (aTime != null && bTime != null) {
        return aTime.compareTo(bTime);
      }
      if (aTime != null && bTime == null) {
        return -1;
      }
      if (aTime == null && bTime != null) {
        return 1;
      }
      return b.timestamp.compareTo(a.timestamp);
    }

    active.sort(compareActive);
    inactive.sort(compareInactive);
    archived.sort(compareInactive);

    if (active.isEmpty && inactive.isEmpty && archived.isEmpty) {
      return _buildEmptyState();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (active.isNotEmpty) ...[
          _buildSectionHeader(
            'Active Activities',
            icon: Icons.bolt_rounded,
            count: active.length,
          ),
          const VGapSm(),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: active.length,
            itemBuilder: (context, index) {
              final a = active[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: ActivityCard(
                  key: ValueKey(a.id),
                  activity: a,
                  onTap: () => _navigateToActivityDetails(a),
                ),
              );
            },
          ),
          const VGapSm(),
        ],
        if (inactive.isNotEmpty) ...[
          _buildSectionHeader(
            'Paused Activities',
            icon: Icons.pause_circle_outline_rounded,
            count: inactive.length,
          ),
          const VGapSm(),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: inactive.length,
            itemBuilder: (context, index) {
              final a = inactive[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: ActivityCard(
                  key: ValueKey(a.id),
                  activity: a,
                  onTap: () => _navigateToActivityDetails(a),
                ),
              );
            },
          ),
          const VGapSm(),
        ],
        if (archived.isNotEmpty) ...[
          InkWell(
            onTap: () => setState(() => _archivedExpanded = !_archivedExpanded),
            borderRadius: AppRadius.inputRadius,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: AppComponents.sectionHeader(
                context,
                title: 'Archived Activities',
                icon: Icons.archive_outlined,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppComponents.compactPillBadge(
                      label: '${archived.length}',
                      backgroundColor: AppColors.surfaceSecondary(context),
                      foregroundColor: AppTheme.textSecondaryColor(context),
                      borderColor: AppColors.divider(context),
                    ),
                    const HGapXs(),
                    Icon(
                      _archivedExpanded
                          ? Icons.keyboard_arrow_down_rounded
                          : Icons.chevron_right_rounded,
                      size: 18,
                      color: AppTheme.textMutedColor(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_archivedExpanded) ...[
            const VGapSm(),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: archived.length,
              itemBuilder: (context, index) {
                final a = archived[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: ActivityCard(
                    key: ValueKey(a.id),
                    activity: a,
                    onTap: () => _navigateToActivityDetails(a),
                  ),
                );
              },
            ),
          ],
          const VGapSm(),
        ],
        const VGapMd(),
      ],
    );
  }

  Widget _buildSectionHeader(
    String title, {
    required IconData icon,
    required int count,
  }) {
    return AppComponents.sectionHeader(
      context,
      title: title,
      icon: icon,
      trailing: AppComponents.compactPillBadge(
        label: '$count',
        backgroundColor: AppColors.primaryContainerColor(context),
        foregroundColor: AppTheme.primaryAccentColor(context),
      ),
    );
  }

  Widget _buildEmptyState() {
    return AppEmptyState(
      icon: Icons.playlist_add_rounded,
      title: 'No Activities Tracked',
      description: 'Create daily check-in habits or recurring tasks.',
      actionLabel: 'Add Activity',
      onActionPressed: _navigateToAddActivity,
    );
  }

  void _navigateToAddActivity() {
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
          }) {
            _addActivity(
              name, trackingType, targetCount,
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
          },
        ),
      ),
    );
  }

  void _navigateToActivityDetails(Activity activity) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ActivityDetailsScreen(
          activityId: activity.id,
        ),
      ),
    );
  }

  void _addActivity(
    String name, String trackingType, int targetCount, {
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
    try {
      await _controller.createActivity(
        name, trackingType, targetCount,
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
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to add activity: $e'), backgroundColor: AppTheme.errorColor),
        );
      }
    }
  }
}

class ActivityCard extends StatelessWidget {
  final Activity activity;
  final VoidCallback onTap;

  const ActivityCard({
    super.key,
    required this.activity,
    required this.onTap,
  });

  static const _dayLabelsShort = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  String _getRepeatDaysLabel(List<int> days) {
    if (days.toSet().length == 7) return 'Every day';
    return days.map((d) => _dayLabelsShort[d - 1]).join(', ');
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

  IconData _getTypeIcon(String trackingType) {
    return trackingType == 'multiple'
        ? Icons.checklist_rounded
        : Icons.check_circle_outline_rounded;
  }

  String _getTypeLabel(String trackingType) {
    return trackingType == 'multiple' ? 'Checklist' : 'Single';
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

  static const ColorFilter _grayscaleFilter = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final isActive = activity.isActive;
    final isArchived = activity.isArchived;
    final primaryAccent = AppTheme.primaryAccentColor(context);
    final typeIcon = _getTypeIcon(activity.trackingType);

    double progressPercent = 0.0;
    final start = activity.startDate;
    final end = activity.endDate;
    if (start != null && end != null) {
      final today = DateTime.now();
      final startMidnight = DateTime(start.year, start.month, start.day);
      final endMidnight = DateTime(end.year, end.month, end.day);
      final todayMidnight = DateTime(today.year, today.month, today.day);

      final totalDays = endMidnight.difference(startMidnight).inDays + 1;
      int elapsedDays = todayMidnight.difference(startMidnight).inDays + 1;
      if (todayMidnight.isBefore(startMidnight)) {
        elapsedDays = 0;
      } else if (todayMidnight.isAfter(endMidnight)) {
        elapsedDays = totalDays;
      }
      progressPercent =
          totalDays > 0 ? (elapsedDays / totalDays).clamp(0.0, 1.0) : 0.0;
    }

    final card = Material(
      color: Colors.transparent,
      borderRadius: AppRadius.cardRadius,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.cardRadius,
        child: Container(
          decoration: AppComponents.cardDecoration(context),
          child: ClipRRect(
            borderRadius: AppRadius.cardRadius,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 10,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Leading symbol or tracking icon
                      Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: AppComponents.iconContainerDecoration(
                          context,
                          color: isActive
                              ? AppColors.primaryContainerColor(context)
                              : AppColors.surfaceSecondary(context),
                        ),
                        child: activity.symbolValue != null &&
                                activity.symbolValue!.isNotEmpty
                            ? HourLogLabelConfig.buildSymbol(
                                activity.symbolValue!,
                                size: 22,
                                color: isActive
                                    ? primaryAccent
                                    : AppTheme.textMutedColor(context),
                              )
                            : Icon(
                                typeIcon,
                                size: AppDimensions.iconSm,
                                color: isActive
                                    ? primaryAccent
                                    : AppTheme.textMutedColor(context),
                              ),
                      ),
                      const HGapMd(),
                      // Name + compact metadata pills
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    activity.name,
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      color: isActive
                                          ? AppTheme.headingTextColor(context)
                                          : AppTheme.textSecondaryColor(
                                              context,
                                            ),
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const HGapXs(),
                                if (isActive)
                                  AppComponents.compactPillBadge(
                                    label: '+${activity.points} XP',
                                    backgroundColor: AppTheme.rewardColor
                                        .withValues(alpha: 0.18),
                                    foregroundColor:
                                        AppTheme.headingTextColor(context),
                                    icon: Icons.star_rounded,
                                    iconColor: AppTheme.rewardColor,
                                  )
                                else
                                  AppComponents.compactPillBadge(
                                    label: activity.isArchived
                                        ? 'ARCHIVED'
                                        : 'PAUSED',
                                    backgroundColor:
                                        AppColors.surfaceSecondary(context),
                                    foregroundColor:
                                        AppTheme.textMutedColor(context),
                                    borderColor: AppColors.divider(context),
                                  ),
                                const HGapXs(),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 16,
                                  color: AppTheme.textMutedColor(context),
                                ),
                              ],
                            ),
                            if (isActive) ...[
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: AppSpacing.xs,
                                runSpacing: AppSpacing.xs,
                                children: [
                                  AppComponents.compactPillBadge(
                                    label: _getTypeLabel(activity.trackingType),
                                    backgroundColor:
                                        AppColors.primaryContainerColor(
                                      context,
                                    ),
                                    foregroundColor: primaryAccent,
                                    icon: typeIcon,
                                  ),
                                  if (activity.category != null &&
                                      activity.category!.trim().isNotEmpty)
                                    AppComponents.compactPillBadge(
                                      label: activity.category!,
                                      backgroundColor:
                                          AppColors.surfaceSecondary(context),
                                      foregroundColor:
                                          AppTheme.textSecondaryColor(context),
                                      borderColor: AppColors.divider(context),
                                      icon: _getCategoryIcon(
                                        activity.category!,
                                      ),
                                      iconColor:
                                          AppTheme.textSecondaryColor(context),
                                    ),
                                  if (activity.scheduledTime != null)
                                    AppComponents.compactPillBadge(
                                      label: _formatScheduledTime(
                                        activity.scheduledTime!,
                                      ),
                                      backgroundColor:
                                          AppColors.primaryContainerColor(
                                        context,
                                      ),
                                      foregroundColor: primaryAccent,
                                      icon: Icons.access_time_rounded,
                                    ),
                                  AppComponents.compactPillBadge(
                                    label: _getRepeatDaysLabel(
                                      activity.repeatDays,
                                    ),
                                    backgroundColor:
                                        AppColors.surfaceSecondary(context),
                                    foregroundColor:
                                        AppTheme.textSecondaryColor(context),
                                    borderColor: AppColors.divider(context),
                                    icon: Icons.repeat_rounded,
                                    iconColor:
                                        AppTheme.textSecondaryColor(context),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (isActive &&
                    start != null &&
                    end != null &&
                    progressPercent > 0)
                  LinearProgressIndicator(
                    value: progressPercent,
                    minHeight: 2.5,
                    backgroundColor: AppColors.divider(context),
                    valueColor: AlwaysStoppedAnimation<Color>(primaryAccent),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!isArchived) return card;
    return ColorFiltered(
      colorFilter: _grayscaleFilter,
      child: card,
    );
  }
}
