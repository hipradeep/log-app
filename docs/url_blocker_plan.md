# Native-First System-Wide URL & App Blocker — Deep Implementation Plan (`log_app_firebase`)

## 1. Objective & Current Workspace State

### Goal
Build a **rock-solid, native-first** blocking engine in `log_app_firebase` that blocks distracting websites and native apps **from anywhere on Android** (Chrome, Brave, Firefox, Edge, Samsung Internet, in-app WebViews, clicked links, and standalone mobile apps like YouTube/Instagram), while surviving app termination and device reboots.

### What Already Exists in `log_app_firebase`
- **UI Preview & Navigation (already scaffolded in Flutter)**:
  - `lib/screens/url_blocker_screen.dart`: `Focus Blocker` screen with `DefaultTabController` (2 swipeable tabs: `Block List` and `Social Media`), top status card (`Always On` vs `Focus / Pomodoro Only`), and `AppPremiumFab`. *(Currently UI-preview state only; needs persistence + native engine wiring.)*
  - `lib/widgets/add_blocked_url_sheet.dart`: `GlassModalSheet` with URL normalization (`Domain` vs `URL Keyword`). *(Needs app-picker mode using native `PackageManager`.)*
  - `lib/screens/main_navigation_screen.dart`: `Focus Blocker` drawer item under the `Tools` section.
  - `lib/screens/manage_quick_actions_screen.dart` & `lib/widgets/dashboard_quick_actions.dart`: `Focus Blocker` quick action shortcut.
- **Native Capabilities Already Declared in `android/app/src/main/AndroidManifest.xml`**:
  - `INTERNET`, `ACCESS_NETWORK_STATE`, `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`, `POST_NOTIFICATIONS`, `PACKAGE_USAGE_STATS`, `QUERY_ALL_PACKAGES`.
  - No `shared_preferences` Flutter plugin is in `pubspec.yaml`; Flutter persists cache via `CacheService` (`path_provider` + `app_cache.json`), while Android native code uses `Context.getSharedPreferences(...)` (matching `PendingActivityWidgetProvider` and `WaterLogWidgetProvider`).

---

## 2. Why Native-First & Defense-in-Depth Architecture

Relying on a single Android mechanism leaves bypass holes (DoH, DNS cache, IPv6 leaks, native mobile apps). Combining **three native Kotlin components** closes every bypass vector with **zero new third-party Flutter dependencies**:

| Layer | Native Android Component | What It Blocks | Bypass Holes It Closes |
| :--- | :--- | :--- | :--- |
| **1. Network Firewall** | `UrlBlockerVpnService` (`VpnService`, DNS-only TUN) | **All domains & subdomains** across every browser, WebView, and app | Catches in-app WebViews and browsers without URL bar accessibility support |
| **2. UI & App Guard** | `UrlBlockerAccessibilityService` (`AccessibilityService`) | **Exact URL paths/keywords** (`/shorts`, `/reels`) + **native app packages** (`com.google.android.youtube`) | Catches **cached DNS**, **Chrome Secure DNS (DoH)**, **ECH**, and **native mobile apps** |
| **3. Instant Native Shield** | `BlockedOverlayActivity` (Native Kotlin Activity) | Renders instant (<30ms) lock/redirect screen over blocked app or browser | Prevents Flutter engine cold-start lag and avoids leaving the blocked tab open |

> **Single Source of Truth in Native `SharedPreferences` (`url_blocker_prefs`)**:
> All active rules (`blocked_domains`, `blocked_url_keywords`, `blocked_packages`), `blocker_enabled`, `focus_only`, `focus_session_active`, and `blocked_count` live natively in `SharedPreferences`. Even if Flutter is swiped away from Recents or the phone reboots, Android native services continue enforcing rules immediately.

---

## 3. Deep Technical Design — Native Android Layer (`android/app/src/main/`)

### 3.1 `AndroidManifest.xml` & XML Resources
1. **Permissions to Add**:
   - `android.permission.FOREGROUND_SERVICE`
   - `android.permission.FOREGROUND_SERVICE_SPECIAL_USE` *(mandatory on Android 14+ / API 34+ for VPN foreground services)*
   - `android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` *(for OEM background survival prompt)*
2. **Services & Activities to Register**:
   - `UrlBlockerVpnService`:
     - `android:permission="android.permission.BIND_VPN_SERVICE"`
     - `android:foregroundServiceType="specialUse"`
     - `android:exported="false"`
     - `<property android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE" android:value="Local DNS sinkhole for distraction and focus blocking" />`
     - `<intent-filter><action android:name="android.net.VpnService" /></intent-filter>`
   - `UrlBlockerAccessibilityService`:
     - `android:permission="android.permission.BIND_ACCESSIBILITY_SERVICE"`
     - `android:exported="false"`
     - `<intent-filter><action android:name="android.accessibilityservice.AccessibilityService" /></intent-filter>`
     - `<meta-data android:name="android.accessibilityservice" android:resource="@xml/url_blocker_accessibility_config" />`
   - `BlockedOverlayActivity`:
     - `android:exported="false"`
     - `android:launchMode="singleTask"`
     - `android:excludeFromRecents="true"`
     - `android:theme="@style/BlockedOverlayTheme"` *(translucent/soft-card native theme)*
3. **Accessibility XML (`res/xml/url_blocker_accessibility_config.xml`)**:
   ```xml
   <accessibility-service xmlns:android="http://schemas.android.com/apk/res/android"
       android:accessibilityEventTypes="typeWindowStateChanged|typeWindowContentChanged"
       android:accessibilityFeedbackType="feedbackGeneric"
       android:accessibilityFlags="flagDefault|flagReportViewIds|flagRetrieveInteractiveWindows"
       android:canRetrieveWindowContent="true"
       android:notificationTimeout="100"
       android:description="@string/url_blocker_accessibility_desc" />
   ```
4. **Boot & Package Update Resilience**:
   - Add `UrlBlockerBootReceiver` (or hook into `ActivityReminderBootReceiver`) listening to `BOOT_COMPLETED`, `MY_PACKAGE_REPLACED`, and `QUICKBOOT_POWERON` to auto-start `UrlBlockerVpnService` if `shouldBeBlocking(context)` is true and `VpnService.prepare(context) == null`.

---

### 3.2 Native Engine 1 — `UrlBlockerVpnService.kt` (Dual-Stack DNS Sinkhole)

#### A. DNS-Only TUN Routing (Zero Speed Penalty + No IPv6 Leaks)
Instead of routing all video/download TCP traffic through user-space, route **only DNS endpoints** into the TUN interface:
- **IPv4**: `addAddress("10.0.0.1", 32)`, `addDnsServer("10.0.0.2")`, `addRoute("10.0.0.2", 32)`
- **IPv6** *(prevents carrier/Wi-Fi dual-stack DNS leaks)*: `addAddress("fd00:1:fd00::1", 128)`, `addDnsServer("fd00:1:fd00::2")`, `addRoute("fd00:1:fd00::2", 128)`
- **Optional Strict DoH Blocking**: When `strictDoHBlock == true`, also add `/32` and `/128` routes for major public DoH/DoT resolver IPs (`8.8.8.8`, `8.8.4.4`, `1.1.1.1`, `1.0.0.1`, `9.9.9.9`, `149.112.112.112`, `94.140.14.14`, `94.140.15.15` + IPv6 equivalents) and drop port 443/853 packets hitting those IPs. In Chrome's default "Automatic" Secure DNS mode, failing DoH probes cause Chrome to fall back to OS DNS (`10.0.0.2`).
- **Self-Exclusion**: `addDisallowedApplication(packageName)` so the LOG app's own Firebase/upstream traffic never loops through the TUN.
- **Foreground Service Start**: Call `startForeground(NOTIF_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)` on API 34+, and `startForeground(NOTIF_ID, notification)` on older APIs.

#### B. Concurrent Non-Blocking Packet Processing
A single synchronous DNS read/forward loop stalls the entire device whenever one DNS lookup takes 200ms. Use a **2-stage concurrent architecture**:
1. **TUN Reader Thread**:
   - Reads raw packets from `FileInputStream(tunFd.fileDescriptor)` into a reusable `ByteArray(32767)`.
   - Inspects IP version (`version == 4` or `version == 6`) and protocol (`UDP = 17`), verifying destination port `53`.
   - Extracts DNS payload and parses RFC 1035 **QNAME** (handling label lengths safely and guarding against malformed/compressed pointer loops) and **QTYPE** (`A = 1`, `AAAA = 28`, `HTTPS/SVCB = 65`, etc.).
2. **Fast $O(k)$ Domain Match** *(where $k$ = label count, typically 2–4)*:
   - Rules live in an immutable `volatile Set<String>` swapped atomically on `ACTION_RELOAD_RULES`.
   - Walk suffixes of lowercased QNAME (`m.youtube.com` -> check `m.youtube.com`, then `youtube.com`).
   - **If Matched (Blocked)**:
     - Immediately synthesize DNS response on-thread with **RCODE = 3 (`NXDOMAIN`)** (works uniformly for `A`, `AAAA`, and `HTTPS/SVCB` QTYPE 65 so browsers neither connect to `0.0.0.0` nor obtain ECH keys).
     - Recompute IPv4 header checksum (RFC 1071) and UDP checksum (mandatory for IPv6 pseudo-header!).
     - Write packet back to `tunFd` via synchronized `tunWriter`, increment blocked stats in `BlockerPrefs`, and emit event to Flutter if attached.
   - **If Allowed**:
     - Submit `(ipHeaderInfo, dnsPayload)` to a bounded `ExecutorService` (`8` threads).
     - Worker creates a `DatagramSocket()`, calls **`protect(socket)`** (vital so the upstream packet bypasses the VPN!), sets `soTimeout = 2500`, sends to active network's real DNS server, wraps the DNS reply back in an IPv4/IPv6 + UDP response packet, and writes to `tunFd`.

#### C. Dynamic Upstream DNS Discovery (`NetworkCallback`)
- Use `ConnectivityManager.registerDefaultNetworkCallback(...)` to read `LinkProperties.dnsServers` of the underlying physical network (filtering out `10.0.0.2` / `fd00:1:fd00::2`), with `1.1.1.1` / `8.8.8.8` fallback. Switching between Wi-Fi and 5G mobile data stays seamless.
- Override `onRevoke()` to cleanly close `tunFd`, update `blocker_enabled = false` in `BlockerPrefs` if needed, notify Flutter via `EventChannel`, and call `stopSelf()`.

---

### 3.3 Native Engine 2 — `UrlBlockerAccessibilityService.kt` (URL Bar + App Guard)

#### A. Supported Browser Matrix (View IDs + Package Names)
Maintain a fast `Map<String, List<String>>` of browser packages to address bar `viewIdResName`s:
- **Chrome / Beta / Dev / Canary**: `com.android.chrome`, `com.chrome.beta`, `com.chrome.dev`, `com.chrome.canary` -> `<pkg>:id/url_bar`
- **Brave / Beta / Nightly**: `com.brave.browser`, `com.brave.browser_beta` -> `<pkg>:id/url_bar`
- **Microsoft Edge**: `com.microsoft.emmx` -> `com.microsoft.emmx:id/url_bar`
- **Samsung Internet**: `com.sec.android.app.sbrowser` -> `com.sec.android.app.sbrowser:id/location_bar_edit_text`, `com.sec.android.app.sbrowser:id/url_bar_text`
- **Mozilla Firefox / Focus**: `org.mozilla.firefox` -> `org.mozilla.firefox:id/mozac_browser_toolbar_url_view`, `org.mozilla.firefox:id/url_bar_title`; `org.mozilla.focus` -> `org.mozilla.focus:id/display_url`
- **Opera / Opera Mini**: `com.opera.browser`, `com.opera.mini.native` -> `<pkg>:id/url_field`
- **DuckDuckGo**: `com.duckduckgo.mobile.android` -> `com.duckduckgo.mobile.android:id/omnibarTextInput`
- **Vivaldi / Kiwi / Cromite**: `com.vivaldi.browser:id/url_bar`, `com.kiwibrowser.browser:id/url_bar`, `org.cromite.cromite:id/url_bar`

#### B. Event Processing & Anti-False-Positive Logic
1. **Early Return Gate**:
   - Check in-memory `isBlockingCurrentlyActive` first (`O(1)` boolean). If `false`, return immediately with zero allocations.
   - Ignore `packageName == context.packageName` (never block `LOG` itself) and ignore system UI (`com.android.systemui`).
2. **Layer 1 — Instant App Package Blocking (`TYPE_WINDOW_STATE_CHANGED`)**:
   - If `pkg in blockedPackages` (e.g. `com.google.android.youtube` or any user-picked app):
     - Trigger cooldown check (`now - lastTriggerMs < 1200ms` -> skip duplicate burst).
     - Execute `performGlobalAction(GLOBAL_ACTION_HOME)` and launch `BlockedOverlayActivity` with `type = "app"`, `target = appName`.
3. **Layer 2 — Browser URL Bar Inspection (`TYPE_WINDOW_STATE_CHANGED | TYPE_WINDOW_CONTENT_CHANGED`)**:
   - Only run if `pkg in SUPPORTED_BROWSERS`.
   - Fetch `rootInActiveWindow ?: event.source ?: return`.
   - Lookup URL node(s) by view ID.
   - **Critical UX Guard — `if (node.isFocused) return`**:
     - When `isFocused == true`, the user is mid-typing in the omnibox (e.g. typing a search query `"how to uninstall youtube"` or still typing `"y"`). Only evaluate once navigation commits (`isFocused == false` and text is a URL/domain/path).
   - Normalize extracted URL text (strip `https://`, `http://`, `www.`, lowercase) and check:
     - Host match against `blockedDomains` (catches DoH / cached DNS!).
     - Substring/path match against `blockedUrlKeywords` (e.g. `youtube.com/shorts`, `instagram.com/reels`).
   - **If Matched**:
     - Record blocked attempt + emit event.
     - Run `performGlobalAction(GLOBAL_ACTION_BACK)` (exits the tab/page rather than leaving the blocked URL active in foreground), then launch `BlockedOverlayActivity` (`type = "url"`, `target = matchedRule`).

---

### 3.4 Native Engine 3 — `BlockedOverlayActivity.kt` & `BlockerManager.kt`

#### `BlockerManager.kt` (Central Native Coordinator)
- Holds all native state in `SharedPreferences("url_blocker_prefs")` + in-memory cache + listeners.
- Computes effective active state:
  ```kotlin
  fun isEffectiveBlockingActive(context: Context): Boolean {
      val enabled = isMasterEnabled(context)
      if (!enabled) return false
      return if (isFocusOnlyMode(context)) isFocusSessionActive(context) else true
  }
  ```
- **Native Focus-Mode Timer Failsafe**:
  - When Flutter starts a Pomodoro session (`setFocusSessionActive(true, endTimeMs)`), `BlockerManager` schedules an `AlarmManager` fallback (using existing `SCHEDULE_EXACT_ALARM` permission) so even if the user swipes `LOG` away while a Pomodoro finishes, `FocusOnly` blocking automatically stops at `endTimeMs` (and stops if the user taps Stop in `PomodoroTimerActionReceiver`).
- **Installed Apps Query (`PackageManager`)**:
  - Uses existing `QUERY_ALL_PACKAGES` permission to list launchable apps (`ACTION_MAIN` + `CATEGORY_LAUNCHER`), excluding `LOG` and default launchers, returning `appName` + `packageName` sorted alphabetically for the Flutter App Picker.

#### `BlockedOverlayActivity.kt`
- Pure native XML layout (`res/layout/activity_blocked_overlay.xml`) styled in LOG's Lavender Soft palette (supports dark/light `values-night`).
- Displays:
  - Shield icon + `"Blocked by LOG Focus"`
  - Blocked target (`youtube.com`, `youtube.com/shorts`, or `YouTube`)
  - Today's blocked count (`Blocked X distractions today`)
  - **"Go Home"** button -> fires `Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)` + `finish()`
  - **"Open Focus Blocker"** button -> opens `MainActivity` to `UrlBlockerScreen` (optional/hidden if strict lock enabled).

---

## 4. Native <-> Flutter Bridge (`MainActivity.kt`)

### 4.1 `MethodChannel`: `"com.pradeepapp.log/url_blocker"`
| Method | Native Behavior | Return |
| :--- | :--- | :--- |
| `getStatus` | Returns `{ vpnGranted, accessibilityEnabled, batteryOptimizedIgnored, vpnRunning, masterEnabled, focusOnlyMode, focusSessionActive, effectiveActive, strictDoH, blockedTodayCount, lastBlockedTarget, lastBlockedAtMs }` | `Map<String, Any?>` |
| `requestVpnPermission` | Calls `VpnService.prepare(this)`; if non-null, launches via `startActivityForResult` and resolves pending `MethodChannel.Result` in `onActivityResult` | `bool` |
| `openAccessibilitySettings` | Opens `Settings.ACTION_ACCESSIBILITY_SETTINGS` | `bool` |
| `openAppInfoSettings` | Opens `Settings.ACTION_APPLICATION_DETAILS_SETTINGS` for `package:$packageName` *(vital for Android 13+ "Allow restricted settings" on sideloaded APKs)* | `bool` |
| `requestIgnoreBatteryOptimizations` | Opens `Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` for `package:$packageName` | `bool` |
| `setMasterEnabled(bool)` | Saves `blocker_enabled`, starts/stops `UrlBlockerVpnService` & updates `UrlBlockerAccessibilityService` state | `bool` |
| `setFocusOnlyMode(bool)` | Saves `focus_only`, starts/stops VPN depending on `focusSessionActive` | `bool` |
| `setStrictDoH(bool)` | Saves `strict_doh`, reloads VPN routes if running | `bool` |
| `setFocusSessionActive(bool active, int? endTimeMs)` | Updates native Pomodoro active flag, manages failsafe alarm, starts/stops VPN when `focus_only == true` | `bool` |
| `syncRules({ domains, keywords, packages })` | Atomically saves normalized rule sets to `url_blocker_prefs` and notifies running VPN + Accessibility services (`ACTION_RELOAD_RULES`) | `bool` |
| `getInstalledApps()` | Runs on background thread via `Executors.newSingleThreadExecutor()`, returns `List<Map<packageName, appName>>` | `List<Map>` |

### 4.2 `EventChannel`: `"com.pradeepapp.log/url_blocker_events"`
Pushes real-time native changes to Flutter while the app is open:
- VPN revoked by another VPN (`vpnRevoked`)
- VPN started/stopped (`serviceStateChanged`)
- Accessibility connected/disconnected (`accessibilityChanged`)
- Distraction blocked (`targetBlocked` with updated `blockedTodayCount` + `lastBlockedTarget`)

---

## 5. Flutter Architecture & UI Upgrades (`lib/`)

### 5.1 Models, Service & Controller (Zero New Packages)
1. **`lib/models/url_blocker_models.dart`**:
   - Clean public models (`BlockedRuleItem`, `SocialPlatformRule`, `InstalledAppInfo`, `BlockerNativeStatus`, `UrlBlockMatchType`) with JSON serialization for `CacheService`.
2. **`lib/services/url_blocker_service.dart`** *(registered in `lib/services/service_locator.dart`)*:
   - Wraps `MethodChannel('com.pradeepapp.log/url_blocker')` and `EventChannel('com.pradeepapp.log/url_blocker_events')`.
   - Persists rule list & social platform toggles in `CacheService` (`app_cache.json`), computes effective `{ domains, keywords, packages }` sets (expanding social platforms to both their web domains—including mobile/API aliases like `youtu.be`, `youtubei.googleapis.com` when blocking YouTube—and their package names), and calls `syncRules`.
   - Hooks into `PomodoroManager.instance.isRunningNotifier` / `isSessionActiveNotifier` so starting/stopping Pomodoro automatically invokes `setFocusSessionActive(...)`.
3. **`lib/controllers/url_blocker_controller.dart`** (`ChangeNotifier`):
   - Single controller holding screen state, permission flags, installed apps cache, rule CRUD, social toggles, and `EventChannel` subscription (properly disposed in `dispose()`).
   - Follows `.agents/rules/aa-rules.md` and `optimize.md` (`ListenableBuilder` scoped to cards/lists, `ValueKey` on list rows, `AppTheme` & `AppSpacers` only).

### 5.2 Upgrade Existing UI Files
1. **`lib/screens/url_blocker_screen.dart`**:
   - Connect existing `_BlockerStatusCard`, `_BlockListTab`, and `_SocialMediaTab` to `UrlBlockerController`.
   - Add a **Native Setup / Permission Checklist Card** (collapses cleanly once all 3 are granted):
     - **VPN Firewall** (`Grant` -> triggers `VpnService.prepare`)
     - **Accessibility Guard** (`Enable` -> opens Accessibility Settings + shows an **Android 13+ "Restricted Setting?" 3-step helper sheet** with a direct `"Open App Info"` button if sideloaded)
     - **Battery Unrestricted** (`Allow` -> prevents OEM background kill)
   - Keep **two swipeable tabs (`TabBar` + `TabBarView`)**:
     - **Tab 1 — `Block List`**: Unified list of blocked URLs, URL keywords, and installed Apps (with `URL` / `Keyword` / `App` badges, individual toggle, and delete).
     - **Tab 2 — `Social Media`**: Curated social media platforms with 1-tap toggle blocking both domain(s) + native Android app package, plus `Block All` / `Unblock All`.
   - Display live `blockedTodayCount` in the status card and show a **Strict DoH Blocking** toggle in an expandable settings row.
2. **`lib/widgets/add_blocked_url_sheet.dart`**:
   - Add a segmented toggle at top of `GlassModalSheet`: **Website / URL** vs **Installed App**.
   - **Website / URL**: Existing normalized input + `Domain` vs `URL Keyword` chips.
   - **Installed App**: Searchable list (debounced 250ms) populated from native `getInstalledApps()` so any installed app on the phone can be blocked in 1 tap.

---

## 6. Critical Edge Cases & Android 13–15 Gotchas

1. **Android 13+ Sideloaded APK "Restricted Settings"**:
   - If the app is sideloaded via APK instead of Play Store, Android blocks toggling `AccessibilityService` with *"Restricted setting"*.
   - **Plan**: Provide an in-app 3-step guide + 1-tap `openAppInfoSettings()` button (`App Info -> ⋮ menu -> Allow restricted settings -> Enable in Accessibility`).
2. **Android Single Active VPN Limit**:
   - Android permits only 1 active VPN at a time. If the user connects a third-party VPN, `onRevoke()` fires on `UrlBlockerVpnService`; `AccessibilityService` still keeps working for browser URLs and native apps, and the UI shows `"VPN paused (another VPN active)"`.
3. **Private DNS (Android Settings -> Private DNS)**:
   - System-level Private DNS (`dns.google` / `one.one.one.one` over TLS port 853) bypasses port-53 DNS if not intercepted. Blocking port 853 in `strictDoH` or notifying the user when `LinkProperties.isPrivateDnsActive` is `true` handles this transparently (Android API 28+ exposes `linkProperties.isPrivateDnsActive`!).
4. **OEM Background Killers (MIUI / HyperOS / ColorOS / OneUI)**:
   - Combining `FOREGROUND_SERVICE_SPECIAL_USE`, `AccessibilityService` (system-bound), `ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`, and `BOOT_COMPLETED` gives maximum background survival across Android OEMs.
5. **Social Media Domain Aliases**:
   - Blocking `YouTube` in the Social Media tab maps not just to `youtube.com`, but also `m.youtube.com`, `youtu.be`, `youtube-nocookie.com`, and package `com.google.android.youtube` (+ optional `youtubei.googleapis.com` for app API).
   - Blocking `X (Twitter)` maps to `x.com` + `twitter.com` + `t.co` + `com.twitter.android`.
   - Blocking `Instagram` maps to `instagram.com` + `com.instagram.android`.

---

## 7. Step-by-Step Implementation Order

1. **Phase 1 — Native Core & Manifest**:
   - Update `AndroidManifest.xml`, add `res/xml/url_blocker_accessibility_config.xml`, `res/layout/activity_blocked_overlay.xml`, and `BlockerPrefs.kt` / `BlockerManager.kt`.
2. **Phase 2 — Native Services & Overlay**:
   - Implement `UrlBlockerVpnService.kt` (dual-stack IPv4/IPv6 DNS sinkhole + concurrent `ExecutorService` upstream forwarding + `NetworkCallback` + `isPrivateDnsActive` check).
   - Implement `UrlBlockerAccessibilityService.kt` (browser URL-bar node matching + `isFocused` guard + instant package blocker).
   - Implement `BlockedOverlayActivity.kt` & `UrlBlockerBootReceiver.kt`.
3. **Phase 3 — Native Bridge**:
   - Wire `com.pradeepapp.log/url_blocker` (`MethodChannel`) + `com.pradeepapp.log/url_blocker_events` (`EventChannel`) + `onActivityResult` for `VpnService.prepare` in `MainActivity.kt`, and hook Pomodoro notification stop action in `PomodoroTimerActionReceiver.kt`.
4. **Phase 4 — Flutter Service, Controller & UI Wiring**:
   - Create `url_blocker_models.dart`, `url_blocker_service.dart` (in `service_locator.dart`), `url_blocker_controller.dart`, and wire `PomodoroManager` focus hook.
   - Upgrade `url_blocker_screen.dart` & `add_blocked_url_sheet.dart` from preview data to live native state + installed-app picker + Android 13+ restricted-settings helper.
5. **Phase 5 — Real-Device Verification Checklist**:
   - [ ] Test on physical Android device (VPN does not work reliably on all emulator configurations without network routing): verify `VpnService.prepare` grant/deny and `EventChannel` revoke callback.
   - [ ] Test Chrome (with Secure DNS On & Off), Brave, Firefox, and an in-app WebView (e.g. clicking a link inside WhatsApp/Notes) for both `Domain` and `URL Keyword` (`/shorts`, `/reels`).
   - [ ] Test Social Media toggle blocks both website and native mobile app (e.g. YouTube, Instagram) with instant `BlockedOverlayActivity`.
   - [ ] Verify typing `"youtube"` in Chrome omnibox while `isFocused == true` does NOT prematurely fire until navigation commits (`isFocused == false`).
   - [ ] Verify `Focus / Pomodoro Only` mode auto-starts when Pomodoro starts and auto-stops when Pomodoro ends—even if the Flutter app is swiped away.
   - [ ] Verify `Always On` mode persists across app swipe-away and device reboot (`BOOT_COMPLETED`).
