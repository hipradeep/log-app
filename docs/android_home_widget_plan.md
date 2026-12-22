# Android Home-Screen Widget Plan (Phase 1: Check Pending Activity)

## Scope
- **Phase 1 (Current)**: Add a minimal Android Home-Screen Widget to **check one pending activity** (displays the next pending activity for today and lets you check/open it with one tap).
- **Phase 2 (Later)**: Expand with additional quick actions (**Focus**, **Water**, **Journal**, **Expense**, **Activity Grid**).

---

## Architecture (Phase 1)

```mermaid
flowchart LR
  D["DashboardController<br/>(pendingActivities)"] -->|"MethodChannel: updatePendingWidget(id, name)"| M["MainActivity.kt<br/>+ SharedPreferences"]
  M -->|"AppWidgetManager.updateAppWidget"| W["Home-Screen Widget<br/>(PendingActivityWidgetProvider)"]
  W -->|"Tap: PendingIntent (extra: check_pending_activity, activity_id)"| M
  M -->|"getInitialWidgetAction / onWidgetAction"| S["DashboardScreen<br/>(Check / Open ActivityCheckInSheet)"]
```

---

## 1. Native Android Widget UI & Metadata
Create under `android/app/src/main/res/`:
- **`res/drawable/widget_bg.xml`**: Rounded surface background (`20dp` radius, subtle border).
- **`res/layout/widget_pending_activity.xml`**: Compact single-row card with:
  - Activity title (`TextView`, e.g., `"Drink Water"` or `"All caught up!"` when none pending)
  - Subtitle (`"Tap to check in"` / pending count)
  - Check circle button on the right
- **`res/xml/pending_activity_widget_info.xml`**: `appwidget-provider` metadata (`minWidth="220dp"`, `minHeight="56dp"`, `resizeMode="horizontal"`, `widgetCategory="home_screen"`).

## 2. `PendingActivityWidgetProvider.kt`
Create `android/app/src/main/kotlin/com/pradeepapp/log/PendingActivityWidgetProvider.kt`:
- Reads the cached pending `activity_id`, `activity_name`, and `pending_count` from `SharedPreferences`.
- Renders `R.layout.widget_pending_activity` via `RemoteViews`.
- Attaches a `PendingIntent` (`FLAG_UPDATE_CURRENT | FLAG_IMMUTABLE`) to launch `MainActivity` with `extra = "check_pending_activity"` and `activity_id`.

## 3. Register Receiver in `AndroidManifest.xml`
Update [AndroidManifest.xml](file:///f:/Development/android_apps/log_app/log_app_firebase/android/app/src/main/AndroidManifest.xml):
- Register `<receiver android:name=".PendingActivityWidgetProvider" android:exported="true">` with `APPWIDGET_UPDATE` and `@xml/pending_activity_widget_info`.

## 4. Two-Way Bridge in `MainActivity.kt`
Update [MainActivity.kt](file:///f:/Development/android_apps/log_app/log_app_firebase/android/app/src/main/kotlin/com/pradeepapp/log/MainActivity.kt):
- Add `MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.pradeepapp.log/home_widget")`:
  - **`updatePendingActivity`**: Saves `{id, name, pendingCount}` to `SharedPreferences` and broadcasts `APPWIDGET_UPDATE` to refresh the home-screen widget immediately whenever activities change.
  - **`getInitialWidgetAction`**: Returns the pending intent action/activity ID on cold start.
  - **`onNewIntent(intent)`**: Forwards warm-start widget taps to Flutter via `onWidgetAction`.

## 5. Flutter Sync & Tap Handler
- **[dashboard_controller.dart](file:///f:/Development/android_apps/log_app/log_app_firebase/lib/controllers/dashboard_controller.dart)**: Whenever pending activities update, push the first pending activity (`id`, `name`, `pendingActivities.length`) to `com.pradeepapp.log/home_widget`.
- **[dashboard_screen.dart](file:///f:/Development/android_apps/log_app/log_app_firebase/lib/screens/dashboard_screen.dart)**: On `getInitialWidgetAction` / `onWidgetAction` (`"check_pending_activity"`), locate the matching pending `Activity` (or fallback to first pending) and open `ActivityCheckInSheet` (or directly toggle check-in if `single` with 1 target).

---

## Verification (When Executed)
1. Build/install APK on device (`CPH2569`).
2. Add **LOG Pending Activity** widget to the Android home screen.
3. Verify it displays the top pending activity and updates when checked off in-app.
4. Tap the widget from both killed (cold start) and backgrounded (warm start) states.
