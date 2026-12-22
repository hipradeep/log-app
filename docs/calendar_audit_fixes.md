# Calendar Audit Fixes

Fixes for the Home calendar (`CalendarSchedulerScreen`) in `log_app_firebase`, covering
history integrity, performance, date handling, and cross-date data loss.

- Project: `log_app_firebase`
- Date: 2026-12-19
- Verification: `dart analyze` on all touched files (no errors)

## Summary

| # | Issue | Severity | Main files |
|---|-------|----------|------------|
| 1 | Unchecking a log on one day deletes check-ins on other days | Critical | `check_in.dart`, `activity_service.dart` |
| 2 | Past days change/disappear when activities are deactivated or edited | High | `calendar_scheduler_controller.dart`, `check_in_service.dart` |
| 3 | Entire collections loaded and every day recomputed on each build | High | `calendar_scheduler_controller.dart` |
| 4 | Skipped days counted as failures | Medium | `calendar_scheduler_controller.dart`, `calendar_scheduler_screen.dart` |
| 5 | Date-range limit only enforced in the expanded month view | Medium | `calendar_scheduler_screen.dart` |
| 6 | Untimed activities invisible to rings/stars | Medium | `calendar_scheduler_controller.dart`, `calendar_scheduler_screen.dart` |
| 7 | Arbitrary task document picked when duplicates exist | Low | `calendar_scheduler_controller.dart` |
| 8 | Duplicate generic check-in written on completion | Low | `activity_check_in_sheet.dart` |
| 9 | No recovery after a Firestore stream error | Low | `calendar_scheduler_controller.dart`, `calendar_scheduler_screen.dart` |
| 10 | Cross-midnight time ranges render broken | Low | `calendar_scheduler_controller.dart` |

---

## 1. Cross-date check-in deletion

**Symptom:** Unchecking a subtask on yesterday's date also unchecks/removes today's log for the
same subtask name.

**Root cause:** `ActivityService.updateTask` (also `toggleTask`, `deleteTask`) queried check-ins by
`activityId` + `subTaskName` only, then deleted every match with no date filter. `updateTask` also
created new check-ins stamped `DateTime.now()` even for past-dated tasks.

**Fix:**
- `CheckIn` now has a `dateKey` (`yyyy-MM-dd`, derived from the timestamp and persisted).
- Deletion only removes documents belonging to the task's day (uses `dateKey`, falling back to the
  raw timestamp for legacy documents).
- New check-ins use the task's date with the current clock time.

**Files:** `lib/models/check_in.dart`, `lib/services/activity_service.dart`

**Verify:** Uncheck yesterday -> today unchanged; uncheck today -> history intact; delete a
history entry -> other days intact.

---

## 2. Immutable history

**Symptom:** Deactivating an activity (which happens automatically past its end date) or editing
its schedule/points changes or removes past rings, stars, and diamonds.

**Root cause:** Past days were rebuilt from the activity's *current* configuration, and only
active activities were loaded.

**Fix:**
- The calendar loads **all** activities (`getActivitiesStream`); scheduling still requires
  `isActive`.
- For past dates, an activity is shown whenever a task or check-in exists that day, regardless of
  its current `repeatDays`/`startDate`/`endDate`.
- Records for deleted activities render as an "Unknown activity" event from the stored data.
- `CheckIn` stores `pointsAwarded`, `activityName`, and `symbol` snapshots written at log time;
  stars prefer the snapshot and fall back to the activity's current points for legacy records.

**Files:** `lib/controllers/calendar_scheduler_controller.dart`, `lib/models/check_in.dart`,
`lib/services/check_in_service.dart`

**Verify:** Deactivate an activity -> past rings/stars/diamonds unchanged; edit repeat days or
points -> past days unchanged.

---

## 3. Windowed queries and per-day cache

**Symptom:** Slow screens and growing memory as history accumulates.

**Root cause:** Full `tasks` and `checkins` collections were subscribed forever, and each day cell
recomputed events from all documents on every rebuild (up to ~42 cells per frame plus the diamond
counter).

**Fix:**
- Subscriptions are scoped to the selected month +/- one month and re-created only when that
  window changes.
- Per-day event results are cached (`_eventsCache`) and invalidated whenever data changes.

**Files:** `lib/controllers/calendar_scheduler_controller.dart`

**Known limitation:** The header diamond total is computed from the loaded window, so it reflects
history within the loaded months. A fully global total needs persisted day summaries (see
follow-ups).

---

## 4. Skipped days

**Symptom:** Skipping an activity made the day look failed (ring below 100%, lost stars).

**Root cause:** Skipped check-ins were only excluded from "completed", not from the denominator.

**Fix:** `TimelineEvent.isSkipped` is set for skipped days; skipped events are excluded from the
ring fraction and star/max-star math, and the day cell draws an amber ring.

**Files:** `lib/controllers/calendar_scheduler_controller.dart`, `lib/screens/calendar_scheduler_screen.dart`

---

## 5. Date-range limit consistency

**Symptom:** The weekly row allowed selecting dates outside the `[now-3, now+1]` month window that
month swipes enforce.

**Fix:** The range check in `DateCell` now applies in both weekly and expanded views.

**Files:** `lib/screens/calendar_scheduler_screen.dart`

---

## 6. Untimed items in stats

**Symptom:** Activities or subtasks without a scheduled time never counted toward rings/stars.

**Fix:** `TimelineEvent.isTimed` was added. Untimed items are emitted and counted in stats but
filtered out of the timeline and slot generation.

**Files:** `lib/controllers/calendar_scheduler_controller.dart`, `lib/screens/calendar_scheduler_screen.dart`

---

## 7. Deterministic task document selection

**Symptom:** With duplicate task documents for one activity/day, the calendar showed an arbitrary one.

**Fix:** `_taskDocForDay` picks the newest document, then the one with the most subtasks.

**Files:** `lib/controllers/calendar_scheduler_controller.dart`

---

## 8. Duplicate generic check-in

**Symptom:** Completing a templated activity created both per-subtask check-ins and an extra
generic one.

**Fix:** Removed the trailing generic check-in write (subtask check-ins already cover it); the
reward toast is kept.

**Files:** `lib/widgets/activity_check_in_sheet.dart`

---

## 9. Stream error recovery

**Symptom:** After a Firestore error the calendar never reconnected.

**Fix:** Errors reset the subscribed window; a `retry()` method re-creates the activity and
date-window listeners. The calendar shows an error state with a Retry button.

**Files:** `lib/controllers/calendar_scheduler_controller.dart`, `lib/screens/calendar_scheduler_screen.dart`

---

## 10. Cross-midnight time ranges

**Symptom:** Ranges like `23:00 - 01:00` produced negative durations, clamped heights, and a
misplaced timeline.

**Fix:** `_splitTimeRange` splits overnight ranges at midnight into two events (23:00-23:59 and
00:00-01:00) with unique ids. Equal start/end is treated as one hour.

**Files:** `lib/controllers/calendar_scheduler_controller.dart`

---

## Follow-ups / known limitations

- **Global diamond total:** Currently limited to the loaded window. Persisting
  `day_summaries/{yyyy-MM-dd}` documents (fraction, stars, max stars, completed) would restore a
  global count with a Firestore `count()` aggregation and make history fully immutable.
- **Legacy check-ins:** Documents written before `dateKey`/snapshots still rely on timestamp
  fallback and the activity's current points until backfilled.
- **Pomodoro callers:** `pomodoro_manager.dart` and `pomodoro_ready_screen.dart` also call
  `updateTask`; they now inherit the date-scoped behavior.
