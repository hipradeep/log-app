import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/activity.dart';
import '../models/check_in.dart';
import '../models/task.dart';
import '../services/activity_service.dart';
import '../services/check_in_service.dart';
import '../services/service_locator.dart';

class TimelineEvent {
  final String id;
  final String title;
  final String description;
  final DateTime startTime;
  final DateTime endTime;
  final bool isCompleted;
  final String trackingType; // 'single' or 'multiple'
  final String? category;
  final String activityId;
  final String? taskId;
  final String? subTaskId;
  final bool isSubTask;

  /// True when the day was explicitly skipped for this activity.
  final bool isSkipped;

  /// False when the item has no scheduled time; it still counts toward the
  /// day's completion/stars but is not placed on the timeline.
  final bool isTimed;

  /// Points snapshot for this event (from the check-in record when available),
  /// so stars do not change when the activity is later edited.
  final double? points;

  TimelineEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.startTime,
    required this.endTime,
    required this.isCompleted,
    required this.trackingType,
    this.category,
    required this.activityId,
    this.taskId,
    this.subTaskId,
    this.isSubTask = false,
    this.isSkipped = false,
    this.isTimed = true,
    this.points,
  });

  double get startHour => startTime.hour + startTime.minute / 60.0;
  double get endHour => endTime.hour + endTime.minute / 60.0;
  double get durationHours => endHour - startHour;
}

class CalendarSchedulerController extends ChangeNotifier {
  final ActivityService _activityService;
  final CheckInService _checkInService;

  DateTime _selectedDate;
  DateTimeRange? _subscribedWindow;
  final Map<String, List<TimelineEvent>> _eventsCache = {};

  StreamSubscription<List<Activity>>? _activitiesSub;
  StreamSubscription<QuerySnapshot>? _tasksSub;
  StreamSubscription<QuerySnapshot>? _checkInsSub;

  List<Activity> _allActivities = [];
  List<Task> _tasks = [];
  List<CheckIn> _checkIns = [];

  bool _isLoading = true;
  bool _activitiesLoaded = false;
  bool _tasksLoaded = false;
  bool _checkInsLoaded = false;
  String? _errorMessage;

  List<TimelineEvent> _events = [];

  // Getters
  DateTime get selectedDate => _selectedDate;
  List<TimelineEvent> get events => _events;
  List<Activity> get activities => _allActivities;
  List<CheckIn> get checkIns => _checkIns;
  bool get isLoading => _isLoading && !(_activitiesLoaded && _tasksLoaded && _checkInsLoaded);
  String? get errorMessage => _errorMessage;

  CalendarSchedulerController({
    ActivityService? activityService,
    CheckInService? checkInService,
    DateTime? initialDate,
  })  : _activityService = activityService ?? getIt<ActivityService>(),
        _checkInService = checkInService ?? getIt<CheckInService>(),
        _selectedDate = initialDate ?? DateTime.now() {
    _initActivitiesStream();
    _updateSubscriptions(_selectedDate);
  }

  void setSelectedDate(DateTime date) {
    _selectedDate = date;
    _updateSubscriptions(date);
    _recomputeEvents();
    notifyListeners();
  }

  void _handleStreamError(Object error) {
    _isLoading = false;
    _errorMessage = error.toString();
    // Allow the next subscription attempt to reconnect.
    _subscribedWindow = null;
    notifyListeners();
  }

  /// Re-establishes all Firestore listeners after a stream error.
  void retry() {
    _errorMessage = null;
    _activitiesSub?.cancel();
    _initActivitiesStream();
    _updateSubscriptions(_selectedDate);
    _recomputeEvents();
  }

  void _initActivitiesStream() {
    _activitiesSub = _activityService.getActivitiesStream().listen(
      (activities) {
        _allActivities = activities;
        _activitiesLoaded = true;
        _recomputeEvents();
      },
      onError: _handleStreamError,
    );
  }


  void _updateSubscriptions(DateTime date) {
    // Load one month of padding around the selected month so the grid,
    // rings, and boundaries are always covered.
    final window = DateTimeRange(
      start: DateTime(date.year, date.month - 1, 1),
      end: DateTime(date.year, date.month + 2, 1),
    );
    if (_subscribedWindow == window) return;
    _subscribedWindow = window;

    _tasksSub?.cancel();
    _checkInsSub?.cancel();

    _tasksSub = FirebaseFirestore.instance
        .collection('tasks')
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(window.start))
        .where('timestamp', isLessThan: Timestamp.fromDate(window.end))
        .snapshots()
        .listen(
      (snapshot) {
        _tasks = snapshot.docs.map((doc) => Task.fromFirestore(doc)).toList();
        _tasksLoaded = true;
        _recomputeEvents();
      },
      onError: _handleStreamError,
    );

    _checkInsSub = FirebaseFirestore.instance
        .collection('checkins')
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(window.start))
        .where('timestamp', isLessThan: Timestamp.fromDate(window.end))
        .snapshots()
        .listen(
      (snapshot) {
        _checkIns = snapshot.docs.map((doc) => CheckIn.fromFirestore(doc)).toList();
        _checkInsLoaded = true;
        _recomputeEvents();
      },
      onError: _handleStreamError,
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _isDateInRange(DateTime date, DateTime? start, DateTime? end) {
    final d = DateTime(date.year, date.month, date.day);
    if (start != null) {
      final s = DateTime(start.year, start.month, start.day);
      if (d.isBefore(s)) return false;
    }
    if (end != null) {
      final e = DateTime(end.year, end.month, end.day);
      if (d.isAfter(e)) return false;
    }
    return true;
  }

  /// Picks the most relevant task document when duplicates exist for the
  /// same activity/day: newest first, then the one with the most subtasks.
  Task? _taskDocForDay(String activityId, DateTime date) {
    final matches = _tasks
        .where((t) => t.activityId == activityId && _isSameDay(t.timestamp, date))
        .toList();
    if (matches.isEmpty) return null;
    matches.sort((a, b) {
      final byTime = b.timestamp.compareTo(a.timestamp);
      if (byTime != 0) return byTime;
      return b.subTasks.length.compareTo(a.subTasks.length);
    });
    return matches.first;
  }

  String? _sanitizeTime(String? raw) {
    if (raw == null) return null;
    final t = raw.trim();
    if (t.isEmpty || t.toLowerCase() == 'null') return null;
    return t;
  }

  /// Splits a time range at midnight when it crosses over (e.g. 23:00-01:00).
  List<({TimeOfDay start, TimeOfDay end})> _splitTimeRange(String timeStr) {
    final parsed = TimeParser.parseTimeRange(timeStr);
    int startMin = parsed.start.hour * 60 + parsed.start.minute;
    int endMin = parsed.end.hour * 60 + parsed.end.minute;
    if (endMin == startMin) endMin += 60;
    if (endMin > startMin) return [(start: parsed.start, end: parsed.end)];
    return [
      (start: parsed.start, end: const TimeOfDay(hour: 23, minute: 59)),
      (start: const TimeOfDay(hour: 0, minute: 0), end: parsed.end),
    ];
  }

  List<TimelineEvent> _computeEventsForDate(DateTime date) {
    final dayOfWeek = date.weekday;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateOnly = DateTime(date.year, date.month, date.day);
    final isPast = dateOnly.isBefore(today);
    final List<TimelineEvent> computedEvents = [];

    // Activity ids that actually have a task or check-in recorded on this day.
    final Set<String> recordedActivityIds = {};
    if (isPast) {
      for (final t in _tasks) {
        if (_isSameDay(t.timestamp, date)) recordedActivityIds.add(t.activityId);
      }
      for (final c in _checkIns) {
        if (_isSameDay(c.timestamp, date)) recordedActivityIds.add(c.activityId);
      }
    }

    final activitiesOnDay = _allActivities.where((activity) {
      if (activity.isArchived && !activity.showPastHistory) return false;
      // Past days with real records stay visible even if the activity was
      // deactivated or rescheduled afterwards.
      if (isPast && recordedActivityIds.contains(activity.id)) return true;
      // Otherwise verify active, schedule, and start/end date bounds.
      final repeatMatch = activity.repeatDays.contains(dayOfWeek);
      final rangeMatch = _isDateInRange(date, activity.startDate, activity.endDate);
      return activity.isActive && repeatMatch && rangeMatch;
    }).toList();

    for (var activity in activitiesOnDay) {
      // Find Firestore Task document for this activity on date
      final Task? todayTaskDoc = _taskDocForDay(activity.id, date);

      // A skip record takes precedence over any check-ins for that day.
      final hasSkip = _checkIns.any((c) =>
          c.activityId == activity.id &&
          _isSameDay(c.timestamp, date) &&
          c.skipped == true);

      if (activity.trackingType == 'single') {
        // Habits: single daily check-ins
        {
          final dayCheckIns = hasSkip
              ? const <CheckIn>[]
              : _checkIns
                  .where((c) =>
                      c.activityId == activity.id &&
                      _isSameDay(c.timestamp, date) &&
                      c.checked &&
                      c.skipped != true)
                  .toList();
          final isCompleted = dayCheckIns.isNotEmpty;
          final isSkipped = hasSkip;
          final double? points = dayCheckIns.map((c) => c.pointsAwarded).whereType<double>().firstOrNull;

          final ranges = activity.scheduledTime != null
              ? _splitTimeRange(activity.scheduledTime!)
              : const <({TimeOfDay start, TimeOfDay end})>[];
          if (ranges.isEmpty) {
            computedEvents.add(TimelineEvent(
              id: 'single-${activity.id}',
              title: activity.name,
              description: activity.description ?? 'Daily Habit',
              startTime: dateOnly,
              endTime: dateOnly,
              isCompleted: isCompleted,
              trackingType: 'single',
              category: activity.category,
              activityId: activity.id,
              isSkipped: isSkipped,
              isTimed: false,
              points: points,
            ));
          } else {
            for (var i = 0; i < ranges.length; i++) {
              final range = ranges[i];
              computedEvents.add(TimelineEvent(
                id: i == 0 ? 'single-${activity.id}' : 'single-${activity.id}-$i',
                title: activity.name,
                description: activity.description ?? 'Daily Habit',
                startTime: DateTime(date.year, date.month, date.day, range.start.hour, range.start.minute),
                endTime: DateTime(date.year, date.month, date.day, range.end.hour, range.end.minute),
                isCompleted: isCompleted,
                trackingType: 'single',
                category: activity.category,
                activityId: activity.id,
                isSkipped: isSkipped,
                points: points,
              ));
            }
          }
        }
      } else if (activity.trackingType == 'multiple') {
        // Routines: list of subtasks
        // If today's Task document exists, use its subtasks. Otherwise, fallback to the template subtasks.
        final List<SubTask> subTasksToProcess = [];
        if (todayTaskDoc != null && todayTaskDoc.subTasks.isNotEmpty) {
          subTasksToProcess.addAll(todayTaskDoc.subTasks);
        } else {
          // Pre-populate from templates for display
          for (int i = 0; i < activity.subTaskTemplates.length; i++) {
            final template = activity.subTaskTemplates[i];
            final parts = template.split('|');
            final title = parts.first;
            final timeStr = _sanitizeTime(parts.length > 1 ? parts.last : null);
            subTasksToProcess.add(SubTask(
              id: 'temp-$i-${template.hashCode}',
              title: title,
              checked: false,
              scheduledTime: timeStr,
            ));
          }
        }

        for (var subtask in subTasksToProcess) {
          final double? points = _checkIns
              .where((c) =>
                  c.activityId == activity.id &&
                  _isSameDay(c.timestamp, date) &&
                  c.subTaskName == subtask.title &&
                  c.checked)
              .map((c) => c.pointsAwarded)
              .whereType<double>()
              .firstOrNull;
          final subTaskTime = _sanitizeTime(subtask.scheduledTime);
          final ranges = subTaskTime != null
              ? _splitTimeRange(subTaskTime)
              : const <({TimeOfDay start, TimeOfDay end})>[];
          if (ranges.isEmpty) {
            computedEvents.add(TimelineEvent(
              id: 'subtask-${activity.id}-${subtask.id}',
              title: subtask.title,
              description: activity.name,
              startTime: dateOnly,
              endTime: dateOnly,
              isCompleted: subtask.checked && !hasSkip,
              trackingType: 'multiple',
              category: activity.category,
              activityId: activity.id,
              taskId: todayTaskDoc?.id,
              subTaskId: subtask.id,
              isSubTask: true,
              isSkipped: hasSkip,
              isTimed: false,
              points: points,
            ));
          } else {
            for (var i = 0; i < ranges.length; i++) {
              final range = ranges[i];
              computedEvents.add(TimelineEvent(
                id: i == 0
                    ? 'subtask-${activity.id}-${subtask.id}'
                    : 'subtask-${activity.id}-${subtask.id}-$i',
                title: subtask.title,
                description: activity.name,
                startTime: DateTime(date.year, date.month, date.day, range.start.hour, range.start.minute),
                endTime: DateTime(date.year, date.month, date.day, range.end.hour, range.end.minute),
                isCompleted: subtask.checked,
                trackingType: 'multiple',
                category: activity.category,
                activityId: activity.id,
                taskId: todayTaskDoc?.id,
                subTaskId: subtask.id,
                isSubTask: true,
                isSkipped: hasSkip,
                points: points,
              ));
            }
          }
        }
      }
    }

    // Records for activities that no longer exist still render from the
    // immutable check-in/task data.
    final knownIds = _allActivities.map((a) => a.id).toSet();
    for (final orphanId in recordedActivityIds.difference(knownIds)) {
      final dayTasks = _tasks.where((t) => t.activityId == orphanId && _isSameDay(t.timestamp, date)).toList();
      final dayCheckIns = _checkIns.where((c) => c.activityId == orphanId && _isSameDay(c.timestamp, date)).toList();
      final name = dayTasks.firstOrNull?.taskName ??
          dayCheckIns.firstOrNull?.activityName ??
          'Unknown activity';
      final anchor = dayCheckIns.firstOrNull?.timestamp ??
          dayTasks.firstOrNull?.timestamp ??
          dateOnly;
      computedEvents.add(TimelineEvent(
        id: 'orphan-$orphanId',
        title: name,
        description: 'Logged activity',
        startTime: anchor,
        endTime: anchor.add(const Duration(minutes: 30)),
        isCompleted: dayCheckIns.any((c) => c.checked && !c.skipped),
        isSkipped: dayCheckIns.any((c) => c.skipped),
        trackingType: 'single',
        activityId: orphanId,
        points: dayCheckIns.map((c) => c.pointsAwarded).whereType<double>().firstOrNull,
      ));
    }

    // Sort events by start time
    computedEvents.sort((a, b) => a.startTime.compareTo(b.startTime));
    return computedEvents;
  }

  List<TimelineEvent> _computeEventsForDateCached(DateTime date) {
    final key = CheckIn.formatDateKey(date);
    return _eventsCache.putIfAbsent(key, () => _computeEventsForDate(date));
  }

  void _recomputeEvents() {
    _eventsCache.clear();
    _events = _computeEventsForDateCached(_selectedDate);
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  double? getCompletionFractionForDate(DateTime date) {
    final dateEvents = _computeEventsForDateCached(date);
    if (dateEvents.isEmpty) return null;
    final countable = dateEvents.where((e) => !e.isSkipped).toList();
    if (countable.isEmpty) return 0.0;
    final completedCount = countable.where((e) => e.isCompleted).length;
    return completedCount / countable.length;
  }

  /// True when every event on [date] was explicitly skipped.
  bool isDateFullySkipped(DateTime date) {
    final dateEvents = _computeEventsForDateCached(date);
    return dateEvents.isNotEmpty && dateEvents.every((e) => e.isSkipped);
  }

  /// Resolves the points value for a day's activity group, preferring the
  /// snapshot stored on the check-in over the activity's current points.
  double _resolvePoints(String activityId, List<TimelineEvent> events) {
    final double? snapshot = events.map((e) => e.points).whereType<double>().firstOrNull;
    if (snapshot != null) return snapshot;
    final activity = _allActivities.where((a) => a.id == activityId).firstOrNull;
    return activity?.points.toDouble() ?? 0.0;
  }

  double getStarsForDate(DateTime date) {
    final dateEvents = _computeEventsForDateCached(date);
    if (dateEvents.isEmpty) return 0.0;

    double dayStars = 0.0;

    final Map<String, List<TimelineEvent>> eventsByActivity = {};
    for (var event in dateEvents) {
      eventsByActivity.putIfAbsent(event.activityId, () => []).add(event);
    }

    for (var entry in eventsByActivity.entries) {
      final countableEvents = entry.value.where((e) => !e.isSkipped).toList();
      if (countableEvents.isEmpty) continue;
      final points = _resolvePoints(entry.key, countableEvents);
      if (points <= 0) continue;

      final completedEvents = countableEvents.where((e) => e.isCompleted).length;
      final double activityProgress = completedEvents / countableEvents.length;

      dayStars += (activityProgress * points);
    }

    return dayStars;
  }

  double getMaxStarsForDate(DateTime date) {
    final dateEvents = _computeEventsForDateCached(date);
    if (dateEvents.isEmpty) return 0.0;

    double dayMaxStars = 0.0;

    final Map<String, List<TimelineEvent>> eventsByActivity = {};
    for (var event in dateEvents) {
      eventsByActivity.putIfAbsent(event.activityId, () => []).add(event);
    }

    for (var entry in eventsByActivity.entries) {
      final countableEvents = entry.value.where((e) => !e.isSkipped).toList();
      if (countableEvents.isEmpty) continue;
      final points = _resolvePoints(entry.key, countableEvents);
      if (points <= 0) continue;
      dayMaxStars += points;
    }

    return dayMaxStars;
  }

  int getTotalDiamondsForHistory() {
    final Set<String> uniqueDateStrings = {};

    for (var task in _tasks) {
      final date = task.timestamp;
      final dateStr = "${date.year}-${date.month}-${date.day}";
      uniqueDateStrings.add(dateStr);
    }

    for (var checkIn in _checkIns) {
      final date = checkIn.timestamp;
      final dateStr = "${date.year}-${date.month}-${date.day}";
      uniqueDateStrings.add(dateStr);
    }

    int count = 0;
    for (var dateStr in uniqueDateStrings) {
      final parts = dateStr.split('-');
      final day = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
      final fraction = getCompletionFractionForDate(day);
      if (fraction != null && fraction >= 1.0) {
        count++;
      }
    }
    return count;
  }

  DateTime _addMonths(DateTime date, int months) {
    int newYear = date.year;
    int newMonth = date.month + months;
    while (newMonth > 12) {
      newMonth -= 12;
      newYear += 1;
    }
    while (newMonth < 1) {
      newMonth += 12;
      newYear -= 1;
    }

    final daysInNewMonth = DateTime(newYear, newMonth + 1, 0).day;
    final newDay = date.day.clamp(1, daysInNewMonth);

    return DateTime(newYear, newMonth, newDay, date.hour, date.minute, date.second);
  }

  void addMonths(int months, {bool enforceLimit = false}) {
    final targetDate = _addMonths(_selectedDate, months);
    if (enforceLimit) {
      final now = DateTime.now();
      final earliestMonth = DateTime(now.year, now.month - 3, 1);
      final latestMonth = DateTime(now.year, now.month + 1, 1);
      final targetMonthStart = DateTime(targetDate.year, targetDate.month, 1);
      if (targetMonthStart.isBefore(earliestMonth) || targetMonthStart.isAfter(latestMonth)) {
        return;
      }
    }
    setSelectedDate(targetDate);
  }

  Future<void> toggleEventCompletion(TimelineEvent event) async {
    try {
      if (event.trackingType == 'single') {
        if (event.isCompleted) {
          // Find the check-in and delete it
          final checkInToDelete = _checkIns.firstWhere(
            (c) => c.activityId == event.activityId && _isSameDay(c.timestamp, _selectedDate) && c.checked && c.skipped != true,
          );
          await _checkInService.deleteCheckIn(checkInToDelete.id);
        } else {
          // Log a check-in
          await _checkInService.createCheckIn(event.activityId, _selectedDate, true);
        }
      } else if (event.trackingType == 'multiple') {
        // Find parent activity to reconstruct checklist templates
        final activity = _allActivities.firstWhere((a) => a.id == event.activityId);

        // If today's Task document doesn't exist yet, we create it first
        Task taskDoc;
        if (event.taskId == null || event.taskId!.isEmpty) {
          final List<SubTask> initialSubTasks = activity.subTaskTemplates.map((template) {
            final parts = template.split('|');
            final title = parts.first;
            final timeStr = _sanitizeTime(parts.length > 1 ? parts.last : null);
            return SubTask(
              id: 'subtask-${DateTime.now().millisecondsSinceEpoch}-${template.hashCode}-${activity.subTaskTemplates.indexOf(template)}',
              title: title,
              checked: false,
              scheduledTime: timeStr,
            );
          }).toList();

          final newTask = Task(
            id: '',
            activityId: activity.id,
            taskName: activity.name,
            timestamp: _selectedDate,
            checked: false,
            scheduledTime: null,
            subTasks: initialSubTasks,
          );

          // Add to firestore and get doc
          final docRef = await FirebaseFirestore.instance.collection('tasks').add(newTask.toFirestore());
          taskDoc = newTask.copyWith(id: docRef.id);
        } else {
          taskDoc = _tasks.firstWhere((t) => t.id == event.taskId);
        }

        // Toggle the subtask's checked status
        final updatedSubTasks = taskDoc.subTasks.map((st) {
          // Match by title/ID
          final match = (event.subTaskId != null && !event.subTaskId!.startsWith('temp') && st.id == event.subTaskId) ||
              (st.title == event.title);
          if (match) {
            return st.copyWith(checked: !event.isCompleted);
          }
          return st;
        }).toList();

        final allChecked = updatedSubTasks.isNotEmpty && updatedSubTasks.every((st) => st.checked);
        final updatedTask = taskDoc.copyWith(
          subTasks: updatedSubTasks,
          checked: allChecked,
        );

        await _activityService.updateTask(updatedTask);
      }
    } catch (e) {
      debugPrint("Error toggling timeline event completion: $e");
      rethrow;
    }
  }

  @override
  void dispose() {
    _activitiesSub?.cancel();
    _tasksSub?.cancel();
    _checkInsSub?.cancel();
    super.dispose();
  }
}

class TimeParser {
  static final Map<String, ({TimeOfDay start, TimeOfDay end})> _cache = {};

  static ({TimeOfDay start, TimeOfDay end}) parseTimeRange(String timeStr) {
    final cached = _cache[timeStr];
    if (cached != null) return cached;

    final cleaned = timeStr.trim().toLowerCase();
    ({TimeOfDay start, TimeOfDay end}) result;

    if (cleaned.contains('-') || cleaned.contains('to')) {
      final parts = cleaned.split(RegExp(r'[-–]|to'));
      final startPart = parts[0].trim();
      final endPart = parts[1].trim();

      final start = parseSingleTime(startPart);
      final end = parseSingleTime(endPart);
      result = (start: start, end: end);
    } else {
      final start = parseSingleTime(cleaned);
      int endHour = (start.hour + 1) % 24;
      final end = TimeOfDay(hour: endHour, minute: start.minute);
      result = (start: start, end: end);
    }

    _cache[timeStr] = result;
    return result;
  }

  static TimeOfDay parseSingleTime(String timeStr) {
    final cleaned = timeStr.trim().toLowerCase();

    bool isPm = cleaned.contains('pm');
    bool isAm = cleaned.contains('am');

    final numberPart = cleaned.replaceAll(RegExp(r'[ap]m'), '').trim();

    int hour = 9;
    int minute = 0;

    if (numberPart.contains(':')) {
      final parts = numberPart.split(':');
      hour = int.tryParse(parts[0]) ?? 9;
      minute = int.tryParse(parts[1]) ?? 0;
    } else {
      hour = int.tryParse(numberPart) ?? 9;
    }

    if (isPm && hour < 12) {
      hour += 12;
    } else if (isAm && hour == 12) {
      hour = 0;
    }

    return TimeOfDay(hour: hour, minute: minute);
  }
}
