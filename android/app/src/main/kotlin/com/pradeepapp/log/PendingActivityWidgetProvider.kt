package com.pradeepapp.log

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.os.Build
import android.util.Base64
import android.view.View
import android.widget.RemoteViews
import androidx.core.content.ContextCompat

class PendingActivityWidgetProvider : AppWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_REFRESH_WIDGET) {
            updateAllWidgets(context)
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        cancelScheduledRefresh(context)
    }

    companion object {
        const val PREFS_NAME = "log_home_widget_prefs"
        const val KEY_ACTIVITY_ID = "pending_activity_id"
        const val KEY_ACTIVITY_NAME = "pending_activity_name"
        const val KEY_ACTIVITY_SYMBOL = "pending_activity_symbol"
        const val KEY_ACTIVITY_ICON_B64 = "pending_activity_icon_b64"
        const val KEY_ACTIVITY_TIME_LABEL = "pending_activity_time_label"
        const val KEY_PENDING_COUNT = "pending_count"
        const val KEY_NEXT_ID = "next_activity_id"
        const val KEY_NEXT_NAME = "next_activity_name"
        const val KEY_NEXT_SYMBOL = "next_activity_symbol"
        const val KEY_NEXT_ICON_B64 = "next_activity_icon_b64"
        const val KEY_NEXT_TIME_LABEL = "next_time_label"
        const val KEY_NEXT_DUE_AT_MS = "next_due_at_ms"
        const val KEY_UPCOMING_COUNT = "upcoming_count"

        const val EXTRA_WIDGET_ACTION = "widget_action"
        const val EXTRA_ACTIVITY_ID = "widget_activity_id"
        const val ACTION_CHECK_PENDING = "check_pending_activity"
        const val ACTION_REFRESH_WIDGET = "com.pradeepapp.log.ACTION_REFRESH_PENDING_WIDGET"
        private const val ALARM_REQUEST_CODE = 7001

        fun updateAllWidgets(context: Context) {
            val appWidgetManager = AppWidgetManager.getInstance(context)
            val componentName = ComponentName(context, PendingActivityWidgetProvider::class.java)
            val appWidgetIds = appWidgetManager.getAppWidgetIds(componentName)
            for (appWidgetId in appWidgetIds) {
                updateAppWidget(context, appWidgetManager, appWidgetId)
            }
        }

        fun scheduleNextRefresh(context: Context, triggerAtMs: Long) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val pendingIntent = buildRefreshPendingIntent(context)
            if (triggerAtMs <= System.currentTimeMillis()) {
                alarmManager.cancel(pendingIntent)
                return
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pendingIntent)
            } else {
                alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAtMs, pendingIntent)
            }
        }

        fun cancelScheduledRefresh(context: Context) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            alarmManager.cancel(buildRefreshPendingIntent(context))
        }

        private fun buildRefreshPendingIntent(context: Context): PendingIntent {
            val intent = Intent(context, PendingActivityWidgetProvider::class.java).apply {
                action = ACTION_REFRESH_WIDGET
            }
            return PendingIntent.getBroadcast(
                context,
                ALARM_REQUEST_CODE,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        private fun bindSymbol(
            context: Context,
            views: RemoteViews,
            symbol: String,
            iconB64: String
        ) {
            if (iconB64.isNotEmpty()) {
                try {
                    val bytes = Base64.decode(iconB64, Base64.DEFAULT)
                    val bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
                    if (bitmap != null) {
                        views.setImageViewBitmap(R.id.widget_activity_icon_img, bitmap)
                        views.setInt(
                            R.id.widget_activity_icon_img,
                            "setColorFilter",
                            ContextCompat.getColor(context, R.color.widget_title_color)
                        )
                        views.setViewVisibility(R.id.widget_activity_icon_img, View.VISIBLE)
                        views.setViewVisibility(R.id.widget_activity_icon, View.GONE)
                        return
                    }
                } catch (_: Exception) {
                }
            }
            views.setViewVisibility(R.id.widget_activity_icon_img, View.GONE)
            views.setViewVisibility(R.id.widget_activity_icon, View.VISIBLE)
            views.setTextViewText(R.id.widget_activity_icon, symbol.ifEmpty { "🎯" })
        }

        private fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val activityId = prefs.getString(KEY_ACTIVITY_ID, "") ?: ""
            val activityName = prefs.getString(KEY_ACTIVITY_NAME, "") ?: ""
            val activitySymbol = prefs.getString(KEY_ACTIVITY_SYMBOL, "") ?: ""
            val activityIconB64 = prefs.getString(KEY_ACTIVITY_ICON_B64, "") ?: ""
            val activityTimeLabel = prefs.getString(KEY_ACTIVITY_TIME_LABEL, "") ?: ""
            val pendingCount = prefs.getInt(KEY_PENDING_COUNT, 0)

            val nextId = prefs.getString(KEY_NEXT_ID, "") ?: ""
            val nextName = prefs.getString(KEY_NEXT_NAME, "") ?: ""
            val nextSymbol = prefs.getString(KEY_NEXT_SYMBOL, "") ?: ""
            val nextIconB64 = prefs.getString(KEY_NEXT_ICON_B64, "") ?: ""
            val nextTimeLabel = prefs.getString(KEY_NEXT_TIME_LABEL, "") ?: ""
            val nextDueAtMs = prefs.getLong(KEY_NEXT_DUE_AT_MS, 0L)
            val upcomingCount = prefs.getInt(KEY_UPCOMING_COUNT, 0)

            val nowMs = System.currentTimeMillis()
            val views = RemoteViews(context.packageName, R.layout.widget_pending_activity)

            var actionActivityId = ""

            if (nextDueAtMs > nowMs && nextName.isNotEmpty()) {
                // First priority: upcoming activity / subtask by earliest notification time.
                bindSymbol(context, views, nextSymbol, nextIconB64)
                views.setTextViewText(R.id.widget_title, nextName)
                views.setTextViewText(
                    R.id.widget_time,
                    nextTimeLabel.ifEmpty { "Upcoming today" }
                )
                views.setViewVisibility(R.id.widget_check_btn, View.VISIBLE)
                actionActivityId = nextId
            } else if (nextDueAtMs > 0L && nowMs >= nextDueAtMs && nextName.isNotEmpty()) {
                // Scheduled upcoming activity / subtask just became due.
                bindSymbol(context, views, nextSymbol, nextIconB64)
                views.setTextViewText(R.id.widget_title, nextName)
                views.setTextViewText(
                    R.id.widget_time,
                    nextTimeLabel.ifEmpty {
                        val count = if (upcomingCount > 0) upcomingCount else 1
                        if (count == 1) "1 pending" else "$count pending"
                    }
                )
                views.setViewVisibility(R.id.widget_check_btn, View.VISIBLE)
                actionActivityId = nextId
            } else if (activityName.isNotEmpty() && pendingCount > 0) {
                // Second priority: remaining pending activities.
                bindSymbol(context, views, activitySymbol, activityIconB64)
                views.setTextViewText(R.id.widget_title, activityName)
                views.setTextViewText(
                    R.id.widget_time,
                    activityTimeLabel.ifEmpty {
                        if (pendingCount == 1) "1 pending" else "$pendingCount pending"
                    }
                )
                views.setViewVisibility(R.id.widget_check_btn, View.VISIBLE)
                actionActivityId = activityId
            } else {
                bindSymbol(context, views, "🎯", "")
                views.setTextViewText(R.id.widget_title, "All caught up!")
                views.setTextViewText(R.id.widget_time, "Tap to open LOG")
                views.setViewVisibility(R.id.widget_check_btn, View.GONE)
            }

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                if (actionActivityId.isNotEmpty()) {
                    putExtra(EXTRA_WIDGET_ACTION, ACTION_CHECK_PENDING)
                    putExtra(EXTRA_ACTIVITY_ID, actionActivityId)
                }
            }

            val pendingIntent = PendingIntent.getActivity(
                context,
                appWidgetId,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
