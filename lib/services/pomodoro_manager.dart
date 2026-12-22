import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get_it/get_it.dart';
import 'package:log/core/core_services.dart';
import 'notification_service.dart';
import 'pomodoro_history_service.dart';

final _getIt = GetIt.instance;

class PomodoroManager with WidgetsBindingObserver {
  static final PomodoroManager instance = PomodoroManager._internal();
  factory PomodoroManager() => instance;
  PomodoroManager._internal() {
    WidgetsBinding.instance.addObserver(this);
  }

  Activity? activity;
  List<Activity> remainingQueue = [];
  int totalSeconds = 0;
  int secondsRemaining = 0;
  bool isRunning = false;
  bool isCompleted = false;
  bool trackSession = true;
  bool followUpNext = true;
  bool allowPause = true;
  bool isRestrictMode = true;
  List<String>? focusedSubTaskIds;
  Task? activeTask;
  DateTime? startTime;
  String? _historySessionId;
  DateTime? _historyStartedAt;
  static const int _minimumSessionSeconds = 120;

  Timer? _timer;
  final ValueNotifier<int> secondsNotifier = ValueNotifier<int>(0);
  final ValueNotifier<bool> isRunningNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isCompletedNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isSessionActiveNotifier = ValueNotifier<bool>(false);

  void init({
    required Activity activity,
    required List<Activity> remainingQueue,
    required int totalSeconds,
    required bool trackSession,
    required bool followUpNext,
    required bool allowPause,
    required bool isRestrictMode,
    List<String>? focusedSubTaskIds,
    Task? activeTask,
    int? initialSecondsRemaining,
    bool? initialIsRunning,
  }) {
    this.activity = activity;
    this.remainingQueue = remainingQueue;
    this.totalSeconds = totalSeconds;
    secondsRemaining = initialSecondsRemaining ?? totalSeconds;
    isRunning = initialIsRunning ?? false;
    this.trackSession = trackSession;
    this.followUpNext = followUpNext;
    this.allowPause = allowPause;
    this.isRestrictMode = isRestrictMode;
    this.focusedSubTaskIds = focusedSubTaskIds;
    this.activeTask = activeTask;
    isCompleted = false;
    startTime = DateTime.now().subtract(Duration(seconds: totalSeconds - secondsRemaining));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      secondsNotifier.value = secondsRemaining;
      isRunningNotifier.value = isRunning;
      isCompletedNotifier.value = false;
      isSessionActiveNotifier.value = true;

      if (isRunning) {
        _startTimer();
      }
    });
  }

  void _startTimer() {
    _timer?.cancel();
    isRunning = true;
    isRunningNotifier.value = true;
    _saveSessionToCache();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (secondsRemaining > 0) {
        secondsRemaining--;
        secondsNotifier.value = secondsRemaining;
        _maybeBeginHistorySession();
      } else {
        t.cancel();
        _handleSessionComplete();
      }
    });
  }

  void startFocusTimer() {
    _startTimer();
  }

  void _maybeBeginHistorySession() {
    if (activity == null || _historySessionId != null) return;
    final elapsedSeconds = totalSeconds - secondsRemaining;
    if (elapsedSeconds >= _minimumSessionSeconds) {
      _beginHistorySession();
    }
  }

  void _beginHistorySession() {
    if (activity == null || _historySessionId != null) return;
    final started = startTime ?? DateTime.now();
    final id = '${activity!.id}_${started.millisecondsSinceEpoch}';
    _historySessionId = id;
    _historyStartedAt = started;
    PomodoroHistoryService.recordSession(
      id: id,
      activityId: activity!.id,
      activityName: activity!.name,
      symbol: activity!.symbolValue ?? '🎯',
      durationMinutes: totalSeconds ~/ 60,
      status: 'in_progress',
      startedAt: started,
    ).catchError((e) {
      debugPrint('Failed to start Pomodoro session history: $e');
    });
  }

  void _finalizeHistorySession(
    String status, {
    required int elapsedSeconds,
    required int durationMinutes,
    DateTime? completedAt,
  }) {
    final currentActivity = activity;
    if (_historySessionId != null && elapsedSeconds < _minimumSessionSeconds) {
      PomodoroHistoryService.deleteSession(_historySessionId!).catchError((e) {
        debugPrint('Failed to discard short Pomodoro session: $e');
      });
    }
    final id = _historySessionId;
    final started = _historyStartedAt ?? startTime ?? DateTime.now();
    _historySessionId = null;
    _historyStartedAt = null;
    if (currentActivity == null || elapsedSeconds < _minimumSessionSeconds) {
      return;
    }
    final sessionId = id ?? '${currentActivity.id}_${started.millisecondsSinceEpoch}';
    PomodoroHistoryService.recordSession(
      id: sessionId,
      activityId: currentActivity.id,
      activityName: currentActivity.name,
      symbol: currentActivity.symbolValue ?? '🎯',
      durationMinutes: durationMinutes,
      status: status,
      startedAt: started,
      completedAt: completedAt ?? DateTime.now(),
    ).catchError((e) {
      debugPrint('Failed to record Pomodoro session history: $e');
    });
  }

  void pauseTimer() {
    _timer?.cancel();
    isRunning = false;
    isRunningNotifier.value = false;
    _cancelBackgroundNotifications();
    _saveSessionToCache();
  }

  void resetTimer() {
    final elapsedSeconds = totalSeconds - secondsRemaining;
    if (!isCompleted && elapsedSeconds > 0) {
      _finalizeHistorySession(
        'cancelled',
        elapsedSeconds: elapsedSeconds,
        durationMinutes: (elapsedSeconds / 60).ceil().clamp(1, 9999).toInt(),
      );
    }
    _timer?.cancel();
    _cancelBackgroundNotifications();
    secondsRemaining = totalSeconds;
    secondsNotifier.value = totalSeconds;
    isRunning = false;
    isRunningNotifier.value = false;
    isCompleted = false;
    isCompletedNotifier.value = false;
    isSessionActiveNotifier.value = false;
    CacheService().clearActivePomodoroSession();
  }

  void cancelTimer() {
    final elapsedSeconds = totalSeconds - secondsRemaining;
    if (!isCompleted && elapsedSeconds > 0) {
      _finalizeHistorySession(
        'cancelled',
        elapsedSeconds: elapsedSeconds,
        durationMinutes: (elapsedSeconds / 60).ceil().clamp(1, 9999).toInt(),
      );
    }
    _timer?.cancel();
    _cancelBackgroundNotifications();
    isRunning = false;
    isRunningNotifier.value = false;
    isSessionActiveNotifier.value = false;
    isCompletedNotifier.value = false;
    CacheService().clearActivePomodoroSession();
    activity = null;
  }

  void _saveSessionToCache() async {
    if (activity == null) return;
    final endTimestamp = DateTime.now().millisecondsSinceEpoch + secondsRemaining * 1000;
    final sessionData = {
      'activity': activity!.toJson(),
      'remainingQueue': remainingQueue.map((a) => a.toJson()).toList(),
      'endTimestamp': endTimestamp,
      'trackSession': trackSession,
      'followUpNext': followUpNext,
      'isRunning': isRunning,
      'secondsRemaining': secondsRemaining,
      'startTimestamp': startTime?.millisecondsSinceEpoch,
      'isRestrictMode': isRestrictMode,
    };
    await CacheService().saveActivePomodoroSession(sessionData);
  }

  void _handleSessionComplete() {
    _cancelBackgroundNotifications();
    isRunning = false;
    isRunningNotifier.value = false;
    isCompleted = true;
    isCompletedNotifier.value = true;
    isSessionActiveNotifier.value = false;
    CacheService().clearActivePomodoroSession();

    if (activity == null) return;

    // Record the completed focus session in Firestore.
    _finalizeHistorySession(
      'completed',
      elapsedSeconds: totalSeconds,
      durationMinutes: (totalSeconds / 60).ceil(),
      completedAt: DateTime.now(),
    );

    // Auto-complete the focused subtask or parent task in Firestore
    if (activity!.hasSubTasks) {
      final activityService = _getIt<ActivityService>();
      final taskId = activeTask?.id ?? activity!.id;
      activityService.getTaskById(taskId).then((task) {
        if (task != null) {
          final focusedIds = focusedSubTaskIds;
          List<SubTask> updatedSubTasks = task.subTasks;
          bool parentShouldBeChecked = task.checked;
          DateTime? completionTime = task.completionTime;

          if (focusedIds != null && focusedIds.isNotEmpty && task.subTasks.isNotEmpty) {
            String? firstSelectedId;
            for (final st in task.subTasks) {
              if (focusedIds.contains(st.id) && !st.checked) {
                firstSelectedId = st.id;
                break;
              }
            }

            if (firstSelectedId != null) {
              updatedSubTasks = task.subTasks.map((st) {
                if (st.id == firstSelectedId) {
                  return st.copyWith(checked: true);
                }
                return st;
              }).toList();
            }
            
            if (updatedSubTasks.every((st) => st.checked)) {
              parentShouldBeChecked = true;
              completionTime = DateTime.now();
            }
          } else {
            parentShouldBeChecked = true;
            completionTime = DateTime.now();
          }
          
          final updatedTask = task.copyWith(
            subTasks: updatedSubTasks,
            checked: parentShouldBeChecked,
            completionTime: completionTime,
          );
          activityService.updateTask(updatedTask);
        }
      }).catchError((e) {
        debugPrint('Error updating focus task check: $e');
      });
    }

    if (!trackSession) return;
    final minutes = totalSeconds ~/ 60;
    final String displayName = activity!.name;

    // Use JournalLogger interface to decouple from notes_module
    try {
      _getIt<JournalLogger>().createEntry(
        title: 'Completed Pomodoro Session',
        body: 'Successfully completed a $minutes-minute Pomodoro focus session on "$displayName".',
        category: activity!.symbolValue ?? '🎯',
        metadata: {'tags': ['FocusSession', 'Pomodoro', displayName]},
      );
    } catch (e) {
      debugPrint('JournalLogger not registered or failed: $e');
    }
  }

  void _showBackgroundNotifications() async {
    if (activity == null || secondsRemaining <= 0) return;

    String startTimeFormatted = '';
    if (startTime != null) {
      startTimeFormatted = ' (${DateFormat.jm().format(startTime!)})';
    }

    final title = '${isRunning ? 'Focusing' : 'Paused'}: ${activity!.name}$startTimeFormatted';

    try {
      if (isRunning) {
        await NotificationService.showSessionTimerNotification(
          title: title,
          subtitle: 'Session is running in the background.',
          remainingSeconds: secondsRemaining,
        );
      } else {
        await NotificationService.showSessionPausedNotification(
          title: title,
          subtitle: 'Session is paused.',
          remainingSeconds: secondsRemaining,
        );
      }
    } catch (e) {
      debugPrint('Error showing background notifications: $e');
    }
  }

  void _cancelBackgroundNotifications() async {
    try {
      await NotificationService.dismissSessionTimerNotification();
      final plugin = FlutterLocalNotificationsPlugin();
      await plugin.cancel(8888);
      await plugin.cancel(8889);
    } catch (e) {
      debugPrint('Error cancelling background notifications: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (activity != null) {
      if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
        _showBackgroundNotifications();
      } else if (state == AppLifecycleState.resumed) {
        _cancelBackgroundNotifications();
        
        final activeSession = await CacheService().getActivePomodoroSession();
        if (activeSession != null) {
          final running = activeSession['isRunning'] as bool? ?? false;
          final endTimestamp = activeSession['endTimestamp'] as int? ?? 0;
          final savedSeconds = activeSession['secondsRemaining'] as int? ?? 0;
          final now = DateTime.now().millisecondsSinceEpoch;

          isRunning = running;
          isRunningNotifier.value = running;
          if (isRunning) {
            final remaining = ((endTimestamp - now) / 1000).round();
            secondsRemaining = remaining;
            secondsNotifier.value = remaining;
            if (secondsRemaining <= 0) {
              secondsRemaining = 0;
              secondsNotifier.value = 0;
              isRunning = false;
              isRunningNotifier.value = false;
              _timer?.cancel();
              _handleSessionComplete();
            } else {
              _timer?.cancel();
              _startTimer();
            }
          } else {
            secondsRemaining = savedSeconds;
            secondsNotifier.value = savedSeconds;
            _timer?.cancel();
          }
        }
      }
    }
  }
}
