# Log App Firebase - Features & Workflows

Reference for the Firebase/online build of `log_app_firebase` (package `log`).
This build stores primary app data in Cloud Firestore and keeps preferences/session state locally via `CacheService`.

> Change history: `log_app_firebase/docs/change_log.txt` (append-only, updated on every change session).
> Update this file only when a feature/change is stable.

---

## 1. Architecture Overview

### Layers
| Layer | Location | Responsibility |
|---|---|---|
| Entry / bootstrap | `lib/main.dart` | Firebase init, service locator, module registration, theme/system UI, background sync startup |
| Navigation shell | `lib/screens/main_navigation_screen.dart` | 3 tabs + drawer, notification permission prompt, cache reset, about/review |
| UI screens | `lib/screens/` | One screen per feature area |
| Reusable UI | `lib/widgets/` | Shared sheets, cards, dialogs, graphs, pickers, calendar components |
| Controllers | `lib/controllers/` | `ChangeNotifier` state managers wired via `AppProvider<T>` |
| Domain services | `lib/services/` | Firestore CRUD/streams, notifications, reminders, widgets, exports, cache |
| Models | `lib/models/` | Dart entities with Firestore/JSON map conversion |
| Modules | `lib/modules/` | `AppModule` registrations (Notes, Expenses, Pomodoro) via `ModuleRegistry` |
| Design system | `lib/core/theme/` | Lavender Soft tokens (`AppColors`, `AppTheme`, spacing/radius/dimensions/typography/components) |
| Utilities | `lib/utils/` | Formatters, responsive helpers |

### Startup sequence (`main.dart`)
1. Initialize Flutter bindings and error handlers.
2. `setupLocator()` registers core services.
3. Register modules: `NotesModule`, `ExpensesModule`, `PomodoroModule`.
4. `Firebase.initializeApp()` (graceful debug log on failure).
5. Peek home-widget action; skip splash when launched by widget action.
6. Run app; background init:
   - `ActivityService.deactivateFinishedActivities()` and `resumeDuePausedActivities()`.
   - `NotificationService.init()`.
   - Restore daily journal reminder (id `999`, 09:00 PM) when enabled.
   - `WaterNotificationSync.init()`.
   - `ActivityNotificationSync.init()`.

### Theming
- `ThemeController` persists theme mode in `CacheService` and resolves system brightness.
- `AppTheme` applies Lavender Soft light/dark palettes.
- UI uses `AppTheme` / `ColorScheme` tokens (no hardcoded screen colors).

---

## 2. Storage & Sync Map

### Firestore (primary)
| Collection / Doc | Purpose |
|---|---|
| `activities` | Activity definitions (habits/routines, schedules, focus settings) |
| `tasks` | Checklist/task records for activities |
| `checkins` | Activity check-ins (checked/skipped, points snapshots) |
| `budgets` | Budget definitions |
| `transactions` | Expense/income transactions (including Udhar settlement records with budgetId `udhar`) |
| `metadata/budget_settings` | Budget salary/settings metadata |
| `notes` | Notes/journal entries (`type`: note/reminder/hidden) |
| `day_plans` | Day planner items keyed/dated by day |
| `hour_logs` | Manual and app-usage hour log entries |
| `pomodoro_sessions` | Focus session history |
| `water_logs` | Water intake entries |
| `metadata/water_settings` | Water goal/settings |
| `fasting_logs` | Fasting sessions/history |
| `fasting_settings/default` | Fasting goal/settings |
| `udhar_contacts` | Udhar contacts |
| `udhar_entries` | Udhar give/take entries and settlement state |

### Local cache (`CacheService`, file-based JSON)
- Theme/profile/settings, onboarding flag.
- Daily reminder flag, water reminder times/interval settings.
- Quick action config, label/payment-mode metadata, snoozed reminder map.
- Active Pomodoro session restore payload.

### Native/platform
- Android local notifications (AlarmManager / notification manager).
- Home-screen widgets (pending activity / water log).
- App usage stats via method channel (`com.pradeepapp.log/app_usage`).

---

## 3. Navigation & Feature Areas

### Bottom tabs (`MainNavigationScreen`)
1. **Home** - `DashboardScreen`
2. **Budget** - `BudgetScreen`
3. **Notes** - `NotesScreen`

### Drawer destinations
- Track Activities (`TrackActivitiesScreen`)
- Manage Budget (`ManageBudgetScreen`)
- Water Log (`WaterLogScreen`)
- Fasting (`FastingScreen`)
- Hour Log (`HourLogScreen`)
- Quick Actions (`ManageQuickActionsScreen`)
- Log & Reports (`LogScreen`)
- Theme (`ThemeSelectionScreen`)
- Manage Labels (`ManageLabelsScreen`)
- Notifications (`ManageNotificationScreen`)
- Clear Cache & Reset
- Local Crash Logs (`CrashLogScreen`)
- About LOG / Review LOG

---

## 4. Feature Catalog & Workflows

### 4.1 Activities (Habits & Routines)
**Main files:** `track_activities_screen.dart`, `add_activity_screen.dart`, `activity_details_screen.dart`, `activity_streak_history_screen.dart`, `activity_grid_screen.dart`, `activity_service.dart`, `check_in_service.dart`.

- **Create/Edit:** name, tracking type (Single / Checklist), category, symbol/color, checklist task templates (with per-subtask reminder times for Checklist; top-level Reminder Time is for Single only), repeat days, start/end dates, default log duration, weight/points.
- **Track:** Track Activities groups Active/Paused/Archived; Activity Details shows status, streak, month progress, hour logs and supports edit/pause/activate/archive/unarchive/restart/delete.
- **Check-in:** swipe check-in/undo sheet (`_SwipeCoverPill` shows green check for unchecked and warning undo for checked), `Log Hours` sheet (Lavender Soft UI), and `Skip for today` confirmation dialog + `Undo skip` text button below subtasks (skipped items are locked and dimmed until undone); skip is stored as `checked=false, skipped=true`.
- **History:** streak history and month activity grid show completed/skipped markers.
- **Last fix (2026-12-26 15:10 local):** When enabling Activity reminder (switch/save), app checks notification permission; if denied shows Lavender Soft dialog and opens system settings only on confirmation; reminder stays OFF/unset when permission is denied.

### 4.2 Calendar, Day Planner & Reports
**Main files:** `calendar_scheduler_screen.dart`, `day_planner_screen.dart`, `log_screen.dart`, `day_plan_service.dart`.

- **Calendar Scheduler:** schedules/inspects activities across dates with time-slot/range handling.
- **Day Planner:** Firestore `day_plans` with High/Medium/Low priorities, custom tasks, drag-drop activity placement, completion toggle, delete, and overdue incomplete custom-task loading.
- **Log & Reports:** month/date timeline merging activities, notes and check-ins; supports note pin/unpin and note delete.

### 4.3 Dashboard & Quick Actions
**Main files:** `dashboard_screen.dart`, `dashboard_quick_actions.dart`, `dashboard_controller.dart`.

- Shows today summary, pending/completed/skipped activities, day-plan TODOs and reminders icon.
- Quick actions route to Focus, Water, Fasting, Hour Log, Journal, Transaction, Calendar and related screens/sheets.
- Updates pending-activity home widget (supporting both emojis and rendered Material icons; prioritizes earliest upcoming activity or unchecked subtask by notification time first, then pending) and handles widget/reminder deep links.

### 4.4 Focus / Pomodoro
**Main files:** `pomodoro_activities_screen.dart`, `pomodoro_ready_screen.dart`, `pomodoro_timer_screen.dart`, `pomodoro_manager.dart`, `pomodoro_history_service.dart`.

- **Focus Hub:** default presets (Meditation, Calm, Anger, Deep Work), custom presets, duration edit/add/remove, focus history.
- **Ready Screen:** select/reorder subtasks, persist focus preferences (track/pause/restrict/reset), start timer.
- **Timer:** 6s countdown then focus timer; pause/resume/reset/cancel/next; restrict-mode handling; native/local notification actions; background reconciliation; records session history; auto-completes focused subtask/parent on completion.

### 4.5 Budget & Expenses
**Main files:** `budget_screen.dart`, `add_budget_screen.dart`, `manage_budget_screen.dart`, `transaction_detail_screen.dart`, `add_transaction_sheet.dart`, `budget_service.dart`.

- **Budgets:** create/edit/copy/delete/complete; daily/weekly/monthly/yearly/custom periods; category/alert settings.
- **Transactions:** add/edit/delete expense (Debit) & income (Credit) with tags, payment mode, date, budget move/update.
- **Views:** progress bars, daily/monthly graphs, donut/category breakdown, filters.
- **Labels:** Manage Labels/Manage Budget tabs for categories and payment modes.
- **Last fix (2026-12-26 15:10 local):** Before setting a Budget schedule reminder time, app checks notification permission; if denied shows Lavender Soft dialog and opens system settings only on confirmation; reminder time is not set.

### 4.6 Udhar (Lending/Borrowing)
**Main files:** `udhar_screen.dart`, `add_contact_screen.dart`, `contact_detail_screen.dart`, `udhar_service.dart`.

- Contact list with overall give/take summary.
- Add/edit contacts; per-contact give/take entries (amount, note, due date).
- Full/partial settlement writes a settlement transaction (budgetId `udhar`, tag `Udhar`).
- Copy summary to clipboard.

### 4.7 Hour Log
**Main files:** `hour_log_screen.dart`, `hour_log_history_months_screen.dart`, `log_hours_sheet.dart`, `hour_log_service.dart`, `app_usage_service.dart`.

- Manual and app-usage hour logs in `hour_logs`; filters (all/manual/app usage/focus), daily totals, recent entries, label management.
- Pomodoro sessions are merged read-only into the hour-log timeline.
- Android app-usage import uses Usage Access permission and method channel.

### 4.8 Water Log
**Main files:** `water_log_screen.dart`, `water_history_months_screen.dart`, `water_reminders_screen.dart`, `water_log_sheet.dart`, `water_service.dart`, `water_notification_sync.dart`.

- Daily water tracking against goal; quick-add amounts (100/250/300/500 ml).
- Reminder times + hourly interval synced to local notifications.
- Monthly history heatmap by daily goal progress.
- **Last fix (2026-12-26 15:10 local):** Water reminder enable actions (alerts ON, add custom time, interval > 0) check notification permission; if denied shows Lavender Soft dialog and opens system settings only on confirmation; settings are not changed.

### 4.9 Fasting
**Main files:** `fasting_screen.dart`, `fasting_history_months_screen.dart`, `fasting_service.dart`.

- Start/end fasting session with editable goal hours, live progress ring/stage.
- Active fast persists via Firestore state.
- Monthly history calendar colored by achieved ratio.

### 4.10 Notes & Reminders
**Main files:** `notes_screen.dart`, `note_write_screen.dart`, `note_service.dart`, `note_options_sheet.dart`, `sticky_note_reminder_dialog.dart`.

- Notes in Firestore `notes` with types: `note`, `reminder`, `hidden`.
- Note editor supports title/content/mood/color/tags/blocks and undo/redo.
- Dashboard loads unacknowledged reminders and shows sticky-note style reminder dialog; acknowledge/reactivate supported.

### 4.11 Notifications & Home Widgets
**Main files:** `notification_service.dart`, `activity_notification_sync.dart`, `water_notification_sync.dart`, `home_widget_service.dart`, Android notification/widget Kotlin classes.

- Local notifications for activity reminders, water reminders, daily journal reminder, Pomodoro timer actions.
- Activity reminder sync uses AlarmManager/native receiver flow; boot receiver reschedules.
- Home widgets: pending activity and water log; widget actions deep-link into app.
- **Last fix (2026-12-26 15:10 local):** Main-screen notification permission dialog restyled to Global Lavender Soft UI; Manage Notification disables App Notifications toggle when permission is denied and shows explicit Open Notification Settings action; all settings jumps use dialog-before-settings confirmation.

### 4.12 Reports & Diagnostics
**Main files:** `log_screen.dart`, `crash_log_screen.dart`, `crash_reporting_service.dart`, `data_export_service.dart`.

- Log & Reports: calendar/date-filtered merged timeline.
- Crash Log screen reads local crash log files.
- DataExportService exports selected Firestore collections to JSON backup.

---

## 5. Removed / Unlinked Features

<!-- When a feature is removed, keep its code and move it here. -->
<!-- Format:
### <Feature Name>
- Status: REMOVED (unlinked from UI, code retained)
- Date: YYYY-MM-DD
- Reason: ...
- UI unlinked from: ...
- Code retained at: ... (DO NOT DELETE / DO NOT MODIFY unless explicitly requested)
-->

_None currently._

---

## 6. Maintenance Rules

1. Work only in `log_app_firebase/` for Firebase variant tasks (see `.agents/rules/firebase_log_rules.md`).
2. Preserve UTF-8 (no BOM) for files containing Unicode/emojis.
3. Use Lavender Soft `AppTheme` / `ColorScheme` tokens for new/changed UI.
4. On every change session, append to `log_app_firebase/docs/change_log.txt`.
5. Update this file only for stable/confirmed feature behavior.
6. Do not log secrets (tokens, keys, credentials) in docs/logs.
7. **Removed feature policy:** unlink from UI only; keep code; never delete/modify removed-feature code unless explicitly requested; record under `## Removed / Unlinked Features`.

