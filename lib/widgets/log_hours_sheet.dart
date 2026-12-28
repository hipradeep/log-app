import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../models/hour_log_entry.dart';
import '../screens/manage_labels_screen.dart';
import '../services/cache_service.dart';
import '../services/hour_log_service.dart';
import '../services/service_locator.dart';
import '../core/theme/app_theme.dart';
import 'app_spacers.dart';
import 'app_toast.dart';
import 'sheet_header.dart';
import 'wheel_time_picker_sheet.dart';

/// Modal sheet used to create or edit a manual / app usage [HourLogEntry].
///
/// Styled after [AddTransactionSheet]: a draggable sheet with a close header,
/// title inputs, choice chips and shared action buttons.
class LogHoursSheet extends StatefulWidget {
  final HourLogEntry? entry;
  final DateTime? initialStartTime;
  final DateTime? initialEndTime;
  final String? initialLabel;
  final String? initialSource;
  final String? initialActivityId;
  final bool defaultCustom;

  const LogHoursSheet({
    super.key,
    this.entry,
    this.initialStartTime,
    this.initialEndTime,
    this.initialLabel,
    this.initialSource,
    this.initialActivityId,
    this.defaultCustom = false,
  });

  @override
  State<LogHoursSheet> createState() => _LogHoursSheetState();
}

class _LogHoursSheetState extends State<LogHoursSheet> {
  static final DateFormat _timeFormat = DateFormat('h:mm a');

  final DraggableScrollableController _sheetController =
      DraggableScrollableController();

  late String _source;
  late DateTime _startTime;
  late DateTime _endTime;
  late final TextEditingController _labelController;
  Map<String, int> _labelCounts = const {};
  List<HourLogLabelConfig> _managedLabels = const [];
  bool _showCustomInput = false;
  bool _saving = false;
  bool _deleting = false;

  bool get _isEditing => widget.entry != null;

  Duration get _duration => _endTime.difference(_startTime);

  bool get _isAppUsage => _source == HourLogSource.appUsage;

  static const List<({String label, IconData icon, Color color})> _appUsagePresets = [
    (label: 'Scroll', icon: Icons.swipe_rounded, color: Color(0xFFF59E0B)),
    (label: 'YouTube', icon: Icons.play_circle_outline_rounded, color: Color(0xFFEF4444)),
    (label: 'Instagram', icon: Icons.photo_camera_outlined, color: Color(0xFFEC4899)),
    (label: 'Work', icon: Icons.work_outline_rounded, color: Color(0xFF14B8A6)),
    (label: 'Reading', icon: Icons.auto_stories_rounded, color: Color(0xFFA855F7)),
  ];

  List<({String label, IconData icon, String? iconName, Color color})> get _labelPresets {
    final List<({String label, IconData icon, String? iconName, Color color})> base;
    if (_isAppUsage) {
      base = _appUsagePresets
          .map((e) => (label: e.label, icon: e.icon, iconName: null, color: e.color))
          .toList();
    } else if (_managedLabels.isNotEmpty) {
      base = _managedLabels
          .map(
            (e) => (
              label: e.label,
              icon: HourLogLabelConfig.iconForName(e.iconName),
              iconName: e.iconName,
              color: Color(e.colorValue),
            ),
          )
          .toList();
    } else {
      base = HourLogLabelConfig.defaults
          .map(
            (e) => (
              label: e.label,
              icon: HourLogLabelConfig.iconForName(e.iconName),
              iconName: e.iconName,
              color: Color(e.colorValue),
            ),
          )
          .toList();
    }
    final items = List<({String label, IconData icon, String? iconName, Color color})>.from(base);
    if (_isAppUsage) {
      final knownLower = {for (final item in items) item.label.toLowerCase()};
      for (final entry in _labelCounts.entries) {
        if (entry.value > 0 && !knownLower.contains(entry.key.toLowerCase())) {
          items.add((
            label: entry.key,
            icon: Icons.smartphone_rounded,
            iconName: null,
            color: AppTheme.primaryColor,
          ));
          knownLower.add(entry.key.toLowerCase());
        }
      }
    }

    int countFor(String label) {
      final lower = label.toLowerCase();
      for (final entry in _labelCounts.entries) {
        if (entry.key.toLowerCase() == lower) return entry.value;
      }
      return 0;
    }

    items.sort((a, b) => countFor(b.label).compareTo(countFor(a.label)));
    return items;
  }

  @override
  void initState() {
    super.initState();
    _loadLabelCounts();
    final entry = widget.entry;
    final now = DateTime.now();
    _endTime = entry?.endTime ?? widget.initialEndTime ?? now;
    _startTime = entry?.startTime ??
        widget.initialStartTime ??
        _endTime.subtract(const Duration(minutes: 15));
    if (!_endTime.isAfter(_startTime)) {
      _startTime = _endTime.subtract(const Duration(minutes: 15));
    }
    final effectiveSource = entry?.source ?? widget.initialSource;
    _source = effectiveSource == HourLogSource.appUsage
        ? HourLogSource.appUsage
        : HourLogSource.manual;
    final initialText = entry == null
        ? (widget.initialLabel ??
            (widget.defaultCustom ? '' : _labelPresets.first.label))
        : (entry.appName ?? entry.label);
    _labelController = TextEditingController(text: initialText);
    if (widget.defaultCustom && entry == null && widget.initialLabel == null) {
      _showCustomInput = true;
    } else if (initialText.trim().isNotEmpty) {
      final matchesPreset = _labelPresets.any(
        (p) => p.label.toLowerCase() == initialText.trim().toLowerCase(),
      );
      _showCustomInput = !matchesPreset;
    }
  }

  Future<void> _loadLabelCounts() async {
    final counts = await CacheService().getHourLabelCounts();
    final rawLabels = await CacheService().getHourLogLabels();
    final managed = rawLabels
        .map(HourLogLabelConfig.fromMap)
        .where((l) => l.label.isNotEmpty)
        .toList();
    if (!mounted) return;
    setState(() {
      _labelCounts = counts;
      _managedLabels = managed;
    });
  }

  @override
  void dispose() {
    _labelController.dispose();
    _sheetController.dispose();
    super.dispose();
  }

  void _applyPreset(int minutes) {
    setState(() {
      _startTime = _endTime.subtract(Duration(minutes: minutes));
    });
  }

  Future<void> _pickStart() async {
    final pickedTime = await WheelTimePickerSheet.show(
      context,
      initialTime: TimeOfDay.fromDateTime(_startTime),
      title: 'Start Time',
    );
    if (pickedTime == null || !mounted) return;
    final updated = DateTime(
      _startTime.year,
      _startTime.month,
      _startTime.day,
      pickedTime.hour,
      pickedTime.minute,
    );
    if (!updated.isBefore(_endTime)) {
      _showWarning('Start time must be before end time');
      return;
    }
    setState(() => _startTime = updated);
  }

  Future<void> _pickEnd() async {
    final pickedTime = await WheelTimePickerSheet.show(
      context,
      initialTime: TimeOfDay.fromDateTime(_endTime),
      title: 'End Time',
    );
    if (pickedTime == null || !mounted) return;
    final updated = DateTime(
      _endTime.year,
      _endTime.month,
      _endTime.day,
      pickedTime.hour,
      pickedTime.minute,
    );
    if (!updated.isAfter(_startTime)) {
      _showWarning('End time must be after start time');
      return;
    }
    setState(() => _endTime = updated);
  }

  Future<void> _save() async {
    final entry = widget.entry;
    if (entry != null && entry.isReadOnly) {
      _showWarning('Focus sessions are managed by the focus timer');
      return;
    }
    final label = _labelController.text.trim();
    if (label.isEmpty) {
      _showWarning('Add a label or app name');
      return;
    }
    if (!_endTime.isAfter(_startTime)) {
      _showWarning('End time must be after start time');
      return;
    }

    setState(() => _saving = true);
    final service = getIt<HourLogService>();
    final updated = HourLogEntry(
      id: entry?.id ?? '',
      label: label,
      source: _source,
      appName: _isAppUsage ? label : null,
      activityId: entry?.activityId ?? widget.initialActivityId,
      startTime: _startTime,
      endTime: _endTime,
    );

    try {
      if (entry == null) {
        await service.addHourLog(updated);
      } else {
        await service.updateHourLog(updated);
      }
      await CacheService().incrementHourLabelCount(label);
      if (!mounted) return;
      AppToast.show(
        context: context,
        message: _isEditing ? 'Hours updated' : 'Hours logged',
        backgroundColor: AppTheme.successColor,
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppToast.show(
        context: context,
        message: 'Failed to save hours: $e',
        backgroundColor: AppTheme.errorColor,
      );
    }
  }

  Future<void> _confirmDelete() async {
    final entry = widget.entry;
    if (entry == null || entry.id.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.surface(dialogContext),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Delete Entry',
          style: AppTheme.headingSmall.copyWith(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Remove this hour log permanently?',
          style: AppTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Cancel',
              style: TextStyle(color: AppTheme.textSecondaryColor(dialogContext)),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Delete',
              style: TextStyle(color: AppTheme.errorColor),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      await getIt<HourLogService>().deleteHourLog(entry.id);
      if (!mounted) return;
      AppToast.show(
        context: context,
        message: 'Hour log deleted',
        backgroundColor: AppTheme.successColor,
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _deleting = false);
      AppToast.show(
        context: context,
        message: 'Failed to delete: $e',
        backgroundColor: AppTheme.errorColor,
      );
    }
  }

  void _showWarning(String message) {
    AppToast.show(
      context: context,
      message: message,
      backgroundColor: AppTheme.warningColor,
    );
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes < 0 ? 0 : d.inMinutes;
    final hours = minutes ~/ 60;
    final rem = minutes % 60;
    if (hours == 0) return '${rem}m';
    return '${hours}h ${rem.toString().padLeft(2, '0')}m';
  }

  Widget _buildHeader() {
    return SheetHeader(
      title: _isEditing ? 'Edit Hours' : 'Log Hours',
      subtitle: 'Track time across activities or focus.',
      padding: EdgeInsets.zero,
      leading: Icon(
        Icons.schedule_rounded,
        color: AppColors.primaryAccentColor(context),
        size: 28,
      ),
    );
  }

  Widget _buildSectionTitle(
    String text, {
    required IconData icon,
    Widget? trailing,
  }) {
    return AppComponents.sectionHeader(
      context,
      title: text,
      icon: icon,
      trailing: trailing,
    );
  }

  Widget _buildLabelInput() {
    return AppComponents.textField(
      context,
      controller: _labelController,
      hintText: _isAppUsage ? 'e.g. YouTube' : 'e.g. Study',
      keyboardType: TextInputType.multiline,
      textInputAction: TextInputAction.newline,
      minLines: 2,
      maxLines: 4,
      prefixIcon: Icon(
        _isAppUsage ? Icons.smartphone_rounded : Icons.edit_note_rounded,
        color: AppColors.primaryAccentColor(context),
        size: AppDimensions.iconSm,
      ),
    );
  }

  double _measureBeveledChipWidth(String label, TextDirection textDirection) {
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: AppTheme.bodyMedium.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      maxLines: 1,
      textDirection: textDirection,
    )..layout();
    return 46 + painter.width;
  }

  List<int> _computeTwoRowLabelIndices(
    double maxWidth,
    TextDirection textDirection,
    List<({String label, IconData icon, String? iconName, Color color})> presets,
    String currentLower,
  ) {
    const spacing = 8.0;
    final customWidth = _measureBeveledChipWidth('Custom', textDirection);
    final moreWidth = _measureBeveledChipWidth('more', textDirection);
    final manageWidth = _measureBeveledChipWidth('Manage', textDirection);

    // Check if Custom + all presets + Manage fit within 2 rows.
    int row = 1;
    double used = customWidth;
    bool allFit = true;
    for (int i = 0; i < presets.length; i++) {
      final w = _measureBeveledChipWidth(presets[i].label, textDirection);
      final needed = spacing + w;
      if (used + needed <= maxWidth) {
        used += needed;
      } else if (row == 1) {
        row = 2;
        used = w;
      } else {
        allFit = false;
        break;
      }
    }
    if (allFit) {
      if (row == 1) {
        if (used + spacing + manageWidth <= maxWidth ||
            manageWidth <= maxWidth) {
          return List<int>.generate(presets.length, (i) => i);
        }
      } else if (used + spacing + manageWidth <= maxWidth) {
        return List<int>.generate(presets.length, (i) => i);
      }
    }

    // Reserve space for 'more' at the end of row 2.
    row = 1;
    used = customWidth;
    final visible = <int>[];
    for (int i = 0; i < presets.length; i++) {
      final w = _measureBeveledChipWidth(presets[i].label, textDirection);
      final needed = spacing + w;
      if (row == 1) {
        if (used + needed <= maxWidth) {
          used += needed;
          visible.add(i);
        } else {
          row = 2;
          if (w + spacing + moreWidth <= maxWidth) {
            used = w;
            visible.add(i);
          } else {
            break;
          }
        }
      } else {
        if (used + needed + spacing + moreWidth <= maxWidth) {
          used += needed;
          visible.add(i);
        } else {
          break;
        }
      }
    }

    final selIndex =
        presets.indexWhere((p) => p.label.toLowerCase() == currentLower);
    if (selIndex >= 0 && !visible.contains(selIndex) && visible.isNotEmpty) {
      visible[visible.length - 1] = selIndex;
    }
    return visible;
  }

  Widget _buildBeveledLabelChip(
    BuildContext context, {
    required String label,
    required Widget leading,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final primaryAccent = AppColors.primaryAccentColor(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryContainerColor(context)
              : AppColors.surfaceSecondary(context),
          borderRadius: AppRadius.inputRadius,
          border: Border.all(
            color: isSelected
                ? primaryAccent
                : AppColors.primaryBorderColor(context),
            width: AppDimensions.borderWidth,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            leading,
            const HGapXs(),
            Text(
              label,
              style: AppTextStyles.label.copyWith(
                color: isSelected
                    ? AppColors.headingTextColor(context)
                    : AppColors.textSecondaryColor(context),
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openManageLabels() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ManageLabelsScreen(initialTab: 0),
      ),
    );
    await _loadLabelCounts();
  }

  Future<void> _openAllLabelsSheet(
    List<({String label, IconData icon, String? iconName, Color color})> presets,
    String currentLower,
  ) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        minChildSize: 0.35,
        maxChildSize: 0.85,
        expand: false,
        builder: (sheetContext, scrollController) {
          final borderColor = AppTheme.borderColor(sheetContext);
          return Container(
            decoration: BoxDecoration(
              color: AppTheme.surface(sheetContext),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border.all(color: borderColor),
            ),
            child: SingleChildScrollView(
              controller: scrollController,
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                MediaQuery.paddingOf(sheetContext).bottom + 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: borderColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const VGapMd(),
                  Center(
                    child: Text(
                      'Select Label',
                      style: AppTheme.headingSmall
                          .copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  const VGapLg(),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ...presets.map((item) {
                        final isSelected =
                            !_showCustomInput && currentLower == item.label.toLowerCase();
                        final leading = item.iconName != null &&
                                HourLogLabelConfig.isEmoji(item.iconName!)
                            ? HourLogLabelConfig.buildSymbol(
                                item.iconName!,
                                size: 15,
                              )
                            : Icon(
                                item.icon,
                                size: 16,
                                color: isSelected
                                    ? item.color
                                    : item.color.withValues(alpha: 0.75),
                              );
                        return _buildBeveledLabelChip(
                          sheetContext,
                          label: item.label,
                          leading: leading,
                          color: item.color,
                          isSelected: isSelected,
                          onTap: () => Navigator.pop(sheetContext, item.label),
                        );
                      }),
                      _buildBeveledLabelChip(
                        sheetContext,
                        label: 'Manage',
                        leading: Icon(
                          Icons.tune_rounded,
                          size: 16,
                          color: AppTheme.textSecondaryColor(sheetContext),
                        ),
                        color: AppTheme.textSecondaryColor(sheetContext),
                        isSelected: false,
                        onTap: () async {
                          Navigator.pop(sheetContext);
                          await _openManageLabels();
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (picked != null && mounted) {
      if (_showCustomInput) {
        setState(() => _showCustomInput = false);
      }
      _labelController.text = picked;
      _labelController.selection = TextSelection.fromPosition(
        TextPosition(offset: picked.length),
      );
    }
  }

  Widget _buildSuggestionChips() {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _labelController,
      builder: (context, value, _) {
        final current = value.text.trim().toLowerCase();
        final presets = _labelPresets;
        return LayoutBuilder(
          builder: (context, constraints) {
            final visibleIndices = _computeTwoRowLabelIndices(
              constraints.maxWidth,
              Directionality.of(context),
              presets,
              current,
            );
            final showMore = visibleIndices.length < presets.length;

            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildBeveledLabelChip(
                  context,
                  label: 'Custom',
                  leading: Icon(
                    Icons.add_rounded,
                    size: 16,
                    color: _showCustomInput
                        ? AppTheme.primaryColor
                        : AppTheme.textSecondaryColor(context),
                  ),
                  color: AppTheme.primaryColor,
                  isSelected: _showCustomInput,
                  onTap: () =>
                      setState(() => _showCustomInput = !_showCustomInput),
                ),
                ...visibleIndices.map((index) {
                  final item = presets[index];
                  final isSelected =
                      !_showCustomInput && current == item.label.toLowerCase();
                  final leading = item.iconName != null &&
                          HourLogLabelConfig.isEmoji(item.iconName!)
                      ? HourLogLabelConfig.buildSymbol(
                          item.iconName!,
                          size: 15,
                        )
                      : Icon(
                          item.icon,
                          size: 16,
                          color: isSelected
                              ? item.color
                              : item.color.withValues(alpha: 0.75),
                        );
                  return _buildBeveledLabelChip(
                    context,
                    label: item.label,
                    leading: leading,
                    color: item.color,
                    isSelected: isSelected,
                    onTap: () {
                      if (_showCustomInput) {
                        setState(() => _showCustomInput = false);
                      }
                      _labelController.text = item.label;
                      _labelController.selection = TextSelection.fromPosition(
                        TextPosition(offset: item.label.length),
                      );
                    },
                  );
                }),
                if (showMore)
                  _buildBeveledLabelChip(
                    context,
                    label: 'more',
                    leading: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: AppTheme.textSecondaryColor(context),
                    ),
                    color: AppTheme.textSecondaryColor(context),
                    isSelected: false,
                    onTap: () => _openAllLabelsSheet(presets, current),
                  )
                else
                  _buildBeveledLabelChip(
                    context,
                    label: 'Manage',
                    leading: Icon(
                      Icons.tune_rounded,
                      size: 16,
                      color: AppTheme.textSecondaryColor(context),
                    ),
                    color: AppTheme.textSecondaryColor(context),
                    isSelected: false,
                    onTap: _openManageLabels,
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildDurationPresets() {
    const quickPickMinutes = [5, 10, 15, 30, 60];
    final selectedMinutes = _duration.inMinutes;
    final primaryAccent = AppColors.primaryAccentColor(context);
    final borderColor = AppColors.primaryBorderColor(context);

    return Row(
      children: [
        for (int i = 0; i < quickPickMinutes.length; i++) ...[
          if (i > 0) const HGapSm(),
          Expanded(
            child: Builder(
              builder: (context) {
                final minutes = quickPickMinutes[i];
                final isSelected = selectedMinutes == minutes;
                final label = minutes < 60 ? '${minutes}m' : '${minutes ~/ 60}h';
                return GestureDetector(
                  onTap: () => _applyPreset(minutes),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? primaryAccent
                          : AppColors.surfaceSecondary(context),
                      borderRadius: AppRadius.pillRadius,
                      border: Border.all(
                        color: isSelected ? primaryAccent : borderColor,
                        width: AppDimensions.borderWidth,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isSelected) ...[
                          Icon(
                            Icons.check_circle_rounded,
                            size: 14,
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                          const HGapXs(),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.label.copyWith(
                              color: isSelected
                                  ? Theme.of(context).colorScheme.onPrimary
                                  : AppColors.textPrimaryColor(context),
                              fontWeight:
                                  isSelected ? FontWeight.w700 : FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTimeRange() {
    final primaryAccent = AppColors.primaryAccentColor(context);
    final borderColor = AppColors.primaryBorderColor(context);

    Widget buildTimeCard({
      required String label,
      required DateTime time,
      required VoidCallback onTap,
    }) {
      return Expanded(
        child: Material(
          color: AppColors.surfaceSecondary(context),
          borderRadius: AppRadius.inputRadius,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.inputRadius,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                borderRadius: AppRadius.inputRadius,
                border: Border.all(
                  color: borderColor,
                  width: AppDimensions.borderWidth,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondaryColor(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _timeFormat.format(time),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.headingTextColor(context),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.edit_rounded,
                        size: 13,
                        color: AppColors.textSecondaryColor(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget connectorDot() {
      return Container(
        width: 5,
        height: 5,
        decoration: BoxDecoration(
          color: primaryAccent,
          shape: BoxShape.circle,
        ),
      );
    }

    return Row(
      children: [
        buildTimeCard(
          label: 'Start',
          time: _startTime,
          onTap: _pickStart,
        ),
        const HGapXs(),
        connectorDot(),
        Container(
          width: 10,
          height: 1.5,
          color: primaryAccent.withValues(alpha: 0.6),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: primaryAccent,
            borderRadius: AppRadius.pillRadius,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.schedule_rounded,
                size: 13,
                color: Theme.of(context).colorScheme.onPrimary,
              ),
              const HGapXs(),
              Text(
                _formatDuration(_duration),
                style: AppTextStyles.label.copyWith(
                  color: Theme.of(context).colorScheme.onPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 10,
          height: 1.5,
          color: primaryAccent.withValues(alpha: 0.6),
        ),
        connectorDot(),
        const HGapXs(),
        buildTimeCard(
          label: 'End',
          time: _endTime,
          onTap: _pickEnd,
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    final brightness = Theme.of(context).brightness;
    final primaryBtn = SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: (_saving || _deleting) ? null : _save,
        style: AppComponents.primaryButtonStyle(brightness: brightness),
        icon: _saving
            ? SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              )
            : Icon(
                _isEditing ? Icons.check_rounded : Icons.play_arrow_rounded,
                size: 18,
              ),
        label: Text(_isEditing ? 'Save Changes' : 'Log Hours'),
      ),
    );

    if (!_isEditing) return primaryBtn;

    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            onPressed: (_saving || _deleting) ? null : _confirmDelete,
            style: AppComponents.secondaryButtonStyle(brightness: brightness),
            child: _deleting
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.errorColor,
                    ),
                  )
                : Text(
                    'Delete',
                    style: AppTextStyles.buttonLabel.copyWith(
                      color: AppColors.errorColor,
                    ),
                  ),
          ),
        ),
        const HGapMd(),
        Expanded(flex: 2, child: primaryBtn),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = AppColors.primaryBorderColor(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DraggableScrollableSheet(
        controller: _sheetController,
        initialChildSize: 0.78,
        minChildSize: 0.45,
        maxChildSize: 0.94,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: AppColors.surface(context),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.largeCard),
              ),
              border: Border.all(
                color: borderColor,
                width: AppDimensions.borderWidth,
              ),
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.largeCard),
              ),
              child: Column(
                children: [
                  const VGapSm(),
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: borderColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const VGapSm(),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        AppDimensions.screenHorizontalPadding,
                        AppSpacing.xs,
                        AppDimensions.screenHorizontalPadding,
                        MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
                      ),
                      children: [
                        _buildHeader(),
                        const VGapLg(),
                        _buildTimeRange(),
                        const VGapLg(),
                        _buildSectionTitle(
                          'Duration',
                          icon: Icons.bolt_rounded,
                          trailing: Text(
                            'Quick pick',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textSecondaryColor(context),
                            ),
                          ),
                        ),
                        const VGapSm(),
                        _buildDurationPresets(),
                        const VGapLg(),
                        _buildSectionTitle(
                          'What did you do?',
                          icon: Icons.track_changes_rounded,
                        ),
                        const VGapSm(),
                        _buildSuggestionChips(),
                        const VGapLg(),
                        _buildSectionTitle(
                          _isAppUsage ? 'App Name' : 'Activity',
                          icon: Icons.layers_rounded,
                        ),
                        const VGapSm(),
                        _buildLabelInput(),
                        const VGapXl(),
                        _buildActionButtons(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
