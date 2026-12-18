---
trigger: always_on
---

FLUTTER VIEW & UI OPTIMIZATION AUDIT RULE - "VIEW GRAVITY CHECK"
=================================================================

Run this rule before shipping or debugging widget trees, animations, layouts, and screen render performance.

---

RULE 1: CONST GRAVITY
---------------------
Check: Are all static widgets, text, icons, and decors wrapped with const?
Test:  Add const to a widget. If Flutter compiles fine, you MUST add const.
Fail:  Any Text('static string'), Icon(Icons.star), or EdgeInsets.all(16) without const.
Fix:   Mark constructors and static widget subtrees with `const` so Flutter reuses element nodes without rebuilding them.

---

RULE 2: BUILD METHOD GRAVITY
-----------------------------
Check: Is your build() method longer than ~40 lines?
Test:  Count lines inside build(). If more than 40 lines, it is doing too much.
Fail:  Large build() with mixed static + dynamic widgets causing everything to rebuild together.
Fix:   Extract static or decoupled sections into separate `const StatelessWidget` classes.

---

RULE 3: BUILDER & CONSUMER STATIC CHILD GRAVITY
------------------------------------------------
Check: Does ListenableBuilder, AnimatedBuilder, ValueListenableBuilder, or Consumer wrap static subtrees without passing them to child?
Test:  Look inside the builder callback: does HeavyWidget() or any child NOT depend on the listenable?
Fail:  Heavy static widgets instantiated inside the builder callback on every notification tick.
Fix:   Pass static/non-reactive widgets into the child: parameter and consume that child inside the builder:
       ListenableBuilder(
         listenable: myController,
         child: const HeavyStaticHeader(),
         builder: (context, child) => Column(children: [child!, Text(myController.title)]),
       )

---

RULE 4: GRANULAR LISTENABLE SCOPE GRAVITY
------------------------------------------
Check: Is ListenableBuilder wrapping entire screens or large layout branches?
Test:  Check the scope of ListenableBuilder, ValueListenableBuilder, or AppProvider.watch(context).
Fail:  Wrapping Scaffold or top-level Column in a listener when only a counter badge or progress bar updates.
Fix:   Push builders down to the smallest possible leaf widget that directly displays the updated value.

---

RULE 5: HELPER FUNCTION VS STATELSSWIDGET GRAVITY
--------------------------------------------------
Check: Are you using helper methods (like _buildCell(), _buildHeader()) to return widgets inside build()?
Test:  Search build() for items.map((i) => _buildRow(i)).toList() or calling private widget-builder methods.
Fail:  Helper methods do not have their own BuildContext lifecycle; any parent rebuild forces all children to rebuild unconditionally.
Fix:   Extract helper methods into dedicated `const StatelessWidget` classes.

---

RULE 6: FUNCTION REFERENCE GRAVITY
------------------------------------
Check: Are onPressed / onTap callbacks using inline anonymous closures inside build()?
Test:  Search for `() => ...` inside build() on buttons or gesture recognizers.
Fail:  ElevatedButton(onPressed: () => doSomething()) allocating a new closure object on every build frame.
Fix:   Extract to a named class method: `onPressed: _handlePress`.

---

RULE 7: REPAINT BOUNDARY GRAVITY
----------------------------------
Check: Do you have animations, progress rings, charts, or heavy custom painters on screen?
Test:  Identify any AnimatedWidget, Lottie, CustomPainter, or chart widget.
Fail:  Heavy animated widget sitting directly inside Column/Stack without render isolation, forcing the entire screen to repaint on every tick.
Fix:   Wrap with RepaintBoundary:
       RepaintBoundary(child: HeavyAnimatedWidget())

---

RULE 8: SELECTIVE MEDIAQUERY GRAVITY
-------------------------------------
Check: Is MediaQuery.of(context) read higher than necessary, or read broadly for size/insets?
Test:  Search for MediaQuery.of(context).size or MediaQuery.of(context).viewInsets.
Fail:  Entire screen rebuilds when the soft keyboard toggles (viewInsets change), even when only screen width was read.
Fix:   Use surgical Flutter 3.10+ accessors:
       MediaQuery.sizeOf(context)
       MediaQuery.viewInsetsOf(context)
       MediaQuery.paddingOf(context)

---

RULE 9: LIST VIRTUALIZATION & SHRINKWRAP GRAVITY
-------------------------------------------------
Check: Are dynamic lists built with ListView(children: ...) or using shrinkWrap: true inside scroll views?
Test:  Search for ListView(children: items.map(...)) or shrinkWrap: true.
Fail:  - ListView without builder: instantiates all off-screen widgets at once.
       - shrinkWrap: true inside SingleChildScrollView: destroys virtualization, laying out 100% of items immediately.
Fix:   - Always use `ListView.builder()` for dynamic lists.
       - Use `CustomScrollView` with `SliverList` / `SliverGrid` instead of nested shrinkWrapped lists.
       - Inside `FullScreenPage`, ensure nested ListView.builder sets `padding: EdgeInsets.zero`.

---

RULE 10: FIXED EXTENT LIST GRAVITY
-----------------------------------
Check: Do ListView.builder items have fixed or predictable height without itemExtent?
Test:  Inspect scroll performance on lists with uniform card/row heights.
Fail:  Flutter performs speculative layout and height measurement for every item during scroll.
Fix:   Supply `itemExtent` (e.g. `itemExtent: 72.0`) or `prototypeItem: const MyListItem(...)` to eliminate measurement overhead.

---

RULE 11: DYNAMIC ITEM KEYS GRAVITY
-----------------------------------
Check: Are dynamic, reorderable, or dismissible list items assigned stable keys?
Test:  Insert, delete, or filter list items: verify UI animation or local state doesn't glitch across items.
Fail:  Dynamic widgets in lists without stable identity keys.
Fix:   Assign stable keys based on item identity:
       key: ValueKey(item.id)

---

RULE 12: OPACITY SAVELAYER GRAVITY
-----------------------------------
Check: Is the Opacity widget used for static elements or plain color transparency?
Test:  Search for Opacity(opacity: ...).
Fail:  Opacity widget introduces an offscreen GPU compositing layer (saveLayer), causing FPS drops.
Fix:   - For colors: use `AppTheme` colors with `.withValues(alpha: ...)` (never use deprecated `.withOpacity()`).
       - For decorations: set color directly in BoxDecoration.
       - For animated fades: use `AnimatedOpacity` or `SliverFadeTransition`.

---

RULE 13: INTRINSIC DIMENSIONS GRAVITY
--------------------------------------
Check: Are IntrinsicHeight or IntrinsicWidth used in scrollable lists or complex rows?
Test:  Search for IntrinsicHeight and IntrinsicWidth.
Fail:  Forces an $O(N^2)$ speculative dual-pass layout calculation across children.
Fix:   Replace with custom layouts, AspectRatio, or uniform fixed constraints.

---

RULE 14: SCROLL & ANIMATION LISTENER GRAVITY
---------------------------------------------
Check: Is setState() called inside a ScrollController or AnimationController listener?
Test:  Search for controller.addListener(() => setState(...)) in State classes.
Fail:  Screen-level setState() executing on every frame or pixel scrolled (60-120 fps continuous rebuilds).
Fix:   Isolate listening to ListenableBuilder(listenable: scrollController, ...), ValueListenableBuilder, or NotificationListener<ScrollNotification>.

---

RULE 15: TAB & PAGE STATE RETENTION GRAVITY
--------------------------------------------
Check: Are tabs or PageView children losing scroll position or state on switch?
Test:  Switch tabs rapidly. If data reloads or scroll resets, state is not kept alive.
Fail:  Tab content rebuilds and re-fetches every time user switches tabs.
Fix:   Mix in `AutomaticKeepAliveClientMixin` with `wantKeepAlive = true` on the tab State class.

---

RULE 16: CUSTOM PAINTER SHOULDREPAINT GRAVITY
----------------------------------------------
Check: Does CustomPainter.shouldRepaint() return true unconditionally?
Test:  Search for bool shouldRepaint(...) in CustomPainter implementations.
Fail:  Returning true forces canvas repaints on every build frame even when data did not change.
Fix:   Compare old vs new delegate properties: return oldDelegate.value != value;.

---

RULE 17: STATIC BACKGROUND LAYER GRAVITY
-----------------------------------------
Check: Do heavy background grids, paint decors, or calendar grid lines repaint on scroll?
Test:  Turn on Repaint Rainbow in DevTools and scroll/drag. Does the background grid flash/repaint?
Fail:  Static hourly timeline grid or backdrop graphics repainting on every scroll event.
Fix:   Wrap the static background layout widget in a `RepaintBoundary` to isolate and cache its pixel paint output.

---

RULE 18: IMAGE CACHING & ISOLATION GRAVITY
-------------------------------------------
Check: Are large or network images rebuilding repeatedly?
Test:  Enable Track Widget Rebuilds and inspect image widgets.
Fail:  Heavy image decoding and layout thrashing triggered by parent updates.
Fix:   Extract image widgets into dedicated `StatelessWidget` and use memory image caching with fixed cache dimensions (`cacheWidth`, `cacheHeight`).

---

RULE 19: THEME & SPACER STANDARDIZATION GRAVITY
------------------------------------------------
Check: Are raw SizedBox(height: ...) or hardcoded colors used for spacing and theme?
Test:  Search for SizedBox(height: 16) or raw Color(0xFF...).
Fail:  Inconsistent layout spacing, breaking theme adaptation and design token rules.
Fix:   Strictly use `AppSpacers` (e.g. `const VGapMd()`, `const HGapSm()`) and `AppTheme` colors/radii.

---

RULE 20: DEVTOOLS & PROFILE MODE GRAVITY
-----------------------------------------
Check: Has UI performance and rebuild counts been verified visually?
Test:  Open Flutter DevTools > Performance > Enable "Track Widget Rebuilds" in Profile mode.
Fail:  Shipping without checking which widgets have rebuild count > 1 per interaction, or making performance claims solely in Debug mode.
Fix:   Profile frame timings and eliminate unnecessary rebuilds until list scrolls remain at a stable 60/120 FPS.

===================================================
VIEW OPTIMIZATION SCORE
===================================================
SCORE: Count how many view rules your screen passes.
20/20 = Production Grade UI
17-19 = Very Good
14-16 = Acceptable, address remaining view rules soon
11-13 = Needs Optimization
Below 11 = High Risk of UI Jank & Frame Drops
