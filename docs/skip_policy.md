# Skip Policy

Universal skipping for activities in `log_app_firebase`.

- Date: 2026-12-19
- Verification: `dart analyze` on all touched files (no errors)

## Policy

1. **Every activity can be skipped.** The per-activity `skippable` flag was removed.
2. **A skipped day is not a check-in.** It is stored as a check-in document with
   `checked = false, skipped = true` so the skipped state can be shown and undone.
3. **Skip takes precedence.** While a skip record exists for an activity-day, all
   check-ins/tasks for that activity-day are ignored by streak, history, stars,
   rings, and diamonds.
4. **Streak is preserved, not credited.** A skipped day neither increments nor
   breaks the streak.
5. **Undo only for the current day.** A skip can be undone (from the skip toast or
   the check-in sheet banner) on the same day it was made. Past skipped days are
   locked: no check-in can be logged for them.

## Changes

| Area | Change |
|------|--------|
| `models/activity.dart` | Removed `skippable` field, getter, constructor/`copyWith` params, and all map/JSON mappings. Existing Firestore `skippable` fields are ignored. |
| `services/activity_service.dart`, `controllers/track_activities_controller.dart` | Removed `skippable` parameters from create/update calls. |
| `screens/add_activity_screen.dart`, `screens/activity_details_screen.dart` | Removed the Skippable toggle and detail row. |
| `screens/dashboard_screen.dart` | Skip applies to every selected activity (no warning for non-skippable). |
| `screens/track_activities_screen.dart` | Skip arrow shown for every active activity. |
| `widgets/activity_graph.dart`, `widgets/activity_heatmap.dart` | Removed the "missed scheduled day counts as skipped" heuristic; only explicit skip records count. Skipped days override partial completion, and skips are checked before completions in streak calculation. |
| `controllers/calendar_scheduler_controller.dart` | Skip records force the day's events to be skipped (single and subtasks), excluded from rings/stars. |
| `services/check_in_service.dart` | Check-in creation removes the day's skip only for today; on a past skipped day the check-in is blocked. |
| `widgets/activity_check_in_sheet.dart` | Added a skip banner; logging controls are disabled for past skipped days; the banner offers Undo for today. |

## Behavior summary

- Skip today -> activity leaves today's pending list, no streak increment, no history entry, Undo available.
- Tomorrow -> the skipped day stays amber on the calendar and cannot be checked in retroactively.
- A missed day that was **not** skipped still breaks the streak.
