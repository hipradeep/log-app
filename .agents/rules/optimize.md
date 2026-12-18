---
trigger: always_on
---

FLUTTER OPTIMIZATION MASTER INDEX - "ANTI-GRAVITY AUDIT SUITE"
==============================================================

Run this audit suite on any feature, screen, controller, or data routine before shipping or debugging performance.

Optimization is partitioned into two specialized domains:
1. **[Data & State Optimization](file:///.agents/rules/optimize_data.md)** – Controllers, streams, in-memory collections, algorithmic lookups, and memory lifecycle.
2. **[View & UI Optimization](file:///.agents/rules/optimize_view.md)** – Widget trees, rebuild boundaries, layout passes, GPU paint costs, and list virtualization.

---

1. DATA & STATE OPTIMIZATION DIRECTORY
---------------------------------------
> Full detailed specifications: **[optimize_data.md](file:///.agents/rules/optimize_data.md)**

* **Rule 1: Build-Time Data Processing Gravity** – Never run `.where()`, `.sort()`, or deduplication inside `build()`.
* **Rule 2: Algorithmic Lookup Gravity** – Index records into $O(1)$ `Map<String, T>` / `Set<String>` instead of repeated nested list scans.
* **Rule 3: FutureBuilder Re-Execution Gravity** – Cache `Future` in `initState()` or controller; never instantiate inside `build()`.
* **Rule 4: Stream Subscription & Scope Gravity** – Ingest streams in dedicated `ChangeNotifier` controllers or scope `StreamBuilder` strictly to leaf widgets.
* **Rule 5: Controller & Resource Disposal Gravity** – Always cancel `StreamSubscription` / `Timer` and call `.dispose()` on controllers in `dispose()`.
* **Rule 6: Expensive Object Allocation Gravity** – Cache `DateFormat`, `RegExp`, and parsers as `static final` class constants.
* **Rule 7: State Controller Granularity Gravity** – Segregate monolithic controllers into domain-specific controllers; use `ValueNotifier` for small primitives.
* **Rule 8: Watch vs Read Gravity** – Use one-time read access (`AppProvider.read` / `context.read`) for button callbacks, dialogs, and navigation.
* **Rule 9: Reactive Cached Settings & Storage Gravity** – Expose broadcast streams or notifiers from storage services instead of static one-off Futures.
* **Rule 10: Build Purity Gravity** – Zero side effects in `build()` (no API calls, database writes, or navigation dispatches).
* **Rule 11: Debounce & Throttle Input Gravity** – Debounce search inputs (250–350ms) to eliminate redundant queries and rebuild storms.
* **Rule 12: Immutable Collection Churn Gravity** – Avoid continuous intermediate list copying and `.copyWith()` allocations in tight inner loops.

---

2. VIEW & UI OPTIMIZATION DIRECTORY
------------------------------------
> Full detailed specifications: **[optimize_view.md](file:///.agents/rules/optimize_view.md)**

* **Rule 1: Const Gravity** – Wrap all static widgets, text, icons, and edge insets with `const`.
* **Rule 2: Build Method Gravity** – Keep screen `build()` under ~40 lines; extract UI sections into separate `const StatelessWidget` classes.
* **Rule 3: Builder & Consumer Static Child Gravity** – Pass non-reactive subtrees to the `child:` parameter of `ListenableBuilder` / `AnimatedBuilder`.
* **Rule 4: Granular Listenable Scope Gravity** – Push `ListenableBuilder` down to the smallest possible leaf widget displaying dynamic data.
* **Rule 5: Helper Function vs StatelessWidget Gravity** – Replace class helper methods (`_buildCell()`) with dedicated `const StatelessWidget` widgets.
* **Rule 6: Function Reference Gravity** – Use named class methods (`onPressed: _handleTap`) instead of inline closures in `build()`.
* **Rule 7: Repaint Boundary Gravity** – Wrap animations, charts, and custom painters in `RepaintBoundary` to isolate canvas repaints.
* **Rule 8: Selective MediaQuery Gravity** – Use `MediaQuery.sizeOf`, `paddingOf`, and `viewInsetsOf` to avoid keyboard rebuild storms.
* **Rule 9: List Virtualization & ShrinkWrap Gravity** – Never use `shrinkWrap: true` inside scrollable screens; use `CustomScrollView` with `SliverList`.
* **Rule 10: Fixed Extent List Gravity** – Supply `itemExtent` or `prototypeItem` for lists with uniform row heights.
* **Rule 11: Dynamic Item Keys Gravity** – Assign `ValueKey(item.id)` to dynamic, reorderable, or dismissible list items.
* **Rule 12: Opacity SaveLayer Gravity** – Avoid `Opacity` widget; use `AppTheme` colors with `.withValues(alpha: ...)` or `DecoratedBox`.
* **Rule 13: Intrinsic Dimensions Gravity** – Avoid `IntrinsicHeight` and `IntrinsicWidth` in scroll views to prevent $O(N^2)$ layout passes.
* **Rule 14: Scroll & Animation Listener Gravity** – Never call screen-level `setState()` inside scroll/animation controller listeners.
* **Rule 15: Tab & Page State Retention Gravity** – Mix in `AutomaticKeepAliveClientMixin` with `wantKeepAlive = true` to preserve tab scroll state.
* **Rule 16: CustomPainter ShouldRepaint Gravity** – Return `oldDelegate.value != value` instead of unconditionally returning `true`.
* **Rule 17: Static Background Layer Gravity** – Wrap static calendar/timeline background grids in `RepaintBoundary`.
* **Rule 18: Image Caching & Isolation Gravity** – Extract images into dedicated widgets and specify cache dimensions (`cacheWidth`, `cacheHeight`).
* **Rule 19: Theme & Spacer Standardization Gravity** – Strictly use `AppSpacers` (`VGapMd()`, `HGapSm()`) and `AppTheme` design tokens.
* **Rule 20: DevTools & Profile Mode Gravity** – Verify frame times and track widget rebuild counts in Profile mode before shipping.

---

COMBINED AUDIT SCORE (ANTI-GRAVITY CHECK)
=========================================
Total Checkpoints: 12 (Data) + 20 (View) = 32 Rules

32 / 32 = Production Grade (Zero Jank / Zero Leak)
27 – 31 = Very Good
22 – 26 = Acceptable (Fix remaining warnings soon)
16 – 21 = Needs Optimization
Below 16 = High Risk of Lag & UI Jank