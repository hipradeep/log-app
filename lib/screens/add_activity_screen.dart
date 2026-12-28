import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../core/theme/app_theme.dart';
import '../widgets/app_spacers.dart';
import '../widgets/full_screen_page.dart';
import '../models/activity.dart';
import '../services/notification_service.dart';
import '../widgets/app_popup_menu_button.dart';
import '../widgets/emoji_picker.dart';
import '../widgets/notification_permission_dialogs.dart';
import '../widgets/pause_activity_sheet.dart';
import 'manage_labels_screen.dart';

class AddActivityScreen extends StatefulWidget {
  final Function(String name, String trackingType, int targetCount, {
    List<int> repeatDays,
    String? scheduledTime,
    DateTime? startDate,
    DateTime? endDate,
    List<String> subTaskTemplates,
    String? description,
    bool reminderEnabled,
    double weight,
    int points,
    int focusDuration,
    int? defaultDurationMinutes,
    bool isPomodoroFocusEnabled,
    String? category,
    String? symbolType,
    String? symbolValue,
  }) onAdd;
  final Activity? initialActivity;
  final String? initialTrackingType;
  final Function(String name, String trackingType, int targetCount, {
    List<int> repeatDays,
    String? scheduledTime,
    DateTime? startDate,
    DateTime? endDate,
    List<String> subTaskTemplates,
    String? description,
    bool reminderEnabled,
    double weight,
    int points,
    int focusDuration,
    int? defaultDurationMinutes,
    bool isPomodoroFocusEnabled,
    String? category,
    String? symbolType,
    String? symbolValue,
  })? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onToggleActive;
  final ValueChanged<DateTime?>? onPause;

  const AddActivityScreen({
    super.key,
    required this.onAdd,
    this.initialActivity,
    this.initialTrackingType,
    this.onEdit,
    this.onDelete,
    this.onToggleActive,
    this.onPause,
  });

  @override
  State<AddActivityScreen> createState() => _AddActivityScreenState();
}

class _AddActivityScreenState extends State<AddActivityScreen> with WidgetsBindingObserver {
  final TextEditingController _activityNameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _subTaskInputController = TextEditingController();
  final List<String> _subTasks = [];
  final FocusNode _focusNode = FocusNode();
  String _trackingType = 'single'; // 'single' or 'multiple'
  bool _canUnfocus = false;
  final Set<int> _draggedIndices = {};
  bool _dragSelectMode = true;
  bool _reminderEnabled = true;
  double _weight = 1.0;
  int _points = 10;
  int _focusDuration = 25;
  int? _defaultDurationMinutes;
  bool _isPomodoroFocusEnabled = false;
  bool _repeatDaysExpanded = false;
  bool _categoryExpanded = false;
  bool _durationExpanded = false;
  bool _showAddTaskInput = false;
  String _category = 'Habit';
  String? _symbolValue;

  static const List<(String, IconData)> _categoryItems = [
    ('Habit', Icons.autorenew_rounded),
    ('Work', Icons.work_outline_rounded),
    ('Health', Icons.favorite_border_rounded),
    ('Goal', Icons.flag_outlined),
    ('Study', Icons.menu_book_rounded),
    ('Other', Icons.grid_view_rounded),
  ];

  // Schedule fields
  List<int> _repeatDays = [1, 2, 3, 4, 5, 6, 7];
  TimeOfDay? _scheduledTime;
  DateTime? _startDate;
  DateTime? _endDate;
  TimeOfDay? _subTaskTime;

  static const _dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _dayValues = [1, 2, 3, 4, 5, 6, 7];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.initialActivity != null) {
      final a = widget.initialActivity!;
      _activityNameController.text = a.name;
      _descriptionController.text = a.description ?? '';
      _trackingType = a.trackingType;
      _repeatDays = List<int>.from(a.repeatDays);
      if (a.trackingType != 'multiple' && a.scheduledTime != null) {
        final parts = a.scheduledTime!.split(':');
        _scheduledTime = TimeOfDay(
          hour: int.parse(parts[0]),
          minute: int.parse(parts[1]),
        );
      }
      _startDate = a.startDate;
      _endDate = a.endDate;
      if (a.subTaskTemplates.isNotEmpty) {
        _subTasks.addAll(a.subTaskTemplates);
      }
      _reminderEnabled = a.reminderEnabled;
      _loadLocalReminderOverride(a.id);
      _weight = a.weight;
      _points = a.points;
      _focusDuration = a.focusDuration;
      _defaultDurationMinutes = a.defaultDurationMinutes;
      _isPomodoroFocusEnabled = a.isPomodoroFocusEnabled;
      _category = (a.category != null && a.category!.trim().isNotEmpty)
          ? a.category!.trim()
          : 'Habit';
      _symbolValue = a.symbolValue;
    } else {
      if (widget.initialTrackingType != null) {
        _trackingType = widget.initialTrackingType!;
      }
      if (_reminderEnabled && _trackingType != 'multiple') {
        _scheduledTime = const TimeOfDay(hour: 8, minute: 0);
      }
    }

  }

  Future<void> _loadLocalReminderOverride(String activityId) async {
    final localEnabled =
        await NotificationService.isActivityReminderEnabledLocally(activityId);
    if (!localEnabled && mounted) {
      setState(() => _reminderEnabled = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _activityNameController.dispose();
    _descriptionController.dispose();
    _subTaskInputController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    if (mounted) {
      final view = View.of(context);
      final bottomInset = view.viewInsets.bottom;
      if (bottomInset > 0) {
        _canUnfocus = true;
      } else if (bottomInset == 0 && _canUnfocus) {
        if (_focusNode.hasFocus) {
          _focusNode.unfocus();
        }
        _canUnfocus = false;
      }
    }
  }

  String? _formatTimeOfDay(TimeOfDay? t) {
    if (t == null) return null;
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _formatTimeForDisplay(TimeOfDay t) {
    final hour = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final minute = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  Future<void> _submit() async {
    final name = _activityNameController.text.trim();
    if (name.isEmpty) return;

    if (_trackingType == 'multiple' && _subTasks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('At least one recurring task is required for Multiple activities.'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    final timeStr = _trackingType == 'multiple'
        ? null
        : _formatTimeOfDay(_scheduledTime);
    final finalSubTasks = _trackingType == 'multiple'
        ? _subTasks
        : (_trackingType == 'single'
            ? <String>[timeStr != null ? '$name|$timeStr' : name]
            : <String>[]);
    final finalTargetCount = _trackingType == 'single'
        ? 1
        : (_trackingType == 'multiple' ? finalSubTasks.length : 1);

    final descriptionStr = _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim();

    if (_reminderEnabled) {
      final allowed = await ensureNotificationPermissionForEnable(
        context,
        reason:
            'Activity reminder permission is disabled. Open system settings and allow notifications for LOG before saving an enabled reminder.',
      );
      if (!allowed) {
        if (mounted) setState(() => _reminderEnabled = false);
        return;
      }
    }

    if (widget.initialActivity != null && widget.onEdit != null) {
      await NotificationService.setActivityReminderEnabledLocally(
        widget.initialActivity!.id,
        _reminderEnabled,
      );
      widget.onEdit!(
        name,
        _trackingType,
        finalTargetCount,
        repeatDays: _repeatDays,
        scheduledTime: timeStr,
        startDate: _startDate,
        endDate: _endDate,
        subTaskTemplates: finalSubTasks,
        description: descriptionStr,
        reminderEnabled: _reminderEnabled
            ? true
            : widget.initialActivity!.reminderEnabled,
        weight: _weight,
        points: _points,
        focusDuration: _focusDuration,
        defaultDurationMinutes: _defaultDurationMinutes ?? 0,
        isPomodoroFocusEnabled: _isPomodoroFocusEnabled,
        category: _category,
        symbolType: _symbolValue != null
            ? (HourLogLabelConfig.isEmoji(_symbolValue!) ? 'emoji' : 'icon')
            : null,
        symbolValue: _symbolValue,
      );
    } else {
      widget.onAdd(
        name,
        _trackingType,
        finalTargetCount,
        repeatDays: _repeatDays,
        scheduledTime: timeStr,
        startDate: _startDate,
        endDate: _endDate,
        subTaskTemplates: finalSubTasks,
        description: descriptionStr,
        reminderEnabled: _reminderEnabled,
        weight: _weight,
        points: _points,
        focusDuration: _focusDuration,
        defaultDurationMinutes: _defaultDurationMinutes ?? 0,
        isPomodoroFocusEnabled: _isPomodoroFocusEnabled,
        category: _category,
        symbolType: _symbolValue != null
            ? (HourLogLabelConfig.isEmoji(_symbolValue!) ? 'emoji' : 'icon')
            : null,
        symbolValue: _symbolValue,
      );
    }
    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> _pickIcon() async {
    final picked = await EmojiPicker.showSymbolPicker(
      context,
      currentValue: _symbolValue ?? '🎯',
      iconCategories: HourLogLabelConfig.iconCategories,
      initialTab: 1,
    );
    if (picked != null && mounted) {
      setState(() => _symbolValue = picked);
    }
  }

  Future<TimeOfDay?> _showThemedTimePicker(TimeOfDay initial) {
    return showTimePicker(
      context: context,
      initialTime: initial,
      builder: (context, child) {
        final currentTheme = Theme.of(context);
        final isDark = AppTheme.isDarkMode(context);
        final surface = AppTheme.surface(context);
        final onSurface = AppTheme.textPrimaryColor(context);
        final secondary = AppTheme.textSecondaryColor(context);
        final accent = AppTheme.primaryAccentColor(context);

        return Theme(
          data: currentTheme.copyWith(
            colorScheme: currentTheme.colorScheme.copyWith(
              primary: AppTheme.primaryColor,
              onPrimary: Colors.white,
              surface: surface,
              onSurface: onSurface,
            ),
            timePickerTheme: TimePickerThemeData(
              backgroundColor: surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              dialBackgroundColor: AppTheme.background(context),
              dialHandColor: AppTheme.primaryColor,
              dialTextColor: onSurface,
              entryModeIconColor: accent,
              hourMinuteColor: AppTheme.primaryColor.withValues(alpha: isDark ? 0.18 : 0.1),
              hourMinuteTextColor: accent,
              dayPeriodColor: WidgetStateColor.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? AppTheme.primaryColor.withValues(alpha: 0.2)
                    : Colors.transparent,
              ),
              dayPeriodTextColor: WidgetStateColor.resolveWith(
                (states) => states.contains(WidgetState.selected) ? accent : secondary,
              ),
              helpTextStyle: TextStyle(
                color: secondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ),
          child: child!,
        );
      },
    );
  }

  Future<void> _pickTime() async {
    final picked = await _showThemedTimePicker(_scheduledTime ?? const TimeOfDay(hour: 8, minute: 0));
    if (picked != null) {
      setState(() => _scheduledTime = picked);
    }
  }

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (isStart ? _startDate : _endDate) ?? now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365 * 3)),
      builder: (context, child) {
        final currentTheme = Theme.of(context);
        return Theme(
          data: currentTheme.copyWith(
            colorScheme: currentTheme.colorScheme.copyWith(
              primary: AppTheme.primaryColor,
              surface: AppTheme.surface(context),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _showPauseActivitySheet() async {
    final result = await PauseActivitySheet.show(context);
    if (result != null && result.confirmed) {
      if (widget.onPause != null) {
        widget.onPause!(result.resumeAt);
      } else {
        widget.onToggleActive?.call();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // CRITICAL: Registers this component to rebuild on theme switch
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: FullScreenPage(
        showScaffold: true,
        isScrollable: true,
        title: widget.initialActivity != null ? 'Edit Activity' : 'New Activity',
        titleStyle: AppTextStyles.heading2,
        showBackButton: true,
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.compactScreenHorizontalPadding,
          vertical: AppSpacing.md,
        ),
        actions: [
          if (widget.initialActivity == null || widget.initialActivity!.isActive)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: AppBarFilledButton(
                label: 'Save',
                onPressed: _submit,
              ),
            ),
          if (widget.initialActivity != null) ...[
            AppPopupMenuButton(
              onSelected: (value) {
                if (value == 'delete') {
                  widget.onDelete?.call();
                } else if (value == 'toggle') {
                  if (widget.initialActivity!.isActive) {
                    _showPauseActivitySheet();
                  } else {
                    widget.onToggleActive?.call();
                  }
                }
              },
              itemBuilder: (context) {
                final isInactive = !(widget.initialActivity!.isActive);
                return [
                  PopupMenuItem<String>(
                    value: 'toggle',
                    child: Row(
                      children: [
                        Icon(
                          isInactive ? Icons.play_arrow_rounded : Icons.pause_rounded,
                          color: isInactive ? AppTheme.successColor : AppTheme.warningColor,
                          size: AppDimensions.iconSm,
                        ),
                        const HGapMd(),
                        Text(
                          isInactive ? 'Activate Tracking' : 'Pause Activity',
                          style: AppTextStyles.label.copyWith(
                            color: isInactive ? AppTheme.successColor : AppTheme.warningColor,
                            fontWeight: isInactive ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.archive_outlined,
                          color: AppTheme.errorColor,
                          size: AppDimensions.iconSm,
                        ),
                        const HGapMd(),
                        Text(
                          'Archive Activity',
                          style: AppTextStyles.label.copyWith(
                            color: AppTheme.errorColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ];
              },
            ),
          ],
        ],

        children: [
          // 1. Top Activity Info Card (Icon + Name + Type + Description + Base Reward)
          _buildTopInfoCard(),

          // 2. Tasks (for Multiple tracking)
          if (_trackingType == 'multiple') ...[
            const SizedBox(height: AppSpacing.md),
            _buildSectionLabel('Tasks', icon: Icons.format_list_bulleted_rounded),
            const VGapSm(),
            _buildSubTaskTemplatesField(),
          ],

          // 3. Schedule & Settings
          const SizedBox(height: AppSpacing.md),
          _buildSectionLabel('Schedule & Settings', icon: Icons.settings_rounded),
          const VGapSm(),
          _buildScheduleAndSettingsCard(),
          const VGapXl(),
        ],
      ),
    );
  }

  Widget _buildTopInfoCard() {
    final primaryAccent = AppTheme.primaryAccentColor(context);
    final divider = Divider(
      height: 1,
      thickness: AppDimensions.borderWidth,
      color: AppColors.divider(context),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppComponents.largeCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon + Activity Name
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: _pickIcon,
                onLongPress: _symbolValue != null
                    ? () => setState(() => _symbolValue = null)
                    : null,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      alignment: Alignment.center,
                      decoration: AppComponents.iconContainerDecoration(context)
                          .copyWith(
                        border: Border.all(
                          color: AppColors.primaryBorderColor(context),
                          width: AppDimensions.borderWidth,
                        ),
                      ),
                      child: _symbolValue != null && _symbolValue!.isNotEmpty
                          ? HourLogLabelConfig.buildSymbol(
                              _symbolValue!,
                              size: 32,
                              color: primaryAccent,
                            )
                          : Icon(
                              Icons.add_reaction_outlined,
                              color: primaryAccent,
                              size: 28,
                            ),
                    ),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: primaryAccent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.surface(context),
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          Icons.edit_rounded,
                          size: 12,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: AppDimensions.borderWidth,
                height: 52,
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                color: AppColors.divider(context),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Activity Name',
                      style: AppTextStyles.caption.copyWith(
                        color: AppTheme.textSecondaryColor(context),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    AppComponents.textField(
                      context,
                      controller: _activityNameController,
                      focusNode: _focusNode,
                      hintText: 'Enter activity name...',
                      style: AppTextStyles.heading2.copyWith(
                        color: AppTheme.headingTextColor(context),
                      ),
                      keyboardType: TextInputType.text,
                      minLines: 1,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const VGapMd(),
          // Description (optional)
          Text(
            'Description (optional)',
            style: AppTextStyles.label.copyWith(
              color: AppTheme.headingTextColor(context),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          AppComponents.textField(
            context,
            controller: _descriptionController,
            hintText: 'Enter activity description...',
            minLines: 2,
            maxLines: 4,
            maxLength: 200,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
          ),
          const VGapSm(),
          divider,
          // Activity Type row
          SizedBox(
            height: AppDimensions.settingRowHeight,
            child: Row(
              children: [
                Icon(
                  Icons.layers_rounded,
                  size: AppDimensions.iconSm,
                  color: AppTheme.textSecondaryColor(context),
                ),
                const HGapSm(),
                Text(
                  'Activity Type',
                  style: AppTextStyles.label.copyWith(
                    color: AppTheme.textPrimaryColor(context),
                  ),
                ),
                const HGapSm(),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _buildTypeChip(
                        'Single',
                        'single',
                        Icons.check_circle_outline_rounded,
                      ),
                      const HGapSm(),
                      _buildTypeChip(
                        'Checklist',
                        'multiple',
                        Icons.checklist_rounded,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          divider,
          // Category row
          _buildCategoryRow(),
        ],
      ),
    );
  }

  Widget _buildCategoryRow() {
    final primaryAccent = AppTheme.primaryAccentColor(context);
    final items = _categoryItems.any((e) => e.$1 == _category)
        ? _categoryItems
        : <(String, IconData)>[
            (_category, Icons.label_outline_rounded),
            ..._categoryItems,
          ];
    final selectedIcon = items
        .firstWhere(
          (e) => e.$1 == _category,
          orElse: () => (_category, Icons.label_outline_rounded),
        )
        .$2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => setState(() => _categoryExpanded = !_categoryExpanded),
          borderRadius: AppRadius.inputRadius,
          child: SizedBox(
            height: AppDimensions.settingRowHeight,
            child: Row(
              children: [
                Icon(
                  Icons.category_rounded,
                  size: AppDimensions.iconSm,
                  color: AppTheme.textSecondaryColor(context),
                ),
                const HGapSm(),
                Expanded(
                  child: Text(
                    'Category',
                    style: AppTextStyles.label.copyWith(
                      color: AppTheme.textPrimaryColor(context),
                    ),
                  ),
                ),
                Icon(
                  selectedIcon,
                  size: 15,
                  color: primaryAccent,
                ),
                const HGapXs(),
                Text(
                  _category,
                  style: AppTextStyles.label.copyWith(
                    color: AppTheme.headingTextColor(context),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const HGapXs(),
                Icon(
                  _categoryExpanded
                      ? Icons.keyboard_arrow_down_rounded
                      : Icons.chevron_right_rounded,
                  size: 18,
                  color: AppTheme.textMutedColor(context),
                ),
              ],
            ),
          ),
        ),
        if (_categoryExpanded)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: items.map((item) {
                final name = item.$1;
                final icon = item.$2;
                final isSelected = _category == name;
                return GestureDetector(
                  onTap: () => setState(() {
                    _category = name;
                    _categoryExpanded = false;
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 68,
                    height: 58,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primaryContainerColor(context)
                          : AppColors.surfaceSecondary(context),
                      borderRadius: AppRadius.inputRadius,
                      border: Border.all(
                        color: isSelected
                            ? primaryAccent
                            : AppColors.divider(context),
                        width: isSelected ? 1.4 : AppDimensions.borderWidth,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          icon,
                          size: 18,
                          color: isSelected
                              ? primaryAccent
                              : AppTheme.textSecondaryColor(context),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.micro.copyWith(
                            color: isSelected
                                ? primaryAccent
                                : AppTheme.textPrimaryColor(context),
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildXpStepper() {
    final primaryAccent = AppTheme.primaryAccentColor(context);
    final canDecrease = _points > 5;
    final canIncrease = _points < 500;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary(context),
        borderRadius: AppRadius.pillRadius,
        border: Border.all(
          color: AppColors.primaryBorderColor(context),
          width: AppDimensions.borderWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildStepperButton(
            icon: Icons.remove_rounded,
            enabled: canDecrease,
            onTap: canDecrease
                ? () => setState(() => _points = (_points - 5).clamp(5, 500))
                : null,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Text(
              '$_points XP',
              style: AppTextStyles.label.copyWith(
                color: AppTheme.headingTextColor(context),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          _buildStepperButton(
            icon: Icons.add_rounded,
            enabled: canIncrease,
            color: primaryAccent,
            onTap: canIncrease
                ? () => setState(() => _points = (_points + 5).clamp(5, 500))
                : null,
          ),
        ],
      ),
    );
  }

  Widget _buildStepperButton({
    required IconData icon,
    required bool enabled,
    Color? color,
    VoidCallback? onTap,
  }) {
    return Material(
      color: AppColors.primaryContainerColor(context),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 26,
          height: 26,
          child: Icon(
            icon,
            size: 16,
            color: enabled
                ? (color ?? AppTheme.primaryAccentColor(context))
                : AppTheme.textMutedColor(context),
          ),
        ),
      ),
    );
  }

  Widget _buildScheduleAndSettingsCard() {
    final primaryAccent = AppTheme.primaryAccentColor(context);
    final divider = Divider(
      height: 1,
      indent: 28,
      thickness: AppDimensions.borderWidth,
      color: AppColors.divider(context),
    );

    final repeatSummary = _repeatDays.toSet().length == 7
        ? 'Every day'
        : _repeatDays.map((d) => _dayLabels[d - 1]).join(', ');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: AppComponents.cardDecoration(context),
      child: Column(
        children: [
          // Repeat Days
          InkWell(
            onTap: () =>
                setState(() => _repeatDaysExpanded = !_repeatDaysExpanded),
            borderRadius: AppRadius.inputRadius,
            child: SizedBox(
              height: AppDimensions.settingRowHeight,
              child: Row(
                children: [
                  Icon(
                    Icons.repeat_rounded,
                    size: AppDimensions.iconSm,
                    color: AppTheme.textSecondaryColor(context),
                  ),
                  const HGapSm(),
                  Expanded(
                    child: Text(
                      'Repeat Days',
                      style: AppTextStyles.label.copyWith(
                        color: AppTheme.textPrimaryColor(context),
                      ),
                    ),
                  ),
                  Text(
                    repeatSummary,
                    style: AppTextStyles.label.copyWith(
                      color: AppTheme.headingTextColor(context),
                    ),
                  ),
                  const HGapXs(),
                  Icon(
                    _repeatDaysExpanded
                        ? Icons.keyboard_arrow_down_rounded
                        : Icons.chevron_right_rounded,
                    size: 18,
                    color: AppTheme.textMutedColor(context),
                  ),
                ],
              ),
            ),
          ),
          if (_repeatDaysExpanded) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _buildRepeatDaysRow(),
            ),
          ],
          divider,
          // Start Date
          _buildScheduleRow(
            icon: Icons.calendar_today_rounded,
            label: 'Start Date',
            value: _startDate != null
                ? DateFormat('MMM d, yyyy').format(_startDate!)
                : 'Not set',
            onTap: () => _pickDate(isStart: true),
            onClear: _startDate != null
                ? () => setState(() => _startDate = null)
                : null,
          ),
          divider,
          // End Date
          _buildScheduleRow(
            icon: Icons.event_rounded,
            label: 'End Date',
            value: _endDate != null
                ? DateFormat('MMM d, yyyy').format(_endDate!)
                : 'Ongoing',
            onTap: () => _pickDate(isStart: false),
            onClear: _endDate != null
                ? () => setState(() => _endDate = null)
                : null,
          ),
          divider,
          // Reminder Enabled
          SizedBox(
            height: AppDimensions.settingRowHeight,
            child: Row(
              children: [
                Icon(
                  Icons.notifications_active_rounded,
                  size: AppDimensions.iconSm,
                  color: AppTheme.textSecondaryColor(context),
                ),
                const HGapSm(),
                Expanded(
                  child: Text(
                    'Reminder Enabled',
                    style: AppTextStyles.label.copyWith(
                      color: AppTheme.textPrimaryColor(context),
                    ),
                  ),
                ),
                SizedBox(
                  height: 24,
                  child: Transform.scale(
                    scale: 0.74,
                    alignment: Alignment.centerRight,
                    child: Switch.adaptive(
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      value: _reminderEnabled,
                      activeTrackColor: primaryAccent,
                      activeThumbColor: Theme.of(context).colorScheme.onPrimary,
                      inactiveThumbColor:
                          AppTheme.switchInactiveThumbColor(context),
                      inactiveTrackColor:
                          AppTheme.switchInactiveTrackColor(context),
                      onChanged: (val) async {
                        if (val) {
                          final allowed = await ensureNotificationPermissionForEnable(
                            context,
                            reason:
                                'Activity reminder permission is disabled. Open system settings and allow notifications for LOG before enabling this reminder.',
                          );
                          if (!allowed || !mounted) return;
                        }
                        setState(() => _reminderEnabled = val);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_trackingType != 'multiple') ...[
            divider,
            _buildScheduleRow(
              icon: Icons.access_time_rounded,
              label: 'Reminder Time',
              value: _scheduledTime != null
                  ? _formatTimeForDisplay(_scheduledTime!)
                  : 'Select time',
              enabled: _reminderEnabled,
              onTap: _pickTime,
              onClear: _scheduledTime != null
                  ? () => setState(() => _scheduledTime = null)
                  : null,
            ),
          ],
          divider,
          _buildWeightDropdownRow(),
          divider,
          SizedBox(
            height: AppDimensions.settingRowHeight,
            child: Row(
              children: [
                Icon(
                  Icons.stars_rounded,
                  size: AppDimensions.iconSm,
                  color: AppTheme.textSecondaryColor(context),
                ),
                const HGapSm(),
                Expanded(
                  child: Text(
                    'Base Reward (XP)',
                    style: AppTextStyles.label.copyWith(
                      color: AppTheme.textPrimaryColor(context),
                    ),
                  ),
                ),
                _buildXpStepper(),
              ],
            ),
          ),
          divider,
          _buildDurationSliderRow(),
        ],
      ),
    );
  }

  Widget _buildWeightDropdownRow() {
    final options = <(double, String, Color)>[
      (1.0, 'Low', AppTheme.successColor),
      (2.0, 'Medium', AppTheme.warningColor),
      (3.0, 'High', AppTheme.errorColor),
    ];

    return SizedBox(
      height: AppDimensions.settingRowHeight,
      child: Row(
        children: [
          Icon(
            Icons.flag_rounded,
            size: AppDimensions.iconSm,
            color: AppTheme.textSecondaryColor(context),
          ),
          const HGapSm(),
          Expanded(
            child: Text(
              'Weight / Priority',
              style: AppTextStyles.label.copyWith(
                color: AppTheme.textPrimaryColor(context),
              ),
            ),
          ),
          DropdownButtonHideUnderline(
            child: DropdownButton<double>(
              value: _weight,
              isDense: true,
              borderRadius: AppRadius.cardRadius,
              dropdownColor: AppColors.surface(context),
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: AppTheme.textMutedColor(context),
              ),
              items: options.map((opt) {
                return DropdownMenuItem<double>(
                  value: opt.$1,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: opt.$3,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        opt.$2,
                        style: AppTextStyles.label.copyWith(
                          color: AppTheme.headingTextColor(context),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _weight = val);
                  setState(() {
                    _weight = val;
                    if (val >= 3.0) {
                      _points = 50;
                    } else if (val >= 2.0) {
                      _points = 25;
                    } else {
                      _points = 10;
                    }
                  });
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDurationSliderRow() {
    final primaryAccent = AppTheme.primaryAccentColor(context);
    final minutes = (_defaultDurationMinutes ?? 0).clamp(0, 180);
    final h = minutes ~/ 60;
    final m = minutes % 60;
    final formatted = minutes == 0
        ? 'Off'
        : (h == 0 ? '${m}m' : (m == 0 ? '${h}h' : '${h}h ${m}m'));

    return Column(
      children: [
        InkWell(
          onTap: () => setState(() => _durationExpanded = !_durationExpanded),
          borderRadius: AppRadius.inputRadius,
          child: SizedBox(
            height: AppDimensions.settingRowHeight,
            child: Row(
              children: [
                Icon(
                  Icons.schedule_rounded,
                  size: AppDimensions.iconSm,
                  color: AppTheme.textSecondaryColor(context),
                ),
                const HGapSm(),
                Expanded(
                  child: Text(
                    'Default Log Duration',
                    style: AppTextStyles.label.copyWith(
                      color: AppTheme.textPrimaryColor(context),
                    ),
                  ),
                ),
                Text(
                  formatted,
                  style: AppTextStyles.label.copyWith(
                    color: minutes > 0
                        ? primaryAccent
                        : AppTheme.headingTextColor(context),
                    fontWeight:
                        minutes > 0 ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
                const HGapXs(),
                Icon(
                  _durationExpanded
                      ? Icons.keyboard_arrow_down_rounded
                      : Icons.chevron_right_rounded,
                  size: 18,
                  color: AppTheme.textMutedColor(context),
                ),
              ],
            ),
          ),
        ),
        if (_durationExpanded)
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3.5,
              thumbShape:
                  const RoundSliderThumbShape(enabledThumbRadius: 6.5),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
              tickMarkShape:
                  const RoundSliderTickMarkShape(tickMarkRadius: 2.2),
              activeTickMarkColor:
                  Theme.of(context).colorScheme.onPrimary.withValues(alpha: 0.85),
              inactiveTickMarkColor: primaryAccent.withValues(alpha: 0.35),
              activeTrackColor: primaryAccent,
              inactiveTrackColor: AppColors.divider(context),
              thumbColor: primaryAccent,
              overlayColor: primaryAccent.withValues(alpha: 0.14),
            ),
            child: Slider(
              value: minutes.toDouble(),
              min: 0,
              max: 180,
              divisions: 12,
              onChanged: (val) {
                final snapped = val.round();
                setState(() {
                  _defaultDurationMinutes = snapped == 0 ? null : snapped;
                });
              },
            ),
          ),
      ],
    );
  }

  Widget _buildScheduleRow({
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onTap,
    VoidCallback? onClear,
    bool enabled = true,
  }) {
    final disabledColor = AppTheme.textMutedColor(context);
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: AppRadius.inputRadius,
      child: SizedBox(
        height: AppDimensions.settingRowHeight,
        child: Row(
          children: [
            Icon(
              icon,
              size: AppDimensions.iconSm,
              color: enabled
                  ? AppTheme.textSecondaryColor(context)
                  : disabledColor,
            ),
            const HGapSm(),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.label.copyWith(
                  color: enabled
                      ? AppTheme.textPrimaryColor(context)
                      : disabledColor,
                ),
              ),
            ),
            Text(
              value,
              style: AppTextStyles.label.copyWith(
                color: enabled
                    ? AppTheme.headingTextColor(context)
                    : disabledColor,
              ),
            ),
            if (enabled && onClear != null) ...[
              const HGapXs(),
              GestureDetector(
                onTap: onClear,
                child: Icon(
                  Icons.close_rounded,
                  size: 15,
                  color: disabledColor,
                ),
              ),
            ] else ...[
              const HGapXs(),
              Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: disabledColor,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label, {IconData? icon}) {
    return AppComponents.sectionHeader(
      context,
      title: label,
      icon: icon,
    );
  }

  Widget _buildTypeChip(String label, String value, IconData icon) {
    final isSelected = _trackingType == value;
    final primaryAccent = AppTheme.primaryAccentColor(context);
    return Tooltip(
      message: label,
      child: GestureDetector(
        onTap: () => setState(() {
          _trackingType = value;
          if (_trackingType == 'multiple') {
            _scheduledTime = null;
          } else if (_reminderEnabled && _scheduledTime == null) {
            _scheduledTime = const TimeOfDay(hour: 8, minute: 0);
          }
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primaryContainerColor(context)
                : AppColors.surface(context),
            borderRadius: AppRadius.pillRadius,
            border: Border.all(
              color: isSelected ? primaryAccent : AppColors.divider(context),
              width: isSelected ? 1.2 : AppDimensions.borderWidth,
            ),
          ),
          child: Icon(
            icon,
            size: 18,
            color: isSelected
                ? primaryAccent
                : AppTheme.textSecondaryColor(context),
          ),
        ),
      ),
    );
  }

  void _handleDragStart(Offset localPosition, double rowWidth) {
    final colWidth = rowWidth / 7;
    final index = (localPosition.dx / colWidth).floor().clamp(0, 6);
    final dayValue = _dayValues[index];
    final isSelected = _repeatDays.contains(dayValue);

    _draggedIndices.clear();
    _draggedIndices.add(index);
    _dragSelectMode = !isSelected;

    setState(() {
      if (_dragSelectMode) {
        if (!_repeatDays.contains(dayValue)) {
          _repeatDays.add(dayValue);
          _repeatDays.sort();
        }
      } else {
        if (_repeatDays.length > 1) {
          _repeatDays.remove(dayValue);
        }
      }
    });
  }

  void _handleDragUpdate(Offset localPosition, double rowWidth) {
    final colWidth = rowWidth / 7;
    final index = (localPosition.dx / colWidth).floor().clamp(0, 6);
    if (!_draggedIndices.contains(index)) {
      _draggedIndices.add(index);
      final dayValue = _dayValues[index];
      setState(() {
        if (_dragSelectMode) {
          if (!_repeatDays.contains(dayValue)) {
            _repeatDays.add(dayValue);
            _repeatDays.sort();
          }
        } else {
          if (_repeatDays.length > 1) {
            _repeatDays.remove(dayValue);
          }
        }
      });
    }
  }

  Widget _buildRepeatDaysRow() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final rowWidth = constraints.maxWidth;
        return Listener(
          onPointerDown: (event) => _handleDragStart(event.localPosition, rowWidth),
          onPointerMove: (event) => _handleDragUpdate(event.localPosition, rowWidth),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (index) {
              final dayValue = _dayValues[index];
              final isSelected = _repeatDays.contains(dayValue);
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? AppColors.primaryContainerColor(context)
                      : AppColors.surface(context),
                  border: Border.all(
                    color: isSelected
                        ? AppTheme.primaryAccentColor(context)
                        : AppColors.divider(context),
                    width: isSelected ? 1.5 : AppDimensions.borderWidth,
                  ),
                ),
                child: Center(
                  child: Text(
                    _dayLabels[index],
                    style: AppTextStyles.label.copyWith(
                      color: isSelected
                          ? AppTheme.primaryAccentColor(context)
                          : AppTheme.textSecondaryColor(context),
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              );
            }),
          ),
        );
      },
    );
  }

  void _addSubTask() {
    final text = _subTaskInputController.text.trim();
    if (text.isEmpty) return;
    final taskWithSchedule = _subTaskTime != null
        ? '$text|${_formatTimeOfDay(_subTaskTime)}'
        : text;
    final nameExists = _subTasks
        .any((t) => t.split('|').first.toLowerCase() == text.toLowerCase());
    if (nameExists) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Task "$text" already exists.'),
          backgroundColor: AppTheme.warningColor,
        ),
      );
      return;
    }
    setState(() {
      _subTasks.add(taskWithSchedule);
      _subTaskTime = null;
      _showAddTaskInput = false;
    });
    _subTaskInputController.clear();
  }

  Future<void> _pickSubTaskTime() async {
    final picked = await _showThemedTimePicker(_subTaskTime ?? const TimeOfDay(hour: 8, minute: 0));
    if (picked != null) {
      setState(() => _subTaskTime = picked);
    }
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

  Widget _buildSubTaskTemplatesField() {
    final primaryAccent = AppTheme.primaryAccentColor(context);
    final dividerColor = AppColors.divider(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppComponents.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_subTasks.isNotEmpty) ...[
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              padding: EdgeInsets.zero,
              itemCount: _subTasks.length,
              onReorder: (oldIndex, newIndex) {
                setState(() {
                  if (newIndex > oldIndex) newIndex -= 1;
                  final item = _subTasks.removeAt(oldIndex);
                  _subTasks.insert(newIndex, item);
                });
              },
              itemBuilder: (context, index) {
                final parts = _subTasks[index].split('|');
                final subTaskName = parts.first;
                final subTaskTimeStr = parts.length > 1 ? parts[1] : null;
                final isLast = index == _subTasks.length - 1;
                return Column(
                  key: ValueKey(subTaskName),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                      child: Row(
                        children: [
                          ReorderableDragStartListener(
                            index: index,
                            child: Padding(
                              padding: const EdgeInsets.only(right: AppSpacing.sm),
                              child: Icon(
                                Icons.drag_indicator_rounded,
                                size: 18,
                                color: AppTheme.textMutedColor(context),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              subTaskName,
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppTheme.headingTextColor(context),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (subTaskTimeStr != null) ...[
                            const HGapSm(),
                            AppComponents.compactPillBadge(
                              label: _formatTimeString(subTaskTimeStr),
                              backgroundColor:
                                  AppColors.primaryContainerColor(context),
                              foregroundColor: primaryAccent,
                              icon: Icons.notifications_active_rounded,
                            ),
                          ],
                          const HGapSm(),
                          GestureDetector(
                            onTap: () =>
                                setState(() => _subTasks.removeAt(index)),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: AppTheme.textSecondaryColor(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isLast)
                      Divider(
                        color: dividerColor,
                        height: 1,
                        indent: 26,
                        thickness: AppDimensions.borderWidth,
                      ),
                  ],
                );
              },
            ),
            const VGapSm(),
          ],
          if (_showAddTaskInput) ...[
            Row(
              children: [
                Expanded(
                  child: AppComponents.textField(
                    context,
                    controller: _subTaskInputController,
                    autofocus: true,
                    hintText: 'Add task...',
                    onSubmitted: (_) => _addSubTask(),
                  ),
                ),
                const HGapSm(),
                GestureDetector(
                  onTap: _pickSubTaskTime,
                  child: Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _subTaskTime != null
                          ? AppColors.primaryContainerColor(context)
                          : AppColors.surfaceSecondary(context),
                      borderRadius: AppRadius.inputRadius,
                      border: Border.all(
                        color: _subTaskTime != null
                            ? primaryAccent
                            : AppColors.primaryBorderColor(context),
                        width: AppDimensions.borderWidth,
                      ),
                    ),
                    child: Icon(
                      Icons.notifications_active_rounded,
                      color: _subTaskTime != null
                          ? primaryAccent
                          : AppTheme.textSecondaryColor(context),
                      size: 18,
                    ),
                  ),
                ),
                const HGapXs(),
                GestureDetector(
                  onTap: _addSubTask,
                  child: Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: primaryAccent,
                      borderRadius: AppRadius.inputRadius,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      color: Theme.of(context).colorScheme.onPrimary,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
            if (_subTaskTime != null) ...[
              const VGapXs(),
              Align(
                alignment: Alignment.centerLeft,
                child: AppComponents.compactPillBadge(
                  label: _formatTimeForDisplay(_subTaskTime!),
                  backgroundColor: AppColors.primaryContainerColor(context),
                  foregroundColor: primaryAccent,
                  icon: Icons.notifications_active_rounded,
                ),
              ),
            ],
            const VGapSm(),
          ],
          Material(
            color: AppColors.primaryContainerColor(context),
            borderRadius: AppRadius.inputRadius,
            child: InkWell(
              borderRadius: AppRadius.inputRadius,
              onTap: () {
                setState(() {
                  if (_showAddTaskInput) {
                    _subTaskInputController.clear();
                    _subTaskTime = null;
                  }
                  _showAddTaskInput = !_showAddTaskInput;
                });
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _showAddTaskInput
                          ? Icons.close_rounded
                          : Icons.add_rounded,
                      size: 18,
                      color: primaryAccent,
                    ),
                    const HGapXs(),
                    Text(
                      _showAddTaskInput ? 'Cancel' : 'Add Task',
                      style: AppTextStyles.label.copyWith(
                        color: primaryAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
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
