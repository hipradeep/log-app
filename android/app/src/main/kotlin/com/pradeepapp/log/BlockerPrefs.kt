package com.pradeepapp.log

import android.content.Context
import android.content.SharedPreferences
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

object BlockerPrefs {
    private const val PREFS_NAME = "url_blocker_prefs"

    private const val KEY_MASTER_ENABLED = "blocker_enabled"
    private const val KEY_FOCUS_ONLY = "focus_only"
    private const val KEY_FOCUS_SESSION_ACTIVE = "focus_session_active"
    private const val KEY_FOCUS_END_TIME_MS = "focus_end_time_ms"
    private const val KEY_STRICT_DOH = "strict_doh"

    private const val KEY_BLOCKED_DOMAINS = "blocked_domains"
    private const val KEY_BLOCKED_KEYWORDS = "blocked_url_keywords"
    private const val KEY_BLOCKED_PACKAGES = "blocked_packages"

    private const val KEY_BLOCKED_TODAY_COUNT = "blocked_today_count"
    private const val KEY_BLOCKED_DATE_KEY = "blocked_date_key"
    private const val KEY_LAST_BLOCKED_TARGET = "last_blocked_target"
    private const val KEY_LAST_BLOCKED_AT_MS = "last_blocked_at_ms"

    private fun prefs(context: Context): SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    private fun todayKey(): String =
        SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

    fun isMasterEnabled(context: Context): Boolean =
        prefs(context).getBoolean(KEY_MASTER_ENABLED, false)

    fun setMasterEnabled(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_MASTER_ENABLED, enabled).apply()
    }

    fun isFocusOnlyMode(context: Context): Boolean =
        prefs(context).getBoolean(KEY_FOCUS_ONLY, true)

    fun setFocusOnlyMode(context: Context, focusOnly: Boolean) {
        prefs(context).edit().putBoolean(KEY_FOCUS_ONLY, focusOnly).apply()
    }

    fun isFocusSessionActive(context: Context): Boolean {
        val sp = prefs(context)
        val active = sp.getBoolean(KEY_FOCUS_SESSION_ACTIVE, false)
        if (!active) return false
        val endTime = sp.getLong(KEY_FOCUS_END_TIME_MS, 0L)
        if (endTime > 0L && System.currentTimeMillis() >= endTime) {
            sp.edit()
                .putBoolean(KEY_FOCUS_SESSION_ACTIVE, false)
                .putLong(KEY_FOCUS_END_TIME_MS, 0L)
                .apply()
            return false
        }
        return true
    }

    fun setFocusSessionActive(context: Context, active: Boolean, endTimeMs: Long = 0L) {
        prefs(context).edit()
            .putBoolean(KEY_FOCUS_SESSION_ACTIVE, active)
            .putLong(KEY_FOCUS_END_TIME_MS, if (active) endTimeMs else 0L)
            .apply()
    }

    fun isStrictDoH(context: Context): Boolean =
        prefs(context).getBoolean(KEY_STRICT_DOH, true)

    fun setStrictDoH(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_STRICT_DOH, enabled).apply()
    }

    fun getBlockedDomains(context: Context): Set<String> =
        prefs(context).getStringSet(KEY_BLOCKED_DOMAINS, emptySet())?.toSet() ?: emptySet()

    fun getBlockedKeywords(context: Context): Set<String> =
        prefs(context).getStringSet(KEY_BLOCKED_KEYWORDS, emptySet())?.toSet() ?: emptySet()

    fun getBlockedPackages(context: Context): Set<String> =
        prefs(context).getStringSet(KEY_BLOCKED_PACKAGES, emptySet())?.toSet() ?: emptySet()

    fun saveRules(
        context: Context,
        domains: Set<String>,
        keywords: Set<String>,
        packages: Set<String>
    ) {
        val cleanDomains = domains.map { normalizeDomain(it) }.filter { it.isNotEmpty() }.toSet()
        val cleanKeywords = keywords.map { normalizeKeyword(it) }.filter { it.isNotEmpty() }.toSet()
        val cleanPackages = packages.map { it.trim() }.filter { it.isNotEmpty() }.toSet()
        prefs(context).edit()
            .putStringSet(KEY_BLOCKED_DOMAINS, cleanDomains)
            .putStringSet(KEY_BLOCKED_KEYWORDS, cleanKeywords)
            .putStringSet(KEY_BLOCKED_PACKAGES, cleanPackages)
            .apply()
    }

    fun getBlockedTodayCount(context: Context): Int {
        val sp = prefs(context)
        val savedDate = sp.getString(KEY_BLOCKED_DATE_KEY, null)
        return if (savedDate == todayKey()) sp.getInt(KEY_BLOCKED_TODAY_COUNT, 0) else 0
    }

    fun getLastBlockedTarget(context: Context): String? =
        prefs(context).getString(KEY_LAST_BLOCKED_TARGET, null)

    fun getLastBlockedAtMs(context: Context): Long =
        prefs(context).getLong(KEY_LAST_BLOCKED_AT_MS, 0L)

    fun recordBlocked(context: Context, target: String): Int {
        val sp = prefs(context)
        val today = todayKey()
        val savedDate = sp.getString(KEY_BLOCKED_DATE_KEY, null)
        val nextCount = if (savedDate == today) sp.getInt(KEY_BLOCKED_TODAY_COUNT, 0) + 1 else 1
        sp.edit()
            .putString(KEY_BLOCKED_DATE_KEY, today)
            .putInt(KEY_BLOCKED_TODAY_COUNT, nextCount)
            .putString(KEY_LAST_BLOCKED_TARGET, target)
            .putLong(KEY_LAST_BLOCKED_AT_MS, System.currentTimeMillis())
            .apply()
        return nextCount
    }

    fun normalizeDomain(raw: String): String {
        var value = raw.trim().lowercase(Locale.US)
        value = value.removePrefix("https://").removePrefix("http://")
        value = value.removePrefix("www.")
        val slash = value.indexOf('/')
        if (slash != -1) value = value.substring(0, slash)
        val query = value.indexOf('?')
        if (query != -1) value = value.substring(0, query)
        val colon = value.indexOf(':')
        if (colon != -1) value = value.substring(0, colon)
        return value.trim('.')
    }

    fun normalizeKeyword(raw: String): String {
        var value = raw.trim().lowercase(Locale.US)
        value = value.removePrefix("https://").removePrefix("http://")
        value = value.removePrefix("www.")
        return value.trimEnd('/')
    }
}
