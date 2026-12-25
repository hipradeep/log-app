import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/activity.dart';
import '../models/check_in.dart';
import '../models/task.dart';

class ActivityStreakCard extends StatelessWidget {
  final Activity activity;
  final List<CheckIn> checkIns;
  final List<Task> tasks;
  final DateTime? referenceDate;

  const ActivityStreakCard({
    super.key,
    required this.activity,
    required this.checkIns,
    required this.tasks,
    this.referenceDate,
  });

  static const List<String> _weekLetters = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final ref = referenceDate != null
        ? DateTime(referenceDate!.year, referenceDate!.month, referenceDate!.day)
        : today;

    final dailyProgress = buildDailyProgressMap(activity, checkIns, tasks);
    final (currentStreak, longestStreak) =
        computeStreaks(activity, checkIns, tasks, dailyProgress, today);

    // Week starting on Sunday (S M T W T F S)
    final daysFromSunday = ref.weekday % 7;
    final weekStart = ref.subtract(Duration(days: daysFromSunday));

    final primaryAccent = AppTheme.primaryAccentColor(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppComponents.cardDecoration(context),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Left: Longest Streak flame
            Expanded(
              flex: 3,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 52,
                    height: 54,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        RepaintBoundary(
                          child: CustomPaint(
                            size: const Size(52, 54),
                            painter: _StreakFlamePainter(
                              topColor: primaryAccent,
                              bottomColor: AppTheme.primaryDark,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.md),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$longestStreak',
                                style: AppTextStyles.heading3.copyWith(
                                  color: Theme.of(context).colorScheme.onPrimary,
                                  fontWeight: FontWeight.w700,
                                  height: 1.0,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                longestStreak == 1 ? 'DAY' : 'DAYS',
                                style: AppTextStyles.micro.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onPrimary
                                      .withValues(alpha: 0.9),
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.4,
                                  height: 1.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text.rich(
                    TextSpan(
                      style: AppTextStyles.micro.copyWith(
                        color: AppTheme.headingTextColor(context),
                      ),
                      children: const [
                        TextSpan(
                          text: 'Longest ',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(
                          text: 'Streak',
                          style: TextStyle(fontWeight: FontWeight.w400),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            Container(
              width: AppDimensions.borderWidth,
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              color: AppColors.divider(context),
            ),
            // Right: Current Streak + weekly progress
            Expanded(
              flex: 7,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$currentStreak ${currentStreak == 1 ? 'day' : 'days'} streak',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: primaryAccent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Builder(
                    builder: (context) {
                      final skippedDays = buildSkippedDaysSet(checkIns);
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(7, (index) {
                          final date = weekStart.add(Duration(days: index));
                          final isToday = date == today;
                          final key = _dateKey(date);
                          final isSkipped =
                              !date.isAfter(today) && skippedDays.contains(key);
                          final progress = date.isAfter(today)
                              ? 0.0
                              : (dailyProgress[key] ?? 0.0);
                          return Expanded(
                            child: _WeekDayRing(
                              label: _weekLetters[index],
                              progress: progress,
                              isToday: isToday,
                              isSkipped: isSkipped,
                            ),
                          );
                        }),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static int dateKey(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

  static int _dateKey(DateTime d) => dateKey(d);

  static bool isScheduledDay(Activity activity, DateTime date) {
    if (activity.startDate != null) {
      final start = DateTime(
        activity.startDate!.year,
        activity.startDate!.month,
        activity.startDate!.day,
      );
      if (date.isBefore(start)) return false;
    }
    if (activity.endDate != null) {
      final end = DateTime(
        activity.endDate!.year,
        activity.endDate!.month,
        activity.endDate!.day,
      );
      if (date.isAfter(end)) return false;
    }
    if (activity.repeatDays.isEmpty) return true;
    return activity.repeatDays.contains(date.weekday);
  }

  static Set<int> buildSkippedDaysSet(List<CheckIn> checkIns) {
    return {
      for (final c in checkIns)
        if (c.skipped) _dateKey(c.timestamp),
    };
  }

  static Map<int, double> buildDailyProgressMap(
    Activity activity,
    List<CheckIn> checkIns,
    List<Task> tasks,
  ) {
    final Map<int, List<CheckIn>> checkInsByDay = {};
    for (final c in checkIns) {
      if (c.checked && !c.skipped) {
        final key = _dateKey(c.timestamp);
        checkInsByDay.putIfAbsent(key, () => []).add(c);
      }
    }

    final Map<int, Task> tasksByDay = {};
    for (final t in tasks) {
      final key = _dateKey(t.timestamp);
      tasksByDay.putIfAbsent(key, () => t);
    }

    final allKeys = <int>{...checkInsByDay.keys, ...tasksByDay.keys};
    final Map<int, double> progressMap = {};

    for (final key in allKeys) {
      if (activity.trackingType == 'multiple') {
        final task = tasksByDay[key];
        if (task != null) {
          if (task.subTasks.isEmpty) {
            progressMap[key] = task.checked ? 1.0 : 0.0;
          } else {
            final checkedCount = task.subTasks.where((st) => st.checked).length;
            progressMap[key] = (checkedCount / task.subTasks.length).clamp(0.0, 1.0);
          }
        } else {
          final dayCheckIns = checkInsByDay[key] ?? const [];
          final totalTemplates = activity.subTaskTemplates.length;
          if (totalTemplates > 0) {
            final uniqueNames = dayCheckIns.map((c) => c.subTaskName ?? c.id).toSet().length;
            progressMap[key] = (uniqueNames / totalTemplates).clamp(0.0, 1.0);
          } else if (activity.targetCount > 0) {
            progressMap[key] = (dayCheckIns.length / activity.targetCount).clamp(0.0, 1.0);
          } else {
            progressMap[key] = dayCheckIns.isNotEmpty ? 1.0 : 0.0;
          }
        }
      } else {
        final dayCheckIns = checkInsByDay[key] ?? const [];
        final target = activity.targetCount > 0 ? activity.targetCount : 1;
        progressMap[key] = (dayCheckIns.length / target).clamp(0.0, 1.0);
      }
    }

    return progressMap;
  }

  static (int, int) computeStreaks(
    Activity activity,
    List<CheckIn> checkIns,
    List<Task> tasks,
    Map<int, double> dailyProgress,
    DateTime today,
  ) {
    final DateTime? startBound = activity.startDate != null
        ? DateTime(activity.startDate!.year, activity.startDate!.month, activity.startDate!.day)
        : null;
    final DateTime? endBound = activity.endDate != null
        ? DateTime(activity.endDate!.year, activity.endDate!.month, activity.endDate!.day)
        : null;

    DateTime earliest = today.subtract(const Duration(days: 365));
    for (final c in checkIns) {
      final d = DateTime(c.timestamp.year, c.timestamp.month, c.timestamp.day);
      if (d.isBefore(earliest)) earliest = d;
    }
    for (final t in tasks) {
      final d = DateTime(t.timestamp.year, t.timestamp.month, t.timestamp.day);
      if (d.isBefore(earliest)) earliest = d;
    }

    int currentStreak = 0;
    final bool isOutOfRange =
        (startBound != null && today.isBefore(startBound)) ||
        (endBound != null && today.isAfter(endBound));

    if (!isOutOfRange) {
      final todayDone = (dailyProgress[_dateKey(today)] ?? 0.0) >= 1.0;
      DateTime cursor = todayDone ? today : today.subtract(const Duration(days: 1));
      final DateTime minCursor =
          startBound != null && startBound.isAfter(earliest) ? startBound : earliest;

      while (!cursor.isBefore(minCursor)) {
        final done = (dailyProgress[_dateKey(cursor)] ?? 0.0) >= 1.0;
        if (done) {
          currentStreak++;
        } else if (isScheduledDay(activity, cursor)) {
          break;
        }
        cursor = cursor.subtract(const Duration(days: 1));
      }
    }

    int longestStreak = currentStreak;
    int running = 0;
    DateTime scan = earliest;
    while (!scan.isAfter(today)) {
      final done = (dailyProgress[_dateKey(scan)] ?? 0.0) >= 1.0;
      if (done) {
        running++;
        if (running > longestStreak) longestStreak = running;
      } else if (isScheduledDay(activity, scan)) {
        running = 0;
      }
      scan = scan.add(const Duration(days: 1));
    }

    return (currentStreak, longestStreak);
  }
}

class _WeekDayRing extends StatelessWidget {
  final String label;
  final double progress;
  final bool isToday;
  final bool isSkipped;

  const _WeekDayRing({
    required this.label,
    required this.progress,
    required this.isToday,
    this.isSkipped = false,
  });

  @override
  Widget build(BuildContext context) {
    final fallbackTrack = AppColors.divider(context);
    final isComplete = progress >= 1.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 22,
          height: 22,
          child: isComplete
              ? Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppTheme.primaryAccentColor(context),
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 13,
                    color: AppTheme.primaryAccentColor(context),
                  ),
                )
              : isSkipped
                  ? Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.warningColor.withValues(alpha: 0.16),
                        border: Border.all(
                          color: AppTheme.warningColor,
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        Icons.double_arrow_rounded,
                        size: 11,
                        color: AppTheme.warningColor,
                      ),
                    )
                  : CustomPaint(
                      painter: _RingProgressPainter(
                        progress: progress.clamp(0.0, 1.0),
                        trackColor: fallbackTrack,
                        progressColor: AppTheme.primaryAccentColor(context),
                      ),
                    ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.compactBadgeHorizontal,
            vertical: AppSpacing.compactBadgeVertical,
          ),
          decoration: isToday
              ? BoxDecoration(
                  color: AppColors.primaryContainerColor(context),
                  borderRadius: AppRadius.pillRadius,
                )
              : null,
          child: Text(
            label,
            style: AppTextStyles.micro.copyWith(
              fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
              color: isToday
                  ? AppTheme.primaryAccentColor(context)
                  : AppTheme.textSecondaryColor(context),
            ),
          ),
        ),
      ],
    );
  }
}

class _RingProgressPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;

  const _RingProgressPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 1.0;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final arcPaint = Paint()
        ..color = progressColor
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, arcPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RingProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}

class _StreakFlamePainter extends CustomPainter {
  final Color topColor;
  final Color bottomColor;

  const _StreakFlamePainter({
    required this.topColor,
    required this.bottomColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(w * 0.50, h * 0.04)
      // Right side of center tip down to right valley
      ..cubicTo(
        w * 0.58,
        h * 0.18,
        w * 0.65,
        h * 0.28,
        w * 0.68,
        h * 0.36,
      )
      // Right secondary tip
      ..cubicTo(
        w * 0.74,
        h * 0.28,
        w * 0.78,
        h * 0.24,
        w * 0.80,
        h * 0.24,
      )
      // Right outer belly down to bottom
      ..cubicTo(
        w * 0.92,
        h * 0.38,
        w * 0.94,
        h * 0.66,
        w * 0.82,
        h * 0.84,
      )
      // Rounded bottom
      ..cubicTo(
        w * 0.72,
        h * 0.97,
        w * 0.28,
        h * 0.97,
        w * 0.18,
        h * 0.84,
      )
      // Left outer belly up to left secondary tip
      ..cubicTo(
        w * 0.06,
        h * 0.66,
        w * 0.08,
        h * 0.38,
        w * 0.20,
        h * 0.22,
      )
      // Left valley into center tip
      ..cubicTo(
        w * 0.24,
        h * 0.22,
        w * 0.27,
        h * 0.28,
        w * 0.30,
        h * 0.34,
      )
      ..cubicTo(
        w * 0.35,
        h * 0.22,
        w * 0.42,
        h * 0.14,
        w * 0.50,
        h * 0.04,
      )
      ..close();

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [topColor, bottomColor],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _StreakFlamePainter oldDelegate) {
    return oldDelegate.topColor != topColor ||
        oldDelegate.bottomColor != bottomColor;
  }
}
