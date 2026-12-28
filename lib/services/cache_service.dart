import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/reminder_item.dart';

class CacheService {
  static final CacheService _instance = CacheService._internal();
  factory CacheService() => _instance;
  CacheService._internal();

  final StreamController<List<String>> _quickActionsController = StreamController<List<String>>.broadcast();
  Stream<List<String>> get quickActionsStream => _quickActionsController.stream;

  final StreamController<void> _cacheResetController = StreamController<void>.broadcast();
  Stream<void> get onCacheReset => _cacheResetController.stream;

  File? _cacheFile;
  Future<void> _ioChain = Future<void>.value();

  Future<T> _serialized<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _ioChain = _ioChain.then((_) async {
      try {
        completer.complete(await action());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<File> get _file async {
    if (_cacheFile != null) return _cacheFile!;
    final directory = await getApplicationDocumentsDirectory();
    _cacheFile = File('${directory.path}/app_cache.json');
    return _cacheFile!;
  }

  Future<Map<String, dynamic>> _readCacheRaw() async {
    try {
      final file = await _file;
      if (!await file.exists()) {
        return {};
      }
      final contents = await file.readAsString();
      if (contents.trim().isEmpty) return {};
      return jsonDecode(contents) as Map<String, dynamic>;
    } catch (e) {
      return {};
    }
  }

  Future<Map<String, dynamic>> _readCache() => _serialized(_readCacheRaw);

  Future<void> _writeCache(Map<String, dynamic> data) => _serialized(() async {
        try {
          final file = await _file;
          await file.writeAsString(jsonEncode(data), flush: true);
        } catch (e) {
          // Ignore write errors
        }
      });

  Future<void> saveSelectedTab(int index) async {
    final cache = await _readCache();
    cache['selected_management_tab'] = index;
    await _writeCache(cache);
  }

  Future<int> getSelectedTab() async {
    final cache = await _readCache();
    return cache['selected_management_tab'] as int? ?? 0;
  }

  Future<void> saveUserName(String name) async {
    final cache = await _readCache();
    cache['user_name'] = name;
    await _writeCache(cache);
  }

  Future<String> getUserName() async {
    final cache = await _readCache();
    return cache['user_name'] as String? ?? 'Pradeep';
  }

  Future<void> saveUserAvatar(String avatar) async {
    final cache = await _readCache();
    cache['user_avatar'] = avatar;
    await _writeCache(cache);
  }

  Future<String> getUserAvatar() async {
    final cache = await _readCache();
    return cache['user_avatar'] as String? ?? '🦁';
  }

  Future<void> saveDailyReminder(bool enabled) async {
    final cache = await _readCache();
    cache['daily_reminder'] = enabled;
    await _writeCache(cache);
  }

  Future<bool> getDailyReminder() async {
    final cache = await _readCache();
    return cache['daily_reminder'] as bool? ?? false;
  }

  Future<void> savePermissionSkipped(bool skipped) async {
    final cache = await _readCache();
    cache['permission_skipped'] = skipped;
    await _writeCache(cache);
  }

  Future<bool> getPermissionSkipped() async {
    final cache = await _readCache();
    return cache['permission_skipped'] as bool? ?? false;
  }

  Future<void> saveWaterReminderTimes(List<String> times) async {
    final cache = await _readCache();
    cache['water_reminder_times'] = times;
    await _writeCache(cache);
  }

  Future<List<String>> getWaterReminderTimes() async {
    final cache = await _readCache();
    final list = cache['water_reminder_times'] as List<dynamic>?;
    if (list != null) {
      return list.map((e) => e.toString()).toList();
    }
    return [];
  }

  Future<void> saveQuickActions(List<String> actions) async {
    final cache = await _readCache();
    cache['quick_actions'] = actions;
    await _writeCache(cache);
    _quickActionsController.add(actions);
  }

  Future<List<String>> getQuickActions() async {
    final cache = await _readCache();
    final list = cache['quick_actions'] as List<dynamic>?;
    if (list != null) {
      final actions = list.map((e) => e.toString()).toList();
      bool updated = false;
      if (!actions.contains('Add transaction')) {
        actions.add('Add transaction');
        updated = true;
      }
      if (!actions.contains('Day planner')) {
        actions.add('Day planner');
        updated = true;
      }
      if (!actions.contains('Priority planner')) {
        actions.add('Priority planner');
        updated = true;
      }
      if (updated) {
        await saveQuickActions(actions);
      }
      return actions;
    }
    return ['Focus 25m', 'Water 250ml', 'New note', 'Add transaction', 'Day planner', 'Priority planner'];
  }

  Future<void> clearAllCache() async {
    try {
      final file = await _file;
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      // Ignore
    }
    _cacheResetController.add(null);
  }

  Future<void> saveThemeMode(String mode) async {
    final cache = await _readCache();
    cache['theme_mode'] = mode;
    await _writeCache(cache);
  }

  Future<String?> getThemeMode() async {
    final cache = await _readCache();
    return cache['theme_mode'] as String?;
  }

  Future<void> saveNotesGridView(bool isGrid) async {
    final cache = await _readCache();
    cache['notes_grid_view'] = isGrid;
    await _writeCache(cache);
  }

  Future<bool> getNotesGridView() async {
    final cache = await _readCache();
    return cache['notes_grid_view'] as bool? ?? true;
  }

  Future<void> saveShowHiddenNotes(bool showHidden) async {
    final cache = await _readCache();
    cache['notes_show_hidden'] = showHidden;
    await _writeCache(cache);
  }

  Future<bool> getShowHiddenNotes() async {
    final cache = await _readCache();
    return cache['notes_show_hidden'] as bool? ?? false;
  }

  Future<void> saveExpenseCategories(List<Map<String, dynamic>> categories) async {
    final cache = await _readCache();
    cache['expense_categories'] = categories;
    await _writeCache(cache);
  }

  Future<void> savePaymentModes(List<Map<String, dynamic>> modes) async {
    final cache = await _readCache();
    cache['payment_modes'] = modes;
    await _writeCache(cache);
  }

  Future<List<Map<String, dynamic>>> getPaymentModes() async {
    final cache = await _readCache();
    final list = cache['payment_modes'] as List<dynamic>?;
    if (list != null) {
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    final defaults = [
      {'label': 'Cash', 'icon': 'attach_money_rounded', 'color': 0xFF4CAF50, 'count': 0},
      {'label': 'PNB', 'icon': 'account_balance_rounded', 'color': 0xFF880E4F, 'count': 0},
      {'label': 'ICICI', 'icon': 'account_balance_rounded', 'color': 0xFFFF6D00, 'count': 0},
      {'label': 'SBI', 'icon': 'account_balance_rounded', 'color': 0xFF0288D1, 'count': 0},
      {'label': 'CBI', 'icon': 'account_balance_rounded', 'color': 0xFF00C853, 'count': 0},
      {'label': 'HDFC CC', 'icon': 'credit_card_rounded', 'color': 0xFF0D47A1, 'count': 0},
      {'label': 'AXIS CC', 'icon': 'credit_card_rounded', 'color': 0xFF800020, 'count': 0},
      {'label': 'IDFC CC', 'icon': 'credit_card_rounded', 'color': 0xFFD50000, 'count': 0},
      {'label': 'Wallet', 'icon': 'account_balance_wallet_rounded', 'color': 0xFF7C4DFF, 'count': 0},
      {'label': 'Net Banking', 'icon': 'language_rounded', 'color': 0xFF0097A7, 'count': 0},
    ];
    await savePaymentModes(defaults);
    return defaults;
  }

  Future<void> incrementPaymentModeCount(String label) async {
    final modes = await getPaymentModes();
    bool found = false;
    for (var m in modes) {
      if (m['label'].toString().toLowerCase() == label.toLowerCase()) {
        m['count'] = (m['count'] as int? ?? 0) + 1;
        found = true;
        break;
      }
    }
    if (!found) {
      modes.add({
        'label': label,
        'icon': 'payment_rounded',
        'color': 0xFF9E9E9E,
        'count': 1,
      });
    }
    await savePaymentModes(modes);
  }

  Future<List<Map<String, dynamic>>> getExpenseCategories() async {
    final cache = await _readCache();
    final list = cache['expense_categories'] as List<dynamic>?;
    if (list != null) {
      final categories = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final hasReceive = categories.any((cat) => cat['label'].toString().toLowerCase() == 'receive');
      if (hasReceive) {
        categories.removeWhere((cat) => cat['label'].toString().toLowerCase() == 'receive');
        await saveExpenseCategories(categories);
      }
      return categories;
    }
    final defaults = [
      {'label': 'Grocery', 'icon': 'local_grocery_store_rounded', 'color': 0xFF4CAF50, 'count': 0},
      {'label': 'Fast Food', 'icon': 'fastfood_rounded', 'color': 0xFFFF9800, 'count': 0},
      {'label': 'Supplements', 'icon': 'medication_rounded', 'color': 0xFF009688, 'count': 0},
      {'label': 'Meals', 'icon': 'restaurant_rounded', 'color': 0xFFD84315, 'count': 0},
      {'label': 'Drinks', 'icon': 'local_bar_rounded', 'color': 0xFF00BCD4, 'count': 0},
      {'label': 'Travel', 'icon': 'flight_rounded', 'color': 0xFF3F51B5, 'count': 0},
      {'label': 'Care', 'icon': 'favorite_rounded', 'color': 0xFFFF4081, 'count': 0},
      {'label': 'Home', 'icon': 'home_rounded', 'color': 0xFF607D8B, 'count': 0},
      {'label': 'Bills', 'icon': 'receipt_long_rounded', 'color': 0xFFFF5252, 'count': 0},
      {'label': 'Timepass', 'icon': 'sports_esports_rounded', 'color': 0xFF9C27B0, 'count': 0},
      {'label': 'Transfer', 'icon': 'compare_arrows_rounded', 'color': 0xFF2196F3, 'count': 0},
      {'label': 'QuickMart', 'icon': 'storefront_rounded', 'color': 0xFF7C4DFF, 'count': 0},
      {'label': 'Shopping', 'icon': 'shopping_bag_rounded', 'color': 0xFFE91E63, 'count': 0},
      {'label': 'Other', 'icon': 'more_horiz_rounded', 'color': 0xFF9E9E9E, 'count': 0},
    ];
    await saveExpenseCategories(defaults);
    return defaults;
  }

  Future<void> incrementCategoryCount(String label) async {
    final categories = await getExpenseCategories();
    bool found = false;
    for (var cat in categories) {
      if (cat['label'].toString().toLowerCase() == label.toLowerCase()) {
        cat['count'] = (cat['count'] as int? ?? 0) + 1;
        found = true;
        break;
      }
    }
    // If it's a custom category not in default cache but passed anyway
    if (!found) {
      categories.add({
        'label': label,
        'icon': 'more_horiz_rounded',
        'color': 0xFF9E9E9E,
        'count': 1,
      });
    }
    await saveExpenseCategories(categories);
  }

  Future<void> saveReminders(List<ReminderItem> reminders) async {
    final cache = await _readCache();
    cache['reminders'] = reminders.map((r) => {
      'title': r.title,
      'time': r.time,
      'isActive': r.isActive,
    }).toList();
    await _writeCache(cache);
  }

  Future<List<ReminderItem>> getReminders() async {
    final cache = await _readCache();
    final list = cache['reminders'] as List<dynamic>?;
    if (list != null) {
      return list.map((e) {
        final map = e as Map<String, dynamic>;
        return ReminderItem(
          title: map['title'] as String? ?? '',
          time: map['time'] as String? ?? '',
          isActive: map['isActive'] as bool? ?? true,
        );
      }).toList();
    }
    return [
      ReminderItem(title: 'Drink water', time: '08:00 AM', isActive: true),
      ReminderItem(title: 'Gym session', time: '06:00 PM', isActive: false),
      ReminderItem(title: 'Take vitamins', time: '09:00 PM', isActive: true),
    ];
  }

  Future<void> saveScheduledActivityIds(List<String> ids) async {
    final cache = await _readCache();
    cache['scheduled_activity_ids'] = ids;
    await _writeCache(cache);
  }

  Future<List<String>> getScheduledActivityIds() async {
    final cache = await _readCache();
    final list = cache['scheduled_activity_ids'] as List<dynamic>?;
    if (list != null) {
      return list.map((e) => e.toString()).toList();
    }
    return [];
  }

  Future<void> saveSnoozedReminders(Map<String, String> snoozes) async {
    final cache = await _readCache();
    cache['snoozed_reminders'] = snoozes;
    await _writeCache(cache);
  }

  Future<Map<String, String>> getSnoozedReminders() async {
    final cache = await _readCache();
    final map = cache['snoozed_reminders'] as Map<dynamic, dynamic>?;
    if (map != null) {
      return map.map((key, value) => MapEntry(key.toString(), value.toString()));
    }
    return {};
  }

  /// Check if a notification action was already triggered within the last 3 seconds
  Future<bool> isDuplicateAction(int? notificationId, String actionId) async {
    if (notificationId == null) return false;
    final cache = await _readCache();
    final now = DateTime.now().millisecondsSinceEpoch;

    // Purge action records older than 10 seconds to avoid cache bloat
    final Map<String, dynamic> cleanCache = {};
    cache.forEach((key, value) {
      if (key.startsWith('last_action_')) {
        if (value is int && now - value < 10000) {
          cleanCache[key] = value;
        }
      } else {
        cleanCache[key] = value;
      }
    });

    final uniqueKey = 'last_action_${notificationId}_$actionId';
    final lastProcessed = cleanCache[uniqueKey] as int? ?? 0;
    if (now - lastProcessed < 3000) {
      return true;
    }

    cleanCache[uniqueKey] = now;
    await _writeCache(cleanCache);
    return false;
  }

  Future<void> saveBudgetCategories(List<String> categories) async {
    final cache = await _readCache();
    cache['budget_categories'] = categories;
    await _writeCache(cache);
  }

  Future<List<String>> getBudgetCategories() async {
    final cache = await _readCache();
    final list = cache['budget_categories'] as List<dynamic>?;
    if (list != null) {
      return list.map((e) => e.toString()).toList();
    }
    final defaults = ['Expenses', 'Salary', 'Travel', 'Earning'];
    await saveBudgetCategories(defaults);
    return defaults;
  }

  Future<void> addBudgetCategory(String category) async {
    final categories = await getBudgetCategories();
    final normalized = category.trim();
    if (normalized.isEmpty) return;
    
    final exists = categories.any((c) => c.toLowerCase() == normalized.toLowerCase());
    if (!exists) {
      categories.add(normalized);
      await saveBudgetCategories(categories);
    }
  }

  Future<void> saveLastUsedBudgetId(String budgetId) async {
    final normalized = budgetId.trim();
    if (normalized.isEmpty) return;
    final cache = await _readCache();
    cache['last_used_budget_id'] = normalized;
    await _writeCache(cache);
  }

  Future<String?> getLastUsedBudgetId() async {
    final cache = await _readCache();
    final id = cache['last_used_budget_id'] as String?;
    if (id == null || id.trim().isEmpty) return null;
    return id.trim();
  }

  Future<void> savePresetDuration(String presetName, int durationMinutes) async {
    final cache = await _readCache();
    final Map<String, dynamic> presetDurations = Map<String, dynamic>.from(cache['preset_durations'] as Map? ?? {});
    presetDurations[presetName.toLowerCase()] = durationMinutes;
    cache['preset_durations'] = presetDurations;
    await _writeCache(cache);
  }

  Future<int> getPresetDuration(String presetName, int defaultMinutes) async {
    final cache = await _readCache();
    final Map<String, dynamic> presetDurations = Map<String, dynamic>.from(cache['preset_durations'] as Map? ?? {});
    return presetDurations[presetName.toLowerCase()] as int? ?? defaultMinutes;
  }

  Future<void> saveCustomPresets(List<Map<String, dynamic>> presets) async {
    final cache = await _readCache();
    cache['pomodoro_custom_presets'] = presets;
    await _writeCache(cache);
  }

  Future<List<Map<String, dynamic>>> getCustomPresets() async {
    final cache = await _readCache();
    final list = cache['pomodoro_custom_presets'] as List<dynamic>?;
    if (list != null) {
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return [];
  }

  Future<void> saveActivePomodoroSession(Map<String, dynamic> session) async {
    final cache = await _readCache();
    cache['active_pomodoro_session'] = session;
    await _writeCache(cache);
  }

  Future<Map<String, dynamic>?> getActivePomodoroSession() async {
    final cache = await _readCache();
    final session = cache['active_pomodoro_session'];
    if (session != null) {
      return Map<String, dynamic>.from(session as Map);
    }
    return null;
  }

  Future<void> clearActivePomodoroSession() async {
    final cache = await _readCache();
    cache.remove('active_pomodoro_session');
    await _writeCache(cache);
  }

  Future<void> savePomodoroReadyPreferences(Map<String, bool> preferences) async {
    final cache = await _readCache();
    cache['pomodoro_ready_preferences'] = preferences;
    await _writeCache(cache);
  }

  Future<Map<String, bool>> getPomodoroReadyPreferences() async {
    final cache = await _readCache();
    final raw = cache['pomodoro_ready_preferences'];
    if (raw is Map) {
      return raw.map((key, value) => MapEntry(key.toString(), value == true));
    }
    return {};
  }

  Future<void> saveHasSeenWelcome(bool seen) async {
    await _serialized(() async {
      final cache = await _readCacheRaw();
      cache['has_seen_welcome'] = seen;
      final file = await _file;
      await file.writeAsString(jsonEncode(cache), flush: true);
    });
  }

  Future<bool> getHasSeenWelcome() async {
    final cache = await _readCache();
    final explicit = cache['has_seen_welcome'] as bool?;
    if (explicit != null) return explicit;
    // If existing user settings are present, do not send them back to WelcomeScreen
    if (cache.containsKey('user_name') ||
        cache.containsKey('theme_type') ||
        cache.containsKey('quick_actions')) {
      unawaited(saveHasSeenWelcome(true));
      return true;
    }
    return false;
  }

  Future<Map<String, int>> getHourLabelCounts() async {
    final cache = await _readCache();
    final raw = cache['hour_label_counts'];
    if (raw is Map) {
      return raw.map(
        (key, value) => MapEntry(
          key.toString(),
          (value as num?)?.toInt() ?? 0,
        ),
      );
    }
    return {};
  }

  Future<void> incrementHourLabelCount(String label) async {
    final normalized = label.trim();
    if (normalized.isEmpty) return;
    await _serialized(() async {
      final cache = await _readCacheRaw();
      final raw = cache['hour_label_counts'];
      final counts = raw is Map
          ? Map<String, dynamic>.from(raw)
          : <String, dynamic>{};
      final existingKey = counts.keys.firstWhere(
        (k) => k.toLowerCase() == normalized.toLowerCase(),
        orElse: () => normalized,
      );
      final current = (counts[existingKey] as num?)?.toInt() ?? 0;
      counts[existingKey] = current + 1;
      cache['hour_label_counts'] = counts;
      final file = await _file;
      await file.writeAsString(jsonEncode(cache), flush: true);
    });
  }

  Future<List<Map<String, dynamic>>> getHourLogLabels() async {
    final cache = await _readCache();
    final raw = cache['hour_log_labels'];
    if (raw is List) {
      final list = raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (cache['hour_log_labels_social_seeded'] != true && list.isNotEmpty) {
        final existingLower = {
          for (final item in list)
            (item['label']?.toString() ?? '').trim().toLowerCase(),
        };
        const additions = <Map<String, dynamic>>[
          {'label': 'Call', 'icon': 'call_outlined', 'color': 0xFFEC4899},
          {'label': 'Walking', 'icon': 'directions_walk_rounded', 'color': 0xFF10B981},
          {'label': 'Friends', 'icon': 'groups_outlined', 'color': 0xFF3B82F6},
          {'label': 'Family', 'icon': 'family_restroom_rounded', 'color': 0xFFEF4444},
        ];
        bool changed = false;
        for (final entry in additions) {
          final key = (entry['label'] as String).toLowerCase();
          if (!existingLower.contains(key)) {
            list.add(Map<String, dynamic>.from(entry));
            existingLower.add(key);
            changed = true;
          }
        }
        await _serialized(() async {
          final fresh = await _readCacheRaw();
          if (changed) {
            fresh['hour_log_labels'] = list;
          }
          fresh['hour_log_labels_social_seeded'] = true;
          final file = await _file;
          await file.writeAsString(jsonEncode(fresh), flush: true);
        });
      }
      return list;
    }
    return [];
  }

  Future<void> saveHourLogLabels(List<Map<String, dynamic>> labels) async {
    await _serialized(() async {
      final cache = await _readCacheRaw();
      cache['hour_log_labels'] = labels;
      final file = await _file;
      await file.writeAsString(jsonEncode(cache), flush: true);
    });
  }

  Future<bool> getAppNotificationsEnabled() async {
    final cache = await _readCache();
    return cache['app_notifications_enabled'] as bool? ?? true;
  }

  Future<void> setAppNotificationsEnabled(bool enabled) async {
    await _serialized(() async {
      final cache = await _readCacheRaw();
      cache['app_notifications_enabled'] = enabled;
      final file = await _file;
      await file.writeAsString(jsonEncode(cache), flush: true);
    });
  }

  Future<Set<String>> getMutedActivityIds() async {
    final cache = await _readCache();
    final raw = cache['muted_activity_ids'];
    if (raw is List) {
      return raw.map((e) => e.toString()).toSet();
    }
    return <String>{};
  }

  Future<void> setMutedActivityIds(Set<String> ids) async {
    await _serialized(() async {
      final cache = await _readCacheRaw();
      cache['muted_activity_ids'] = ids.toList();
      final file = await _file;
      await file.writeAsString(jsonEncode(cache), flush: true);
    });
  }

  Future<Map<String, dynamic>> getUrlBlockerData() async {
    final cache = await _readCache();
    final raw = cache['url_blocker_data'];
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    return <String, dynamic>{};
  }

  Future<void> saveUrlBlockerData(Map<String, dynamic> data) async {
    await _serialized(() async {
      final cache = await _readCacheRaw();
      cache['url_blocker_data'] = data;
      final file = await _file;
      await file.writeAsString(jsonEncode(cache), flush: true);
    });
  }
}
