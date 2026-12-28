package com.pradeepapp.log

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.VpnService
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.NotificationCompat

object BlockerManager {
    const val NOTIFICATION_CHANNEL_ID = "focus_blocker_vpn_channel"
    const val NOTIFICATION_ID = 7811
    private const val FOCUS_END_REQUEST_CODE = 8844
    private const val NOTIF_UPDATE_THROTTLE_MS = 1200L
    private const val EVENT_EMIT_THROTTLE_MS = 400L

    private val mainHandler = Handler(Looper.getMainLooper())
    @Volatile
    private var lastNotifUpdateMs = 0L
    @Volatile
    private var lastBlockEventMs = 0L
    var eventEmitter: ((Map<String, Any?>) -> Unit)? = null

    fun isVpnPermissionGranted(context: Context): Boolean =
        VpnService.prepare(context.applicationContext) == null

    fun isAccessibilityServiceEnabled(context: Context): Boolean {
        val expectedComponent = ComponentName(
            context.applicationContext,
            UrlBlockerAccessibilityService::class.java
        ).flattenToString()
        val enabledServices = Settings.Secure.getString(
            context.contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        return enabledServices
            .split(':')
            .any { it.equals(expectedComponent, ignoreCase = true) }
    }

    fun isBatteryOptimizationIgnored(context: Context): Boolean {
        val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return true
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            pm.isIgnoringBatteryOptimizations(context.packageName)
        } else {
            true
        }
    }

    fun isPrivateDnsActive(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return false
        val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            ?: return false
        val activeNetwork = cm.activeNetwork ?: return false
        val linkProps = cm.getLinkProperties(activeNetwork) ?: return false
        return linkProps.isPrivateDnsActive
    }

    fun isEffectiveBlockingActive(context: Context): Boolean =
        BlockerPrefs.isMasterEnabled(context)

    fun getStatusMap(context: Context): Map<String, Any?> {
        return mapOf(
            "vpnGranted" to isVpnPermissionGranted(context),
            "accessibilityEnabled" to isAccessibilityServiceEnabled(context),
            "batteryOptimizationIgnored" to isBatteryOptimizationIgnored(context),
            "privateDnsActive" to isPrivateDnsActive(context),
            "vpnRunning" to UrlBlockerVpnService.isRunning,
            "masterEnabled" to BlockerPrefs.isMasterEnabled(context),
            "focusOnlyMode" to BlockerPrefs.isFocusOnlyMode(context),
            "focusSessionActive" to BlockerPrefs.isFocusSessionActive(context),
            "effectiveActive" to isEffectiveBlockingActive(context),
            "strictDoH" to BlockerPrefs.isStrictDoH(context),
            "blockedTodayCount" to BlockerPrefs.getBlockedTodayCount(context),
            "lastBlockedTarget" to BlockerPrefs.getLastBlockedTarget(context),
            "lastBlockedAtMs" to BlockerPrefs.getLastBlockedAtMs(context)
        )
    }

    fun syncRuntimeState(context: Context) {
        val appContext = context.applicationContext
        val shouldBlock = isEffectiveBlockingActive(appContext)
        UrlBlockerAccessibilityService.reloadRules(appContext)

        if (shouldBlock) {
            showStaticNotification(appContext)
            if (isVpnPermissionGranted(appContext)) {
                startVpnService(appContext)
            }
        } else {
            stopVpnService(appContext)
            dismissStaticNotification(appContext)
        }
        emitEvent(
            mapOf(
                "type" to "stateChanged",
                "status" to getStatusMap(appContext)
            )
        )
    }

    fun reloadRules(context: Context) {
        val appContext = context.applicationContext
        UrlBlockerAccessibilityService.reloadRules(appContext)
        if (isEffectiveBlockingActive(appContext)) {
            showStaticNotification(appContext)
        }
        if (UrlBlockerVpnService.isRunning) {
            val intent = Intent(appContext, UrlBlockerVpnService::class.java).apply {
                action = UrlBlockerVpnService.ACTION_RELOAD_RULES
            }
            appContext.startService(intent)
        }
    }

    fun createNotificationChannel(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                NOTIFICATION_CHANNEL_ID,
                "Focus Blocker Active",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Static status notification shown while Focus Blocker is active."
                setShowBadge(false)
                enableLights(false)
                enableVibration(false)
            }
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            nm?.createNotificationChannel(channel)
        }
    }

    fun buildStaticNotification(context: Context): Notification {
        createNotificationChannel(context)
        val openIntent = Intent(context.applicationContext, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("open_url_blocker", true)
        }
        val pi = PendingIntent.getActivity(
            context.applicationContext,
            NOTIFICATION_ID,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val domainsCount = BlockerPrefs.getBlockedDomains(context).size
        val keywordsCount = BlockerPrefs.getBlockedKeywords(context).size
        val appsCount = BlockerPrefs.getBlockedPackages(context).size
        val blockedToday = BlockerPrefs.getBlockedTodayCount(context)

        val parts = mutableListOf<String>()
        val urlTotal = domainsCount + keywordsCount
        if (urlTotal > 0) parts.add("$urlTotal URL${if (urlTotal == 1) "" else "s"}")
        if (appsCount > 0) parts.add("$appsCount app${if (appsCount == 1) "" else "s"}")
        val rulesSummary = if (parts.isEmpty()) "Protection active" else parts.joinToString(" • ")
        val contentText = if (blockedToday > 0) {
            "$rulesSummary • $blockedToday blocked today"
        } else {
            rulesSummary
        }

        return NotificationCompat.Builder(context.applicationContext, NOTIFICATION_CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_shield_block)
            .setContentTitle("Focus Blocker is ON")
            .setContentText(contentText)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_STATUS)
            .setContentIntent(pi)
            .build()
    }

    fun showStaticNotification(context: Context) {
        if (!ActivityReminderScheduler.canPostNotifications(context)) return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        nm.notify(NOTIFICATION_ID, buildStaticNotification(context))
    }

    fun dismissStaticNotification(context: Context) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        nm.cancel(NOTIFICATION_ID)
    }

    fun startVpnService(context: Context) {
        val appContext = context.applicationContext
        if (!isVpnPermissionGranted(appContext)) return
        val intent = Intent(appContext, UrlBlockerVpnService::class.java).apply {
            action = if (UrlBlockerVpnService.isRunning) {
                UrlBlockerVpnService.ACTION_RELOAD_RULES
            } else {
                UrlBlockerVpnService.ACTION_START
            }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !UrlBlockerVpnService.isRunning) {
            appContext.startForegroundService(intent)
        } else {
            appContext.startService(intent)
        }
    }

    fun stopVpnService(context: Context) {
        if (!UrlBlockerVpnService.isRunning) return
        val appContext = context.applicationContext
        val intent = Intent(appContext, UrlBlockerVpnService::class.java).apply {
            action = UrlBlockerVpnService.ACTION_STOP
        }
        appContext.startService(intent)
    }

    fun scheduleFocusEndAlarm(context: Context, endTimeMs: Long) {
        cancelFocusEndAlarm(context)
        if (endTimeMs <= System.currentTimeMillis()) return
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val pendingIntent = focusEndPendingIntent(context)
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarmManager.canScheduleExactAlarms()) {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, endTimeMs, pendingIntent)
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, endTimeMs, pendingIntent)
            } else {
                alarmManager.setExact(AlarmManager.RTC_WAKEUP, endTimeMs, pendingIntent)
            }
        } catch (_: SecurityException) {
            alarmManager.set(AlarmManager.RTC_WAKEUP, endTimeMs, pendingIntent)
        }
    }

    fun cancelFocusEndAlarm(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        alarmManager.cancel(focusEndPendingIntent(context))
    }

    private fun focusEndPendingIntent(context: Context): PendingIntent {
        val intent = Intent(context.applicationContext, FocusBlockEndReceiver::class.java)
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getBroadcast(
            context.applicationContext,
            FOCUS_END_REQUEST_CODE,
            intent,
            flags
        )
    }

    fun notifyBlocked(context: Context, target: String) {
        val now = System.currentTimeMillis()
        val count = BlockerPrefs.recordBlocked(context, target)
        if (isEffectiveBlockingActive(context) && (now - lastNotifUpdateMs) >= NOTIF_UPDATE_THROTTLE_MS) {
            lastNotifUpdateMs = now
            showStaticNotification(context)
        }
        if ((now - lastBlockEventMs) >= EVENT_EMIT_THROTTLE_MS) {
            lastBlockEventMs = now
            emitEvent(
                mapOf(
                    "type" to "targetBlocked",
                    "target" to target,
                    "blockedTodayCount" to count,
                    "lastBlockedAtMs" to now
                )
            )
        }
    }

    fun emitEvent(payload: Map<String, Any?>) {
        mainHandler.post {
            eventEmitter?.invoke(payload)
        }
    }

    fun getInstalledLaunchableApps(context: Context): List<Map<String, String>> {
        val pm = context.packageManager
        val mainIntent = Intent(Intent.ACTION_MAIN, null).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val resolveInfos = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(mainIntent, PackageManager.ResolveInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(mainIntent, 0)
        }
        val seen = mutableSetOf<String>()
        val results = mutableListOf<Map<String, String>>()
        for (info in resolveInfos) {
            val activityInfo = info.activityInfo ?: continue
            val appInfo = activityInfo.applicationInfo ?: continue
            val isSystemApp = (appInfo.flags and ApplicationInfo.FLAG_SYSTEM) != 0 &&
                (appInfo.flags and ApplicationInfo.FLAG_UPDATED_SYSTEM_APP) == 0
            if (isSystemApp) continue
            val pkg = activityInfo.packageName ?: continue
            if (pkg == context.packageName) continue
            if (!seen.add(pkg)) continue
            val label = info.loadLabel(pm)?.toString()?.trim().orEmpty()
            if (label.isEmpty()) continue
            results.add(
                mapOf(
                    "packageName" to pkg,
                    "appName" to label
                )
            )
        }
        return results.sortedBy { it["appName"]?.lowercase() ?: "" }
    }
}
