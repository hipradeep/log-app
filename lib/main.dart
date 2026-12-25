import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:log/core/core_ui.dart';
import 'package:log/core/core_services.dart';
import 'package:log/modules/notes_module.dart';
import 'package:log/modules/expenses_module.dart';
import 'package:log/modules/pomodoro_module.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/splash_screen.dart';
import 'controllers/theme_controller.dart';

import 'services/notification_service.dart';
import 'services/water_notification_sync.dart';
import 'services/activity_notification_sync.dart';
import 'services/home_widget_service.dart';
import 'services/service_locator.dart';
import 'services/navigation_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Capture Flutter framework errors (e.g. layout, widget build errors)
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    // CrashReportingService.logCrash(details.exception, details.stack); // Temporarily disabled
  };

  // Capture asynchronous and Dart zone-level errors
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    // CrashReportingService.logCrash(error, stack); // Temporarily disabled
    return false; // Let the error print to console normally
  };

  setupLocator();

  // Initialize and register modules
  await ModuleRegistry.register(NotesModule());
  await ModuleRegistry.register(ExpensesModule());
  await ModuleRegistry.register(PomodoroModule());

  // Initialize Firebase (fails gracefully if google-services.json is a dummy)
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint("Firebase initialization failed/bypassed: $e");
  }

  final initialWidgetAction = await HomeWidgetService.peekInitialWidgetAction();

  runApp(MyApp(skipSplash: initialWidgetAction != null));

  // Non-essential services initialization runs asynchronously in the background
  _initBackgroundServices();
}

void _initBackgroundServices() {
  Future.microtask(() async {
    // Deactivate finished activities and resume due paused activities on startup
    try {
      final activityService = getIt<ActivityService>();
      await activityService.deactivateFinishedActivities();
      await activityService.resumeDuePausedActivities();
    } catch (e) {
      debugPrint("Failed to sync activity statuses on startup: $e");
    }

    // Initialize Notification Service for banner reminders
    try {
      await NotificationService.init();
    } catch (e) {
      debugPrint("Failed to initialize Notification Service: $e");
    }

    // Restore the daily journal reminder if it was enabled previously.
    try {
      if (await CacheService().getDailyReminder()) {
        await NotificationService.scheduleDailyNotification(
          id: 999,
          title: 'Daily Journal Reminder 📝',
          body: 'Time to record your daily thoughts and update your log!',
          timeString: '09:00 PM',
          skipPermissionCheck: true,
        );
      }
    } catch (e) {
      debugPrint("Failed to restore daily reminder: $e");
    }

    // Start the global water reminder scheduler (independent of which
    // screens are open).
    try {
      WaterNotificationSync.init();
    } catch (e) {
      debugPrint("Failed to init WaterNotificationSync: $e");
    }

    // Start syncing activities/subtasks with native local notifications
    try {
      ActivityNotificationSync.init();
    } catch (e) {
      debugPrint("Failed to init ActivityNotificationSync: $e");
    }
  });
}

class MyApp extends StatefulWidget {
  final bool skipSplash;

  const MyApp({super.key, this.skipSplash = false});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  late final ThemeController _themeController;

  Brightness get _platformBrightness =>
      WidgetsBinding.instance.platformDispatcher.platformBrightness;

  Brightness get _resolvedBrightness {
    switch (_themeController.themeMode) {
      case ThemeMode.dark:
        return Brightness.dark;
      case ThemeMode.light:
        return Brightness.light;
      case ThemeMode.system:
        return _platformBrightness;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _themeController = ThemeController();
    _themeController.addListener(_onThemeChanged);
    _applySystemUiStyle(isDark: _resolvedBrightness == Brightness.dark);
  }

  @override
  void didChangePlatformBrightness() {
    _onThemeChanged();
  }

  void _onThemeChanged() {
    _applySystemUiStyle(isDark: _resolvedBrightness == Brightness.dark);
    if (mounted) setState(() {});
  }

  void _applySystemUiStyle({required bool isDark}) {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
    ));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _themeController.removeListener(_onThemeChanged);
    _themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Resolve brightness from ThemeMode (system/light/dark) and sync the
    // global theme state before building MaterialApp.
    final resolvedBrightness = _resolvedBrightness;
    final resolvedDark = resolvedBrightness == Brightness.dark;

    AppTheme.activeThemeType = resolvedDark ? AppThemeType.dark : AppThemeType.light;
    AppTheme.isDark = resolvedDark;

    return AppProvider<ThemeController>(
      notifier: _themeController,
      child: MaterialApp(
        navigatorKey: NavigationService.navigatorKey,
        title: 'LOG',
        debugShowCheckedModeBanner: false,
        themeMode: _themeController.themeMode,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        home: widget.skipSplash
            ? const MainNavigationScreen()
            : const SplashScreen(),
      ),
    );
  }
}
