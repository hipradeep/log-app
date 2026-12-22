# Running Timer Notification & Reminder Styling

Port of the ongoing "running timer" notification from `study_log` into
`log_app_firebase`, plus a visual restyle of activity reminder notifications.

- Project: `log_app_firebase` (Firebase variant only)
- Date: 2026-12-19
- Verification: `dart analyze` on touched Dart files (no issues)

## Part A - Native running timer notification

### What it shows
- **Running:** `Focusing: <activity> (<start time>)`, optional subtitle, a live
  countdown drawn by the OS `Chronometer` (zero CPU wakeups), and a round
  **pause** button.
- **Paused:** same title/subtitle, static remaining time in amber, round
  **play** button.
- Ongoing, low importance, public on the lock screen. Tapping opens the app.

### Native pieces (package `com.pradeepapp.log`)
| File | Purpose |
|---|---|
| `android/.../PomodoroTimerNotificationManager.kt` | Builds the custom `RemoteViews` notification, manages channel `pomodoro_session_ongoing_channel`, notification id `7777`, and toggle state |
| `android/.../PomodoroTimerActionReceiver.kt` | Handles the play/pause button (`com.pradeepapp.log.ACTION_TOGGLE_TIMER`) |
| `android/.../MainActivity.kt` | `com.pradeepapp.log/timer_notification` MethodChannel (`showNotification`, `dismissNotification`) + `sendTimerActionToFlutter` |
| `android/.../res/layout/notification_timer.xml` | Custom notification layout |
| `android/.../res/drawable/notification_round_bg.xml`, `notification_play_icon.xml`, `notification_pause_icon.xml` | Button background and icons |
| `android/app/src/main/AndroidManifest.xml` | Registers `.PomodoroTimerActionReceiver` |

### Dart pieces
- `lib/services/notification_service.dart`
  - `_timerNativeChannel` and `_handleNativeTimerAction`.
  - `showSessionTimerNotification`, `showSessionPausedNotification`,
    `dismissSessionTimerNotification`.
  - `_handlePauseAction` / `_handleResumeAction` gained
    `showFallbackNotification` so the native notification is not duplicated by
    the flutter_local_notifications banner.
- `lib/services/pomodoro_manager.dart`
  - `_showBackgroundNotifications` now drives the native ongoing notification
    (running or paused).
  - `_cancelBackgroundNotifications` dismisses it and clears legacy ids
    `8888`/`8889`.

### IDs
- Native timer notification: `7777`
- Legacy FLN pomodoro notifications: `8888` (timer), `8889` (completion)

The stop action clears the active pomodoro session (same as the previous
`cancel_pomodoro` behavior).

## Part B - Activity reminders with the custom layout

Activity reminders now use the same custom notification layout as the timer.

### Native pieces
| File | Purpose |
|---|---|
| `android/.../ActivityReminderScheduler.kt` | Persists reminder entries (SharedPreferences JSON) and schedules each with `AlarmManager` (exact when allowed, `setAndAllowWhileIdle` otherwise); reschedules after reboot |
| `android/.../ActivityReminderReceiver.kt` | Shows the custom-layout reminder and re-arms the next daily occurrence |
| `android/.../ActivityReminderBootReceiver.kt` | Restores alarms on boot / app update |
| `android/.../PomodoroTimerNotificationManager.kt` | `showActivityReminder(...)` reuses `notification_timer.xml` with the chronometer and round button hidden and the scheduled time shown; channel `activity_reminder_channel` (HIGH) |
| `android/.../MainActivity.kt` | `com.pradeepapp.log/activity_reminder` channel: `setSchedules`, `cancelAll` |
| `AndroidManifest.xml` | Registers both receivers (boot receiver listens for `BOOT_COMPLETED`, `MY_PACKAGE_REPLACED`, `QUICKBOOT_POWERON`) |

### Dart pieces
- `notification_service.dart`: `syncActivityReminders(schedules)` and
  `cancelActivityReminders()`.
- `activity_notification_sync.dart`: builds the same reminder set as before
  (activity + subtask times, snoozes, `forceTomorrow`) and hands it to the
  native scheduler on Android. Legacy flutter_local_notifications alarms are
  cancelled so reminders are not delivered twice. Non-Android platforms keep
  the FLN path.

Each entry is `{id, title, subtitle, triggerAt (ms), repeatDaily, timeLabel, activityId}`.
One-shot entries (snoozes) drop after firing; daily entries re-arm for the
next day. Reminder ids are the positive hash of the previous unique id.

### Tapping a reminder
The reminder's content intent carries `activity_reminder_id` (the activity id).
`MainActivity` exposes it through `getInitialActivityReminderId` (cold start) or
`onActivityReminderTap` (already running). `DashboardScreen` listens via
`NotificationService.setActivityReminderTapHandler` and opens
`ActivityCheckInSheet` for that activity.

## Verification
1. Start a Pomodoro and background the app -> ongoing notification with live
   countdown.
2. Tap pause/play -> timer pauses/resumes and the notification switches between
   chronometer and static time.
3. Tap the notification body -> app opens on the Pomodoro screen.
4. Stop -> active session cleared and notification dismissed.
5. Wait for (or reschedule) an activity reminder -> custom-layout reminder with
   the activity name, subtitle, and scheduled time; reboot the device -> the
   reminder is restored.

## Limitations
- The MethodChannel exists only while `MainActivity` is alive; if the process is
  killed, the toggle still updates the notification but cannot reach Flutter
  (same limitation as `study_log`).
- `log_app_offline` was not modified (scope: Firebase only).
