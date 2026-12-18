import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/activity.dart';
import '../models/day_plan_item.dart';
import '../services/activity_service.dart';
import '../services/day_plan_service.dart';
import '../services/service_locator.dart';

class DayPlannerController extends ChangeNotifier {
  final ActivityService _activityService;
  final DayPlanService _dayPlanService;
  final DateTime today;

  StreamSubscription<List<Activity>>? _activitiesSub;
  StreamSubscription<List<DayPlanItem>>? _planItemsSub;
  StreamSubscription<List<DayPlanItem>>? _dueItemsSub;

  List<Activity> _allActivities = const [];
  List<DayPlanItem> _planItems = const [];
  List<DayPlanItem> _dueItems = const [];

  // Cached view lists (computed once per stream update, never in build)
  List<Activity> _todayActivities = const [];
  Set<String> _placedActivityIds = const {};
  List<DayPlanItem> _highItems = const [];
  List<DayPlanItem> _mediumItems = const [];
  List<DayPlanItem> _lowItems = const [];
  DayPlanPriority _selectedPriority = DayPlanPriority.high;

  DayPlannerController({
    ActivityService? activityService,
    DayPlanService? dayPlanService,
    DateTime? date,
  })  : _activityService = activityService ?? getIt<ActivityService>(),
        _dayPlanService = dayPlanService ?? DayPlanService(),
        today = _normalizeDate(date ?? DateTime.now()) {
    _initStreams();
  }

  static DateTime _normalizeDate(DateTime d) => DateTime(d.year, d.month, d.day);

  List<Activity> get todayActivities => _todayActivities;
  Set<String> get placedActivityIds => _placedActivityIds;
  List<DayPlanItem> get dueItems => _dueItems;
  List<DayPlanItem> get highItems => _highItems;
  List<DayPlanItem> get mediumItems => _mediumItems;
  List<DayPlanItem> get lowItems => _lowItems;
  DayPlanPriority get selectedPriority => _selectedPriority;

  void selectPriority(DayPlanPriority priority) {
    if (_selectedPriority == priority) return;
    _selectedPriority = priority;
    notifyListeners();
  }

  void _initStreams() {
    _activitiesSub = _activityService.getActivitiesStream().listen((activities) {
      _allActivities = activities;
      _recomputeActivities();
      notifyListeners();
    });

    _planItemsSub = _dayPlanService.getItemsForDateStream(today).listen((items) {
      _planItems = items;
      _recomputePlanBuckets();
      notifyListeners();
    });

    _dueItemsSub = _dayPlanService.getDueCustomItemsStream(today).listen((items) {
      _dueItems = items;
      notifyListeners();
    });
  }

  bool _isScheduledForToday(Activity a) {
    if (!a.isActive) return false;
    if (a.startDate != null) {
      final start = _normalizeDate(a.startDate!);
      if (today.isBefore(start)) return false;
    }
    if (a.endDate != null) {
      final end = _normalizeDate(a.endDate!);
      if (today.isAfter(end)) return false;
    }
    if (a.repeatDays.isEmpty) return true;
    return a.repeatDays.contains(today.weekday);
  }

  void _recomputeActivities() {
    _todayActivities = _allActivities.where(_isScheduledForToday).toList();
  }

  void _recomputePlanBuckets() {
    final placed = <String>{};
    final high = <DayPlanItem>[];
    final medium = <DayPlanItem>[];
    final low = <DayPlanItem>[];

    for (final item in _planItems) {
      if (item.activityId != null) {
        placed.add(item.activityId!);
      }
      switch (item.priority) {
        case DayPlanPriority.high:
          high.add(item);
          break;
        case DayPlanPriority.medium:
          medium.add(item);
          break;
        case DayPlanPriority.low:
          low.add(item);
          break;
      }
    }

    _placedActivityIds = placed;
    _highItems = high;
    _mediumItems = medium;
    _lowItems = low;
  }

  Future<void> addNewTask(String title) async {
    await _dayPlanService.addItem(
      title: title,
      priority: _selectedPriority,
      date: today,
    );
  }

  Future<void> handleDrop(Object data, DayPlanPriority targetPriority) async {
    if (data is Activity) {
      await _dayPlanService.addItem(
        title: data.name,
        priority: targetPriority,
        date: today,
        activityId: data.id,
        symbolValue: data.symbolValue,
      );
    } else if (data is DayPlanItem) {
      final todayKey = DayPlanService.formatDateKey(today);
      if (data.dateKey != todayKey || data.priority != targetPriority) {
        await _dayPlanService.reprioritizeItem(data.id, targetPriority, today);
      }
    }
  }

  Future<void> deleteItem(String id) => _dayPlanService.deleteItem(id);

  @override
  void dispose() {
    _activitiesSub?.cancel();
    _planItemsSub?.cancel();
    _dueItemsSub?.cancel();
    super.dispose();
  }
}
