import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import 'app_spacers.dart';
import 'app_icons.dart';
import 'expandable_description.dart';
import '../models/activity.dart';
import '../models/check_in.dart';
import '../models/task.dart';
import '../screens/activity_details_screen.dart';
import '../screens/manage_labels_screen.dart';
import '../services/activity_service.dart';
import '../services/check_in_service.dart';
import 'activity_streak_card.dart';
import 'log_hours_sheet.dart';
import 'party_celebration_overlay.dart';
import 'app_toast.dart';
import 'sheet_header.dart';

class ActivityCheckInSheet extends StatefulWidget {
  final Activity activity;
  final DateTime? selectedDate;

  /// Disables the check-in controls while still showing the day's state.
  final bool subtasksReadOnly;

  /// When provided, swiping left on the check-in card skips for today.
  final VoidCallback? onSkip;

  const ActivityCheckInSheet({
    super.key,
    required this.activity,
    this.selectedDate,
    this.subtasksReadOnly = false,
    this.onSkip,
  });

  @override
  State<ActivityCheckInSheet> createState() => _ActivityCheckInSheetState();
}

class _ActivityCheckInSheetState extends State<ActivityCheckInSheet> {
  final ActivityService _activityService = ActivityService();
  final CheckInService _checkInService = CheckInService();
  final DateTime _now = DateTime.now();
  late Stream<List<CheckIn>> _checkInsStream;
  late Stream<List<Task>> _tasksStream;
  late final DateTime _targetDate;

  bool _isToday(DateTime date) {
    return date.day == _targetDate.day && date.month == _targetDate.month && date.year == _targetDate.year;
  }

  bool _isLogAllowed({bool skipped = false}) {
    final now = DateTime.now();
    final todayMidnight = DateTime(now.year, now.month, now.day);
    final yesterdayMidnight = todayMidnight.subtract(const Duration(days: 1));
    final targetMidnight = DateTime(_targetDate.year, _targetDate.month, _targetDate.day);
    // Skipped days are locked until the skip is undone.
    if (skipped) return false;
    return !targetMidnight.isAfter(todayMidnight) && !targetMidnight.isBefore(yesterdayMidnight);
  }

  bool _isTargetDaySkipped(List<CheckIn> checkIns) =>
      checkIns.any((c) => _isToday(c.timestamp) && c.skipped);

  bool get _isTargetToday {
    final now = DateTime.now();
    return _targetDate.year == now.year &&
        _targetDate.month == now.month &&
        _targetDate.day == now.day;
  }

  Future<void> _confirmSkip() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface(dialogContext),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.cardRadius,
          side: BorderSide(
            color: AppColors.primaryBorderColor(dialogContext),
            width: AppDimensions.borderWidth,
          ),
        ),
        title: Text(
          'Skip for today?',
          style: AppTextStyles.heading3.copyWith(
            color: AppColors.headingTextColor(dialogContext),
          ),
        ),
        content: Text(
          'Skip "${widget.activity.name}" for today? Check-ins will be paused until you undo.',
          style: AppTextStyles.bodyRegular.copyWith(
            color: AppColors.textSecondaryColor(dialogContext),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Cancel',
              style: AppTextStyles.label.copyWith(
                color: AppColors.textSecondaryColor(dialogContext),
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Skip',
              style: AppTextStyles.label.copyWith(
                color: AppColors.warningColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    widget.onSkip?.call();
    Navigator.pop(context);
  }

  void _undoSkip(List<CheckIn> checkIns) {
    final skips = checkIns.where((c) => _isToday(c.timestamp) && c.skipped).toList();
    if (skips.isEmpty) return;
    AppToast.show(
      context: context,
      message: 'Skip removed - back to normal',
      backgroundColor: AppTheme.successColor,
    );
    // Close immediately; the skip records are deleted in the background.
    Navigator.pop(context);
    for (final c in skips) {
      _checkInService.deleteCheckIn(c.id).catchError((Object e) {
        debugPrint('Failed to undo skip: $e');
      });
    }
  }

  String get _categoryIllustrationAsset {
    switch (widget.activity.category?.trim().toLowerCase()) {
      case 'habit':
        return 'assets/images/checkin_habit_illustration.png';
      case 'work':
        return 'assets/images/checkin_work_illustration.png';
      case 'study':
        return 'assets/images/checkin_study_illustration.png';
      case 'health':
        return 'assets/images/checkin_health_illustration.png';
      case 'goal':
        return 'assets/images/checkin_goal_illustration.png';
      default:
        return 'assets/images/dashboard_greeting_mountain.png';
    }
  }

  double _subTaskScale(int totalSubTasks) =>
      totalSubTasks > 0 ? 1.0 / totalSubTasks : 1.0;

  String _formatStars(double stars) {
    final rounded = double.parse(stars.toStringAsFixed(2));
    return rounded == rounded.roundToDouble()
        ? rounded.round().toString()
        : rounded.toString();
  }

  String _getDayLabel() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final target = DateTime(_targetDate.year, _targetDate.month, _targetDate.day);
    if (target == today) {
      return 'today';
    } else if (target == yesterday) {
      return 'yesterday';
    } else {
      return 'for this day';
    }
  }

  @override
  void initState() {
    super.initState();
    _targetDate = widget.selectedDate ?? DateTime.now();
    _checkInsStream = _checkInService.getCheckInsStreamForActivity(widget.activity.id);
    _tasksStream = _activityService.getTasksForActivityStream(widget.activity.id);
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: RepaintBoundary(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.9,
          ),
          child: Material(
            color: AppTheme.background(context).withValues(alpha: 0.97),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            clipBehavior: Clip.antiAlias,
            elevation: 8,
            shadowColor: AppTheme.shadowColor(context),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                border: Border.all(color: AppTheme.borderColor(context), width: 1),
              ),
              child: StreamBuilder<List<CheckIn>>(
              stream: _checkInsStream,
              initialData: const <CheckIn>[],
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Error loading history', style: TextStyle(color: AppTheme.errorColor)),
                  );
                }
                final checkIns = snapshot.data ?? const <CheckIn>[];

                return StreamBuilder<List<Task>>(
                  stream: _tasksStream,
                  initialData: const <Task>[],
                  builder: (context, tasksSnapshot) {
                    if (tasksSnapshot.hasError) {
                      return Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('Error loading tasks', style: TextStyle(color: AppTheme.errorColor)),
                      );
                    }
                    final tasks = tasksSnapshot.data ?? const <Task>[];
                    return _buildSheetContent(checkIns, tasks);
                  },
                );
              },
            ),
          ),
        ),
      ),
    ),
    );
  }

  String? _cleanScheduledTime(String? raw) {
    if (raw == null) return null;
    final t = raw.trim();
    if (t.isEmpty || t.toLowerCase() == 'null') return null;
    return t;
  }

  List<String> get _effectiveSubTaskTemplates {
    if (widget.activity.subTaskTemplates.isNotEmpty) {
      return widget.activity.subTaskTemplates;
    }
    if (widget.activity.trackingType == 'single') {
      final time = _cleanScheduledTime(widget.activity.scheduledTime) ?? '';
      return [time.isEmpty ? widget.activity.name : '${widget.activity.name}|$time'];
    }
    return const [];
  }

  bool get _usesSubTaskTemplates =>
      widget.activity.trackingType == 'multiple' ||
      widget.activity.trackingType == 'single';

  Widget _buildSheetContent(List<CheckIn> checkIns, List<Task> tasks) {
    // Calculate today's completed check-ins
    final todayCheckIns = checkIns.where((c) => _isToday(c.timestamp) && c.checked).toList();
    final hasSkip = _isTargetDaySkipped(checkIns);
    
    final todayTask = _usesSubTaskTemplates
        ? tasks.firstWhere(
            (s) => _isToday(s.timestamp) && s.subTasks.isNotEmpty,
            orElse: () => Task(id: '', activityId: '', taskName: '', timestamp: DateTime.now(), checked: false),
          )
        : null;

    final todayCount = _usesSubTaskTemplates
        ? todayTask!.subTasks.where((s) => s.checked).length
        : todayCheckIns.length;

    final targetCount = _usesSubTaskTemplates
        ? (todayTask!.id.isNotEmpty ? todayTask.subTasks.length : _effectiveSubTaskTemplates.length)
        : widget.activity.targetCount;

    final isMultiple = targetCount > 1;
    final bool isCompleted = todayCount >= targetCount;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const VGapMd(),
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.borderColor(context),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const VGapMd(),
        SheetHeader(
          title: widget.activity.name,
          padding: const EdgeInsets.fromLTRB(24, 0, 20, 0),
          leading: (widget.activity.symbolValue != null &&
                  widget.activity.symbolValue!.isNotEmpty)
              ? HourLogLabelConfig.buildSymbol(
                  widget.activity.symbolValue!,
                  size: 28,
                  color: AppTheme.primaryAccentColor(context),
                )
              : Icon(
                  Icons.bolt_rounded,
                  color: AppTheme.primaryAccentColor(context),
                  size: 28,
                ),
          subtitleWidget: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('⭐', style: TextStyle(fontSize: 13)),
                    const HGapXs(),
                    Text(
                      '+${widget.activity.points}',
                      style: const TextStyle(
                        color: Color(0xFFB45309),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const HGapSm(),
              Tooltip(
                message: 'Activity Details',
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ActivityDetailsScreen(
                          activityId: widget.activity.id,
                        ),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.subtleFillColor(context),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.open_in_new_rounded,
                      size: 15,
                      color: AppTheme.textSecondaryColor(context),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const VGapSm(),

        Flexible(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              24,
              0,
              24,
              MediaQuery.paddingOf(context).bottom + 20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              // Streak & weekly progress card
              RepaintBoundary(
                child: ActivityStreakCard(
                  activity: widget.activity,
                  checkIns: checkIns,
                  tasks: tasks,
                  referenceDate: _targetDate,
                ),
              ),
              const VGapMd(),

              // 1. Current Check-In Section (only for legacy single activities without subTaskTemplates)
              if (widget.activity.trackingType == 'single' && !_usesSubTaskTemplates && !widget.subtasksReadOnly) ...[
                _buildCurrentCheckInCard(isCompleted, todayCount, targetCount, isMultiple, todayCheckIns, tasks, hasSkip),
                const VGapXs(),
              ],

              // Tasks checklist section (if activity has tasks enabled)
              if (_usesSubTaskTemplates) ...[
                _buildSubTasksSection(tasks, hasSkip, locked: widget.subtasksReadOnly),
                const VGapXs(),
              ],

              if (hasSkip && _isTargetToday) ...[
                Center(
                  child: TextButton.icon(
                    onPressed: () => _undoSkip(checkIns),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primaryAccentColor(context),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      textStyle: AppTextStyles.label.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    icon: const Icon(Icons.undo_rounded, size: 16),
                    label: const Text('Undo skip'),
                  ),
                ),
                const VGapSm(),
              ] else if (todayCount > 0 &&
                  widget.activity.defaultDurationMinutes != null) ...[
                OutlinedButton.icon(
                  onPressed: () {
                    final now = DateTime.now();
                    final defaultMins = widget.activity.defaultDurationMinutes!;
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => LogHoursSheet(
                        initialLabel: widget.activity.name,
                        initialActivityId: widget.activity.id,
                        initialStartTime:
                            now.subtract(Duration(minutes: defaultMins)),
                        initialEndTime: now,
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryAccentColor(context),
                    side: BorderSide(color: AppTheme.borderColor(context)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.schedule_rounded, size: 18),
                  label: const Text(
                    'Log Hours',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const VGapMd(),
              ] else if (widget.onSkip != null && !hasSkip && _isTargetToday) ...[
                Center(
                  child: TextButton.icon(
                    onPressed: _confirmSkip,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.warningColor,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      textStyle: AppTextStyles.label.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    icon: const Icon(Icons.next_plan_rounded, size: 16),
                    label: const Text('Skip for today'),
                  ),
                ),
                const VGapSm(),
              ] else
                const VGapSm(),

              // Description section (shown below the action buttons if present)
              if (widget.activity.description != null && widget.activity.description!.isNotEmpty) ...[
                _buildDescriptionSection(widget.activity.description!),
                const VGapMd(),
              ],
              
              ],
            ),
          ),
        ),
      ],
    );
  }

  // CURRENT DATE & TIME CHECK-IN WIDGET
  Widget _buildCurrentCheckInCard(bool isCompleted, int todayCount, int targetCount, bool isMultiple, List<CheckIn> todayCheckIns, List<Task> tasks, bool hasSkip) {
    final canLog = _isLogAllowed(skipped: hasSkip);
    final formattedTime = todayCheckIns.isNotEmpty
        ? DateFormat('h:mm a').format(todayCheckIns.first.timestamp)
        : DateFormat('h:mm a').format(_now);

    final Widget card = Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: isCompleted
            ? AppTheme.primaryColor.withValues(alpha: 0.08)
            : AppTheme.surface(context).withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isCompleted
              ? AppTheme.primaryColor.withValues(alpha: 0.25)
              : AppTheme.borderColor(context),
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Text Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isMultiple ? 'Daily Progress' : 'Daily Habit Check-in',
                  style: TextStyle(
                    color: AppTheme.textPrimaryColor(context),
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const VGapXs(),
                Text(
                  isMultiple
                      ? '$todayCount of $targetCount logged ${_getDayLabel()}'
                      : (isCompleted ? 'Checked in ${_getDayLabel()} at $formattedTime' : 'Not checked in yet ${_getDayLabel()}'),
                  style: AppTheme.bodySmall.copyWith(
                    color: isCompleted ? AppTheme.successColor.withValues(alpha: 0.8) : AppTheme.textSecondaryColor(context),
                  ),
                ),
              ],
            ),
          ),
          const HGapMd(),
          
          // Action Checkbox/Button on the right
          GestureDetector(
            onTap: !canLog ? null : () => _handleTodayCheckIn(isCompleted, todayCheckIns, tasks, hasSkip),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: widget.activity.trackingType == 'single' ? BoxShape.rectangle : BoxShape.circle,
                borderRadius: widget.activity.trackingType == 'single' ? BorderRadius.circular(6) : null,
                color: isCompleted
                    ? AppTheme.primaryColor.withValues(alpha: !canLog ? 0.5 : 1.0)
                    : Colors.transparent,
                border: Border.all(
                  color: isCompleted
                      ? AppTheme.primaryColor.withValues(alpha: !canLog ? 0.5 : 1.0)
                      : AppTheme.textSecondaryColor(context).withValues(alpha: !canLog ? 0.25 : 0.5),
                  width: 2,
                ),
              ),
              child: widget.activity.trackingType == 'single'
                  ? (isCompleted
                      ? Icon(
                          Icons.check,
                          size: 14,
                          color: AppTheme.selectedChipTextColor(context)
                              .withValues(alpha: !canLog ? 0.5 : 1.0),
                        )
                      : null)
                  : Icon(
                      Icons.add,
                      size: 14,
                      color: (isCompleted
                              ? AppTheme.selectedChipTextColor(context)
                              : AppTheme.primaryAccentColor(context))
                          .withValues(alpha: !canLog ? 0.5 : 1.0),
                    ),
            ),
          ),
        ],
      ),
    );

    return _SwipeCoverPill(
      enabled: canLog,
      isChecked: isCompleted,
      onTriggered: () => _handleTodayCheckIn(isCompleted, todayCheckIns, tasks, hasSkip),
      child: card,
    );
  }

  Widget _buildDescriptionSection(String description) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconSm(Icons.description_rounded, color: AppTheme.textSecondary),
            const HGapSm(),
            Text(
              'Description'.toUpperCase(),
              style: AppTheme.bodySmall.copyWith(
                color: AppTheme.textSecondaryColor(context),
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
        const VGapSm(),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surface(context).withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppTheme.borderColor(context),
              width: 1,
            ),
          ),
          child: ExpandableDescription(
            text: description,
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textPrimaryColor(context).withValues(alpha: 0.7),
            ),
          ),
        ),
      ],
    );
  }

  // ACTIONS
  void _handleTodayCheckIn(bool isCompleted, List<CheckIn> todayCheckIns, List<Task> tasks, bool hasSkip) async {
    if (!_isLogAllowed(skipped: hasSkip)) return;

    // For single check-ins, limit to 1 per day
    if (widget.activity.trackingType == 'single' && isCompleted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Already checked in ${_getDayLabel()}!'),
          backgroundColor: AppTheme.warningColor,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    final checkInNow = DateTime(
      _targetDate.year,
      _targetDate.month,
      _targetDate.day,
      DateTime.now().hour,
      DateTime.now().minute,
      DateTime.now().second,
    );

    double awardedStars = widget.activity.points.toDouble();

    // For multiple activity sync subtasks logic
    if (_usesSubTaskTemplates) {
      final todayTask = tasks.firstWhere(
        (s) => _isToday(s.timestamp) && s.subTasks.isNotEmpty,
        orElse: () => Task(id: '', activityId: '', taskName: '', timestamp: checkInNow, checked: false),
      );

      if (todayTask.id.isEmpty) {
        // Create today's container and check all subtasks
        final List<SubTask> initialSubTasks = _effectiveSubTaskTemplates.map((template) {
          final parts = template.split('|');
          final title = parts.first;
          final timeStr = _cleanScheduledTime(parts.length > 1 ? parts.last : null);
          return SubTask(
            id: 'subtask-${DateTime.now().millisecondsSinceEpoch}-${template.hashCode}',
            title: title,
            checked: true,
            scheduledTime: timeStr,
          );
        }).toList();

        await _activityService.createTask(
          widget.activity.id,
          widget.activity.name,
          checkInNow,
          true,
          subTasks: initialSubTasks,
        );

        final scale = _subTaskScale(initialSubTasks.length);
        // Create check-in entries for each subtask
        for (var st in initialSubTasks) {
          await _checkInService.createCheckIn(
            widget.activity.id,
            checkInNow,
            true,
            subTaskName: st.title,
            scale: scale,
          );
        }
      } else {
        // Toggle all unchecked subtasks to checked
        final List<SubTask> updatedSubTasks = List<SubTask>.from(todayTask.subTasks);
        final scale = _subTaskScale(updatedSubTasks.length);
        int newlyChecked = 0;
        bool modified = false;
        for (int i = 0; i < updatedSubTasks.length; i++) {
          if (!updatedSubTasks[i].checked) {
            updatedSubTasks[i] = updatedSubTasks[i].copyWith(checked: true);
            modified = true;
            newlyChecked++;

            await _checkInService.createCheckIn(
              widget.activity.id,
              checkInNow,
              true,
              subTaskName: updatedSubTasks[i].title,
              scale: scale,
            );
          }
        }
        awardedStars = widget.activity.points * scale * newlyChecked;
        if (modified) {
          final updatedTask = todayTask.copyWith(subTasks: updatedSubTasks, checked: true);
          await _activityService.updateTask(updatedTask);
        }
      }
    }

    if (!mounted) return;
    AppToast.show(
      context: context,
      message: "Rewarded ${_formatStars(awardedStars)} Stars! ⭐",
      backgroundColor: Colors.amber[800],
    );
  }

  // TASKS UI SECTION
  Widget _buildSubTasksSection(List<Task> tasks, bool hasSkip, {bool locked = false}) {
    final canLog = !locked && _isLogAllowed(skipped: hasSkip);
    final List<_SubTaskUiItem> uiItems = [];

    if (_usesSubTaskTemplates) {
      // Find today's container Task document
      final todayTask = tasks.firstWhere(
        (s) => _isToday(s.timestamp) && s.subTasks.isNotEmpty,
        orElse: () => Task(id: '', activityId: '', taskName: '', timestamp: DateTime.now(), checked: false),
      );

      if (todayTask.id.isEmpty) {
        // Container not created in Firestore yet: show templates as unchecked
        for (var template in _effectiveSubTaskTemplates) {
          final parts = template.split('|');
          final title = parts.first;
          final timeStr = _cleanScheduledTime(parts.length > 1 ? parts.last : null);
          uiItems.add(_SubTaskUiItem(
            name: title,
            checked: false,
            subTaskId: null,
            isTemplate: true,
            scheduledTime: timeStr,
          ));
        }
      } else {
        // Show subtasks from today's container Task
        for (var st in todayTask.subTasks) {
          final isTemplate = _effectiveSubTaskTemplates.any((t) => t.split('|').first == st.title);
          uiItems.add(_SubTaskUiItem(
            name: st.title,
            checked: st.checked,
            subTaskId: st.id,
            isTemplate: isTemplate,
            scheduledTime: _cleanScheduledTime(st.scheduledTime),
          ));
        }
      }
    }

    final displayItems = uiItems;
    final checkedCount = uiItems.where((i) => i.checked).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconSm(Icons.playlist_add_check_rounded, color: AppTheme.textSecondary),
            const HGapSm(),
            Text(
              'Tasks Checklist'.toUpperCase(),
              style: AppTheme.bodySmall.copyWith(
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
        const VGapMd(),

        // List of sub-tasks
        if (displayItems.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: Text(
                'No tasks defined for this activity.',
                style: AppTheme.bodySmall.copyWith(fontStyle: FontStyle.italic),
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Column(
              children: [
                ...displayItems.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  final isLast = index == displayItems.length - 1;

                  final Widget itemContainer = Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: !canLog
                          ? AppColors.surfaceSecondary(context).withValues(alpha: 0.5)
                          : (item.checked
                              ? AppTheme.primaryColor.withValues(alpha: 0.08)
                              : AppTheme.surface(context).withValues(alpha: 0.45)),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: !canLog
                            ? AppTheme.borderColor(context).withValues(alpha: 0.45)
                            : (item.checked
                                ? AppTheme.primaryColor.withValues(alpha: 0.25)
                                : AppTheme.borderColor(context)),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  item.name,
                                  style: TextStyle(
                                    color: !canLog
                                        ? AppTheme.textMutedColor(context)
                                        : (item.checked
                                            ? AppTheme.textSecondaryColor(context)
                                            : AppTheme.textPrimaryColor(context)),
                                    decoration: item.checked ? TextDecoration.lineThrough : null,
                                    fontSize: 14,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (_usesSubTaskTemplates && item.scheduledTime != null && item.scheduledTime!.isNotEmpty) ...[
                                const HGapSm(),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: (!canLog || item.checked)
                                        ? AppTheme.subtleFillColor(context)
                                        : AppTheme.primaryColor.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.notifications_active_rounded,
                                        size: 10,
                                        color: !canLog
                                            ? AppTheme.textMutedColor(context)
                                            : (item.checked
                                                ? AppTheme.textSecondaryColor(context).withValues(alpha: 0.4)
                                                : AppTheme.primaryAccentColor(context)),
                                      ),
                                      const HGapXs(),
                                      Text(
                                        _formatTimeString(item.scheduledTime!),
                                        style: TextStyle(
                                          color: !canLog
                                              ? AppTheme.textMutedColor(context)
                                              : (item.checked
                                                  ? AppTheme.textSecondaryColor(context).withValues(alpha: 0.4)
                                                  : AppTheme.primaryAccentColor(context)),
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const HGapSm(),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: !canLog ? null : () {
                            _toggleSubTask(item, tasks, hasSkip, locked: locked);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: item.checked
                                    ? AppTheme.primaryColor.withValues(alpha: !canLog ? 0.5 : 1.0)
                                    : Colors.transparent,
                                border: Border.all(
                                  color: item.checked
                                      ? AppTheme.primaryColor.withValues(alpha: !canLog ? 0.5 : 1.0)
                                      : AppTheme.textSecondaryColor(context).withValues(alpha: !canLog ? 0.25 : 0.5),
                                  width: 2,
                                ),
                              ),
                              child: item.checked
                                  ? Icon(
                                      Icons.check,
                                      size: 13,
                                      color: AppTheme.selectedChipTextColor(context)
                                          .withValues(alpha: !canLog ? 0.5 : 1.0),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );

                  return Padding(
                    padding: EdgeInsets.only(bottom: isLast ? 0 : 8),
                    child: _SwipeCoverPill(
                      enabled: canLog,
                      isChecked: item.checked,
                      onTriggered: () => _toggleSubTask(item, tasks, hasSkip, locked: locked),
                      child: itemContainer,
                    ),
                  );
                }),
                if (checkedCount > 0) ...[
                  const VGapSm(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Rewarded ${_formatStars(widget.activity.points * _subTaskScale(uiItems.length) * checkedCount)} Stars',
                        style: TextStyle(
                          color: Colors.amber[400],
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.star_rounded, color: Colors.amber, size: 14),
                    ],
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  String _formatTimeForDisplay(TimeOfDay t) {
    final hour = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final minute = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  String _formatTimeString(String time24h) {
    try {
      final parts = time24h.split(':');
      if (parts.length != 2) return time24h;
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      final time = TimeOfDay(hour: hour, minute: minute);
      return _formatTimeForDisplay(time);
    } catch (_) {
      return time24h;
    }
  }

  void _toggleSubTask(_SubTaskUiItem item, List<Task> tasks, bool hasSkip, {bool locked = false}) async {
    if (locked || !_isLogAllowed(skipped: hasSkip)) return;

    final newChecked = !item.checked;
    if (newChecked) {
      PartyCelebrationOverlay.show(context);
    }
    final checkInNow = DateTime(
      _targetDate.year,
      _targetDate.month,
      _targetDate.day,
      DateTime.now().hour,
      DateTime.now().minute,
      DateTime.now().second,
    );

    if (_usesSubTaskTemplates) {
      // Find today's container Task
      final todayTask = tasks.firstWhere(
        (s) => _isToday(s.timestamp) && s.subTasks.isNotEmpty,
        orElse: () => Task(id: '', activityId: '', taskName: '', timestamp: checkInNow, checked: false),
      );

      try {
        if (todayTask.id.isEmpty) {
          // Create a new Task container for today with all templates
          final List<SubTask> initialSubTasks = _effectiveSubTaskTemplates.map((template) {
            final parts = template.split('|');
            final title = parts.first;
            final timeStr = _cleanScheduledTime(parts.length > 1 ? parts.last : null);
            final isToggled = title == item.name && timeStr == item.scheduledTime;

            return SubTask(
              id: 'subtask-${DateTime.now().millisecondsSinceEpoch}-${template.hashCode}',
              title: title,
              checked: isToggled,
              scheduledTime: timeStr,
            );
          }).toList();

          final allChecked = initialSubTasks.every((st) => st.checked);

          await _activityService.createTask(
            widget.activity.id,
            widget.activity.name,
            checkInNow,
            allChecked,
            subTasks: initialSubTasks,
          );

          if (newChecked) {
            final scale = _subTaskScale(initialSubTasks.length);
            await _checkInService.createCheckIn(
              widget.activity.id,
              checkInNow,
              true,
              subTaskName: item.name,
              scale: scale,
            );
            if (!mounted) return;
            AppToast.show(
              context: context,
              message: "Rewarded ${_formatStars(widget.activity.points * scale)} Stars! ⭐",
              backgroundColor: Colors.amber[800],
            );
          }
        } else {
          // Toggle the subtask inside the existing container
          final List<SubTask> updatedSubTasks = List<SubTask>.from(todayTask.subTasks);
          final index = updatedSubTasks.indexWhere((st) {
            if (item.subTaskId != null) {
              return st.id == item.subTaskId;
            } else {
              return st.title == item.name && st.scheduledTime == item.scheduledTime;
            }
          });

          if (index != -1) {
            updatedSubTasks[index] = updatedSubTasks[index].copyWith(checked: newChecked);
            
            final allChecked = updatedSubTasks.isNotEmpty && updatedSubTasks.every((st) => st.checked);
            final updatedTask = todayTask.copyWith(subTasks: updatedSubTasks, checked: allChecked);
            await _activityService.updateTask(updatedTask);

            // Create or delete check-in log entry
            if (newChecked) {
              final scale = _subTaskScale(updatedSubTasks.length);
              await _checkInService.createCheckIn(
                widget.activity.id,
                checkInNow,
                true,
                subTaskName: item.name,
                scale: scale,
              );
              if (!mounted) return;
              AppToast.show(
                context: context,
                message: "Rewarded ${_formatStars(widget.activity.points * scale)} Stars! ⭐",
                backgroundColor: Colors.amber[800],
              );
            } else {
              final existing = await _checkInService.getCheckInsForActivity(widget.activity.id);
              final todayCheckIn = existing.firstWhere(
                (c) => _isToday(c.timestamp) && c.subTaskName == item.name && c.checked,
                orElse: () => CheckIn(id: '', activityId: '', timestamp: checkInNow, checked: false),
              );
              if (todayCheckIn.id.isNotEmpty) {
                await _checkInService.deleteCheckIn(todayCheckIn.id);
              }
            }
          }
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to toggle sub-task: $e'), backgroundColor: AppTheme.errorColor),
        );
      }
    }
  }
}

class _SubTaskUiItem {
  final String name;
  final bool checked;
  final String? subTaskId;
  final bool isTemplate;
  final String? scheduledTime;

  _SubTaskUiItem({
    required this.name,
    required this.checked,
    this.subTaskId,
    required this.isTemplate,
    this.scheduledTime,
  });
}

class _SwipeCoverPill extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final bool isChecked;
  final VoidCallback onTriggered;

  const _SwipeCoverPill({
    required this.child,
    required this.enabled,
    this.isChecked = false,
    required this.onTriggered,
  });

  @override
  State<_SwipeCoverPill> createState() => _SwipeCoverPillState();
}

class _SwipeCoverPillState extends State<_SwipeCoverPill> {
  double _dragOffset = 0.0;

  void _finishDrag(double width) {
    final progress = (_dragOffset.abs() / width).clamp(0.0, 1.0);
    if (progress >= 0.45) {
      widget.onTriggered();
    }
    setState(() {
      _dragOffset = 0.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth > 0 ? constraints.maxWidth : 300.0;
        final progress = (_dragOffset.abs() / width).clamp(0.0, 1.0);
        final fromLeft = _dragOffset >= 0;
        final activeColor =
            widget.isChecked ? AppTheme.warningColor : AppTheme.successColor;
        final activeIcon =
            widget.isChecked ? Icons.undo_rounded : Icons.check_rounded;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: widget.enabled
              ? (details) {
                  setState(() {
                    _dragOffset = (_dragOffset + details.delta.dx * 1.6)
                        .clamp(-width, width);
                  });
                }
              : null,
          onHorizontalDragEnd: widget.enabled ? (_) => _finishDrag(width) : null,
          onHorizontalDragCancel: widget.enabled ? () => _finishDrag(width) : null,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                widget.child,
                if (_dragOffset != 0.0)
                  Positioned.fill(
                    child: Align(
                      alignment: fromLeft ? Alignment.centerLeft : Alignment.centerRight,
                      child: Container(
                        width: width * progress,
                        color: activeColor.withValues(alpha: 0.28),
                        alignment: fromLeft ? Alignment.centerLeft : Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: progress > 0.12
                            ? Icon(
                                activeIcon,
                                color: activeColor,
                                size: 20,
                              )
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}


