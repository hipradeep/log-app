package com.pradeepapp.log

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.content.Intent
import android.os.Build
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import java.util.Locale

class UrlBlockerAccessibilityService : AccessibilityService() {

    companion object {
        private const val COOLDOWN_MS = 800L
        private const val CONTENT_EVENT_THROTTLE_MS = 250L
        private const val YOUTUBE_PACKAGE = "com.google.android.youtube"

        private val YOUTUBE_SHORTS_VIEW_IDS = listOf(
            "com.google.android.youtube:id/reel_recycler",
            "com.google.android.youtube:id/reel_player_page_container",
            "com.google.android.youtube:id/reel_watch_fragment_root",
            "com.google.android.youtube:id/shorts_container"
        )

        private val BROWSER_URL_BAR_IDS: Map<String, List<String>> = mapOf(
            "com.android.chrome" to listOf("com.android.chrome:id/url_bar"),
            "com.chrome.beta" to listOf("com.chrome.beta:id/url_bar"),
            "com.chrome.dev" to listOf("com.chrome.dev:id/url_bar"),
            "com.chrome.canary" to listOf("com.chrome.canary:id/url_bar"),
            "com.brave.browser" to listOf("com.brave.browser:id/url_bar"),
            "com.brave.browser_beta" to listOf("com.brave.browser_beta:id/url_bar"),
            "com.microsoft.emmx" to listOf("com.microsoft.emmx:id/url_bar"),
            "com.sec.android.app.sbrowser" to listOf(
                "com.sec.android.app.sbrowser:id/location_bar_edit_text",
                "com.sec.android.app.sbrowser:id/url_bar_text"
            ),
            "org.mozilla.firefox" to listOf(
                "org.mozilla.firefox:id/mozac_browser_toolbar_url_view",
                "org.mozilla.firefox:id/url_bar_title"
            ),
            "org.mozilla.firefox_beta" to listOf(
                "org.mozilla.firefox_beta:id/mozac_browser_toolbar_url_view"
            ),
            "org.mozilla.focus" to listOf("org.mozilla.focus:id/display_url"),
            "com.opera.browser" to listOf("com.opera.browser:id/url_field"),
            "com.opera.mini.native" to listOf("com.opera.mini.native:id/url_field"),
            "com.duckduckgo.mobile.android" to listOf("com.duckduckgo.mobile.android:id/omnibarTextInput"),
            "com.vivaldi.browser" to listOf("com.vivaldi.browser:id/url_bar"),
            "com.kiwibrowser.browser" to listOf("com.kiwibrowser.browser:id/url_bar"),
            "org.cromite.cromite" to listOf("org.cromite.cromite:id/url_bar")
        )

        @Volatile
        private var blockedDomains: Set<String> = emptySet()

        @Volatile
        private var blockedKeywords: Set<String> = emptySet()

        @Volatile
        private var blockedPackages: Set<String> = emptySet()

        @Volatile
        private var blockingActive: Boolean = false

        @Volatile
        private var rulesVersion: Int = 0

        fun reloadRules(context: Context) {
            blockedDomains = BlockerPrefs.getBlockedDomains(context)
            blockedKeywords = BlockerPrefs.getBlockedKeywords(context)
            blockedPackages = BlockerPrefs.getBlockedPackages(context)
            blockingActive = BlockerManager.isEffectiveBlockingActive(context)
            rulesVersion++
        }
    }

    private var lastTriggerMs: Long = 0L
    private var lastTriggerKey: String = ""
    private var lastContentCheckMs: Long = 0L
    private var lastAllowedUrlKey: String = ""
    private var seenRulesVersion: Int = 0
    private val appNameCache = HashMap<String, String>(16)

    override fun onServiceConnected() {
        super.onServiceConnected()
        reloadRules(applicationContext)
        BlockerManager.emitEvent(
            mapOf(
                "type" to "accessibilityChanged",
                "status" to BlockerManager.getStatusMap(applicationContext)
            )
        )
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null || !blockingActive) return
        val pkg = event.packageName?.toString() ?: return
        if (pkg == packageName || pkg == "com.android.systemui") return

        // Layer 1: Instant foreground app blocking on BOTH state and content events
        // (catches apps resumed from recents, PiP, quick-switch, or already open when blocking starts).
        if (blockedPackages.contains(pkg)) {
            val appName = resolveAppName(pkg)
            triggerBlock(
                key = "app:$pkg",
                type = "app",
                target = appName,
                useHomeAction = true
            )
            return
        }

        // Layer 1b: In-app YouTube Shorts blocking when a keyword rule contains "shorts".
        if (pkg == YOUTUBE_PACKAGE && hasShortsKeywordRule()) {
            if (event.eventType == AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED) {
                val now = System.currentTimeMillis()
                if (now - lastContentCheckMs < CONTENT_EVENT_THROTTLE_MS) return
                lastContentCheckMs = now
            }
            val root = rootInActiveWindow ?: event.source ?: return
            try {
                if (isNodeVisibleByIds(root, YOUTUBE_SHORTS_VIEW_IDS)) {
                    triggerBlock(
                        key = "yt_shorts",
                        type = "url",
                        target = "YouTube Shorts",
                        useHomeAction = false
                    )
                    return
                }
            } finally {
                recycleQuietly(root)
            }
            return
        }

        // Layer 2: Browser URL bar inspection (catches DoH, cached DNS, and URL keywords like /shorts)
        val viewIds = BROWSER_URL_BAR_IDS[pkg] ?: return
        if (blockedDomains.isEmpty() && blockedKeywords.isEmpty()) return

        // Throttle high-frequency scroll/content events; keep window-state transitions instant.
        if (event.eventType == AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED) {
            val now = System.currentTimeMillis()
            if (now - lastContentCheckMs < CONTENT_EVENT_THROTTLE_MS) return
            lastContentCheckMs = now
        }

        val root = rootInActiveWindow ?: event.source ?: return
        try {
            val currentVersion = rulesVersion
            if (seenRulesVersion != currentVersion) {
                lastAllowedUrlKey = ""
                seenRulesVersion = currentVersion
            }
            val urlText = extractUrlText(root, viewIds) ?: return
            val cacheKey = "$pkg|$urlText"
            if (cacheKey == lastAllowedUrlKey) return

            val matchedRule = findMatchingUrlRule(urlText)
            if (matchedRule == null) {
                lastAllowedUrlKey = cacheKey
                return
            }
            lastAllowedUrlKey = ""
            triggerBlock(
                key = "url:$pkg:$matchedRule",
                type = "url",
                target = matchedRule,
                useHomeAction = false
            )
        } finally {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                try {
                    @Suppress("DEPRECATION")
                    root.recycle()
                } catch (_: Exception) {}
            }
        }
    }

    private fun hasShortsKeywordRule(): Boolean =
        blockedKeywords.any { it.contains("shorts") }

    private fun isNodeVisibleByIds(root: AccessibilityNodeInfo, viewIds: List<String>): Boolean {
        for (viewId in viewIds) {
            val nodes = try {
                root.findAccessibilityNodeInfosByViewId(viewId)
            } catch (_: Exception) {
                emptyList()
            }
            for (node in nodes) {
                val visible = node.isVisibleToUser
                recycleQuietly(node)
                if (visible) return true
            }
        }
        return false
    }

    private fun recycleQuietly(node: AccessibilityNodeInfo) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            try {
                @Suppress("DEPRECATION")
                node.recycle()
            } catch (_: Exception) {}
        }
    }

    private fun extractUrlText(root: AccessibilityNodeInfo, viewIds: List<String>): String? {
        for (viewId in viewIds) {
            val nodes = try {
                root.findAccessibilityNodeInfosByViewId(viewId)
            } catch (_: Exception) {
                emptyList()
            }
            for (node in nodes) {
                try {
                    // Never interrupt while user is actively typing in the omnibox
                    if (node.isFocused) return null
                    val raw = node.text?.toString()?.trim()
                    if (!raw.isNullOrEmpty()) return raw
                } finally {
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                        try {
                            @Suppress("DEPRECATION")
                            node.recycle()
                        } catch (_: Exception) {}
                    }
                }
            }
        }
        return null
    }

    private fun findMatchingUrlRule(rawUrl: String): String? {
        val normalized = BlockerPrefs.normalizeKeyword(rawUrl)
        if (normalized.isEmpty()) return null

        // Check path/keyword rules first (e.g. youtube.com/shorts)
        for (keyword in blockedKeywords) {
            if (normalized.contains(keyword)) return keyword
        }

        // Check domain rules against extracted host
        val host = BlockerPrefs.normalizeDomain(rawUrl)
        if (host.isEmpty()) return null
        var candidate = host
        while (candidate.isNotEmpty()) {
            if (blockedDomains.contains(candidate)) return candidate
            val dot = candidate.indexOf('.')
            if (dot == -1) break
            candidate = candidate.substring(dot + 1)
        }
        return null
    }

    private fun triggerBlock(key: String, type: String, target: String, useHomeAction: Boolean) {
        val now = System.currentTimeMillis()
        if (key == lastTriggerKey && (now - lastTriggerMs) < COOLDOWN_MS) return
        lastTriggerKey = key
        lastTriggerMs = now

        BlockerManager.notifyBlocked(applicationContext, target)

        performGlobalAction(if (useHomeAction) GLOBAL_ACTION_HOME else GLOBAL_ACTION_BACK)

        val overlayIntent = Intent(this, BlockedOverlayActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra(BlockedOverlayActivity.EXTRA_TYPE, type)
            putExtra(BlockedOverlayActivity.EXTRA_TARGET, target)
            putExtra(BlockedOverlayActivity.EXTRA_COUNT, BlockerPrefs.getBlockedTodayCount(applicationContext))
        }
        startActivity(overlayIntent)
    }

    private fun resolveAppName(pkg: String): String {
        appNameCache[pkg]?.let { return it }
        val resolved = try {
            val info = packageManager.getApplicationInfo(pkg, 0)
            packageManager.getApplicationLabel(info).toString()
        } catch (_: Exception) {
            pkg.substringAfterLast('.').replaceFirstChar {
                if (it.isLowerCase()) it.titlecase(Locale.US) else it.toString()
            }
        }
        appNameCache[pkg] = resolved
        return resolved
    }

    override fun onInterrupt() {}

    override fun onDestroy() {
        super.onDestroy()
        BlockerManager.emitEvent(
            mapOf(
                "type" to "accessibilityChanged",
                "status" to BlockerManager.getStatusMap(applicationContext)
            )
        )
    }
}
