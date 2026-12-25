import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/activity.dart';
import '../models/check_in.dart';
import '../models/task.dart';
import '../core/theme/app_theme.dart';
import '../widgets/activity_streak_card.dart';
import '../widgets/app_spacers.dart';
import '../widgets/full_screen_page.dart';

class ActivityStreakHistoryScreen extends StatefulWidget {
  final Activity activity;
  final List<CheckIn> checkIns;
  final List<Task> tasks;

  const ActivityStreakHistoryScreen({
    super.key,
    required this.activity,
    required this.checkIns,
    required this.tasks,
  });

  @override
  State<ActivityStreakHistoryScreen> createState() =>
      _ActivityStreakHistoryScreenState();
}

class _ActivityStreakHistoryScreenState
    extends State<ActivityStreakHistoryScreen> {
  static final DateFormat _monthLabelFormat = DateFormat('MMMM yyyy');

  late final DateTime _today;
  late final Map<int, double> _dailyProgress;
  late final Set<int> _skippedDays;
  late final DateTime _minStartMonth;
  late final int _minYear;
  late final int _maxYear;
  late int _selectedYear;
  late List<DateTime> _monthsForSelectedYear;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    _dailyProgress = ActivityStreakCard.buildDailyProgressMap(
      widget.activity,
      widget.checkIns,
      widget.tasks,
    );
    _skippedDays = ActivityStreakCard.buildSkippedDaysSet(widget.checkIns);

    DateTime earliest = widget.activity.startDate ?? _today;
    for (final c in widget.checkIns) {
      if (c.timestamp.isBefore(earliest)) earliest = c.timestamp;
    }
    for (final t in widget.tasks) {
      if (t.timestamp.isBefore(earliest)) earliest = t.timestamp;
    }

    final endRef = widget.activity.pausedAt ?? _today;
    _minStartMonth = DateTime(earliest.year, earliest.month, 1);
    _minYear = _minStartMonth.year <= endRef.year ? _minStartMonth.year : endRef.year;
    _maxYear = _today.year;
    _selectedYear = endRef.year.clamp(_minYear, _maxYear);
    _monthsForSelectedYear = _computeMonthsForYear(_selectedYear);
  }

  List<DateTime> _computeMonthsForYear(int year) {
    final int firstMonth = year == _minStartMonth.year ? _minStartMonth.month : 1;
    final int lastMonth = year == _today.year ? _today.month : 12;
    return [
      for (int m = lastMonth; m >= firstMonth; m--) DateTime(year, m, 1),
    ];
  }

  void _selectYear(int year) {
    if (year == _selectedYear || year < _minYear || year > _maxYear) return;
    setState(() {
      _selectedYear = year;
      _monthsForSelectedYear = _computeMonthsForYear(_selectedYear);
    });
  }

  @override
  Widget build(BuildContext context) {
    final years = [
      for (int y = _maxYear; y >= _minYear; y--) y,
    ];

    return FullScreenPage(
      title: widget.activity.name,
      showBackButton: true,
      isScrollable: false,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      actions: [
        PopupMenuButton<int>(
          initialValue: _selectedYear,
          onSelected: _selectYear,
          color: AppTheme.surface(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: AppTheme.borderColor(context)),
          ),
          itemBuilder: (context) => years
              .map(
                (y) => PopupMenuItem<int>(
                  value: y,
                  child: Text(
                    '$y',
                    style: TextStyle(
                      color: y == _selectedYear
                          ? AppTheme.primaryColor
                          : AppTheme.textPrimaryColor(context),
                      fontWeight:
                          y == _selectedYear ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              )
              .toList(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.subtleFillColor(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderColor(context)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$_selectedYear',
                  style: TextStyle(
                    color: AppTheme.textPrimaryColor(context),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const HGapXs(),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 16,
                  color: AppTheme.textSecondaryColor(context),
                ),
              ],
            ),
          ),
        ),
      ],
      children: [
        Expanded(
          child: ListView.separated(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.only(
              top: 4,
              bottom: MediaQuery.paddingOf(context).bottom + 24,
            ),
            itemCount: _monthsForSelectedYear.length,
            separatorBuilder: (_, _) => const VGapMd(),
            itemBuilder: (context, index) {
              final monthDate = _monthsForSelectedYear[index];
              return ActivityMonthCalendarCard(
                key: ValueKey('${monthDate.year}_${monthDate.month}'),
                monthDate: monthDate,
                monthLabel: _monthLabelFormat.format(monthDate),
                today: _today,
                dailyProgress: _dailyProgress,
                skippedDays: _skippedDays,
              );
            },
          ),
        ),
      ],
    );
  }
}

class ActivityMonthCalendarCard extends StatelessWidget {
  final DateTime monthDate;
  final String monthLabel;
  final DateTime today;
  final Map<int, double> dailyProgress;
  final Set<int> skippedDays;
  final VoidCallback? onPreviousMonth;
  final VoidCallback? onNextMonth;
  final bool showMonthNavigation;

  const ActivityMonthCalendarCard({
    super.key,
    required this.monthDate,
    required this.monthLabel,
    required this.today,
    required this.dailyProgress,
    this.skippedDays = const {},
    this.onPreviousMonth,
    this.onNextMonth,
    this.showMonthNavigation = false,
  });

  static const List<String> _weekInitials = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(monthDate.year, monthDate.month + 1, 0).day;
    final leadingEmpty = monthDate.weekday % 7;
    final totalCells = leadingEmpty + daysInMonth;
    final rows = (totalCells / 7).ceil();
    final dividerColor = AppColors.divider(context);
    final primaryAccent = AppTheme.primaryAccentColor(context);
    final warningColor = AppTheme.warningColor;
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    final headingColor = AppTheme.headingTextColor(context);
    final secondaryColor = AppTheme.textSecondaryColor(context);
    final disabledColor = AppTheme.textMutedColor(context);

    final monthTitle = Text(
      monthLabel,
      textAlign: TextAlign.center,
      style: AppTextStyles.bodyMedium.copyWith(
        color: headingColor,
        fontWeight: FontWeight.w600,
      ),
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppComponents.cardDecoration(context),
      child: Column(
        children: [
          if (showMonthNavigation)
            Row(
              children: [
                _CalendarMonthNavButton(
                  icon: Icons.chevron_left_rounded,
                  onPressed: onPreviousMonth,
                ),
                Expanded(child: Center(child: monthTitle)),
                _CalendarMonthNavButton(
                  icon: Icons.chevron_right_rounded,
                  onPressed: onNextMonth,
                ),
              ],
            )
          else
            monthTitle,
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: _weekInitials
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: AppTextStyles.micro.copyWith(
                          fontWeight: FontWeight.w600,
                          color: secondaryColor,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (int r = 0; r < rows; r++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(
                children: List.generate(7, (c) {
                  final cellIndex = r * 7 + c;
                  final day = cellIndex - leadingEmpty + 1;
                  if (day < 1 || day > daysInMonth) {
                    return const Expanded(child: SizedBox(height: 30));
                  }
                  final date = DateTime(monthDate.year, monthDate.month, day);
                  final dateKey = ActivityStreakCard.dateKey(date);
                  final isToday = date == today;
                  final isFuture = date.isAfter(today);
                  final isSkipped =
                      !date.isAfter(today) && skippedDays.contains(dateKey);
                  final progress =
                      isFuture ? 0.0 : (dailyProgress[dateKey] ?? 0.0);

                  Widget cellContent;
                  if (progress >= 1.0) {
                    cellContent = Container(
                      width: 26,
                      height: 26,
                      padding: EdgeInsets.all(isToday ? 2 : 0),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: isToday
                            ? Border.all(color: primaryAccent, width: 1.5)
                            : null,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: primaryAccent,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          color: onPrimary,
                          size: 14,
                        ),
                      ),
                    );
                  } else if (isSkipped) {
                    cellContent = Container(
                      width: 26,
                      height: 26,
                      padding: EdgeInsets.all(isToday ? 2 : 0),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: isToday
                            ? Border.all(color: primaryAccent, width: 1.5)
                            : null,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: warningColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.double_arrow_rounded,
                          color: onPrimary,
                          size: 13,
                        ),
                      ),
                    );
                  } else if (progress > 0.0) {
                    cellContent = SizedBox(
                      width: 26,
                      height: 26,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              value: progress.clamp(0.0, 1.0),
                              strokeWidth: 2.2,
                              strokeCap: StrokeCap.round,
                              color: primaryAccent,
                              backgroundColor: dividerColor,
                            ),
                          ),
                          Text(
                            '$day',
                            style: AppTextStyles.micro.copyWith(
                              color: headingColor,
                            ),
                          ),
                        ],
                      ),
                    );
                  } else {
                    cellContent = Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isToday
                            ? AppColors.primaryContainerColor(context)
                            : null,
                        border: Border.all(
                          color: isToday
                              ? primaryAccent
                              : dividerColor.withValues(alpha: 0.75),
                          width: isToday ? 1.5 : 0.9,
                        ),
                      ),
                      child: Text(
                        '$day',
                        style: AppTextStyles.micro.copyWith(
                          fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                          color: isToday
                              ? primaryAccent
                              : (isFuture ? disabledColor : headingColor),
                        ),
                      ),
                    );
                  }

                  return Expanded(
                    child: SizedBox(
                      height: 30,
                      child: Center(child: cellContent),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}

class _CalendarMonthNavButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;

  const _CalendarMonthNavButton({
    required this.icon,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Material(
      color: enabled
          ? AppColors.primaryContainerColor(context)
          : AppColors.surfaceSecondary(context),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 28,
          height: 28,
          child: Icon(
            icon,
            size: 18,
            color: enabled
                ? AppTheme.primaryAccentColor(context)
                : AppTheme.textMutedColor(context),
          ),
        ),
      ),
    );
  }
}
