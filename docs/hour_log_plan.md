# Plan: Unified Hour Log (`log_app_firebase`)

Add an **Hour Log** feature to track time spent across **Manual Logs** (e.g., *Study 3h*), **App Usage** (e.g., *Scroll / YouTube / Instagram 1h*), and **Focus Logs** (Pomodoro sessions). By default, logging hours counts **backward from the current time** (`End = now`, `Start = now - duration`), while allowing both **Start** and **End** date/times to be edited freely.

---

## 1. Storage Architecture (Separate Domain Collections)

For long-term scalability and lower Firestore read costs:
- Store **Manual Hour Logs** and **App Usage** in a dedicated **`hour_logs`** Firestore collection.
- Keep existing collections (`checkins`, `water_logs`, `fasting_logs`, `pomodoro_sessions`) separate.
- Merge `pomodoro_sessions` (Focus) with `hour_logs` in memory inside `HourLogController` so past and future focus sessions appear in the Hour Log timeline without duplicate writes.

---

## 2. Data Model & Firestore Service

- **Model**: `lib/models/hour_log_entry.dart` (`HourLogEntry`)
  - Fields:
    - `id` (`String`)
    - `label` (`String` — e.g. `'Study'`, `'Scroll'`, `'YouTube'`, `'Instagram'`, `'Focus'`, or custom)
    - `source` (`String` — `'manual'`, `'app_usage'`, or `'focus'`)
    - `appName` (`String?` — optional app name when `source == 'app_usage'`)
    - `activityId` (`String?` — optional linked activity ID when `source == 'focus'`)
    - `startTime` (`DateTime`)
    - `endTime` (`DateTime`)
    - `note` (`String?`, optional)
  - Computed getters:
    - `Duration get duration => endTime.difference(startTime);`
    - `int get durationMinutes => duration.inMinutes;`
    - `double get durationHours => duration.inMinutes / 60.0;`
  - Methods: `toFirestore()`, `fromFirestore(DocumentSnapshot)`, `copyWith(...)`.
- **Service**: `lib/services/hour_log_service.dart` (`HourLogService`)
  - Firestore collection: `hour_logs`
  - `Stream<List<HourLogEntry>> getHourLogsStream()` (ordered by `endTime` descending)
  - `Future<void> addHourLog(HourLogEntry entry)`
  - `Future<void> updateHourLog(HourLogEntry entry)`
  - `Future<void> deleteHourLog(String id)`
- **DI Registration**: Register `HourLogService` in `lib/services/service_locator.dart`.

---

## 3. Controller (`lib/controllers/hour_log_controller.dart`)

- `HourLogController extends ChangeNotifier`
  - Subscribes to `HourLogService.getHourLogsStream()` and `PomodoroHistoryService.watchSessionsSince(...)` (converting completed `PomodoroSessionRecord`s to read-only `HourLogEntry` items with `source: 'focus'`), cancelling both subscriptions in `dispose()`.
  - Exposes:
    - `logs` (`List<HourLogEntry>`)
    - `selectedSource` (`'all'`, `'focus'`, `'app_usage'`, `'manual'`)
    - `filteredLogs` / `todayLogs` (pre-computed on stream/filter changes — no `.where()`/`.sort()` in `build()`)
    - `todayTotalMinutes` / `todayTotalHours`
    - `todayMinutesByLabel` (`Map<String, int>`) & `todayMinutesBySource` (`Map<String, int>`)
    - `recentLabels` (`List<String>`) — quick-pick suggestions from history + defaults (`Study`, `Scroll`, `Work`, `Reading`, `YouTube`, `Instagram`)

---

## 4. Log / Edit Hours Sheet (`lib/widgets/log_hours_sheet.dart`)

Modal bottom sheet (`GlassModalSheet`-styled) for creating or editing an `HourLogEntry`:

1. **Source Selector**:
   - Uniform `34px`-tall chips: **Manual**, **App Usage**.
2. **Activity / App / Label Selector**:
   - Quick-pick chips tailored to the selected source (`Study`, `Work`, `Reading` for Manual; `Scroll`, `YouTube`, `Instagram` for App Usage) + compact text field for any custom label/app name.
3. **Duration Presets (Backward from `End`)**:
   - Uniform `34px`-tall chips: `30m`, `1h`, `2h`, `3h`, `4h`.
   - Selecting a preset sets `startTime = endTime.subtract(duration)` (with `endTime` defaulting to `DateTime.now()`).
4. **Editable `Start` & `End` Date/Time Row**:
   - **Start ✎**: Opens `showDatePicker` + `showTimePicker`. Updating `startTime` keeps `endTime` fixed and recalculates duration (validates `startTime < endTime`).
   - **End ✎**: Opens `showDatePicker` + `showTimePicker` (defaults to current time `now`). Updating `endTime` recalculates duration (validates `endTime > startTime`).
   - Live duration readout pill in the center (e.g., `3h 00m`).
5. **Save / Delete**:
   - Saves to `HourLogService` (`addHourLog` or `updateHourLog`); existing entries also show a Delete action.

---

## 5. Hour Log Screen & Monthly Calendar (`lib/screens/hour_log_screen.dart`)

Using the compact `study_log` design pattern (`20px` horizontal padding, `AppTheme.surface(context)` cards):

- **Source Filter Chips**: Uniform `34px`-tall chips (`All`, `Focus`, `App Usage`, `Manual`).
- **Today Summary Card**: Total hours logged today + breakdown pills by source/label (e.g., `Focus · 2h`, `Study · 3h`, `App Usage · 1h`).
- **Today / Recent Entries List**: Compact `CompactListItem`-style rows showing source/label icon, title, `Start – End` time range (`8:00 AM – 11:00 AM`), and duration badge (`3h 00m`). Tapping manual/app-usage rows opens `LogHoursSheet` to edit `Start`/`End`/label/source.
- **THIS MONTH Calendar + View All Months**:
  - Reuses `ActivityMonthCalendarCard` and a dedicated `HourLogHistoryMonthsScreen` (`lib/screens/hour_log_history_months_screen.dart`) matching `WaterLogScreen` and `FastingScreen`.
- **FAB**: `+ Log Hours` opens `LogHoursSheet` with `End = DateTime.now()` and `Start = now - 1h` by default.

---

## 6. Navigation & Quick Access

- **Drawer Menu**: Add **Hour Log** (`Icons.schedule_rounded`) in `lib/screens/main_navigation_screen.dart` under Tools.
- **Quick Actions (Optional)**: Add `'Hour Log'` to `lib/screens/manage_quick_actions_screen.dart` and `lib/widgets/dashboard_quick_actions.dart` showing today's total logged hours.
