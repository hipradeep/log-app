import 'package:get_it/get_it.dart';
import 'activity_service.dart';
import 'check_in_service.dart';
import 'budget_service.dart';
import 'fasting_service.dart';
import 'hour_log_service.dart';
import 'notification_service.dart';
import 'udhar_service.dart';
import 'url_blocker_service.dart';
import 'water_service.dart';

final GetIt getIt = GetIt.instance;

void setupLocator() {
  getIt.registerLazySingleton<ActivityService>(() => ActivityService());
  getIt.registerLazySingleton<CheckInService>(() => CheckInService());
  getIt.registerLazySingleton<BudgetService>(() => BudgetService());
  getIt.registerLazySingleton<FastingService>(() => FastingService());
  getIt.registerLazySingleton<HourLogService>(() => HourLogService());
  getIt.registerLazySingleton<NotificationService>(() => NotificationService());
  getIt.registerLazySingleton<UdharService>(() => UdharService());
  getIt.registerLazySingleton<UrlBlockerService>(() => UrlBlockerService());
  getIt.registerLazySingleton<WaterService>(() => WaterService());
}
