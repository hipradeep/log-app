---
trigger: always_on
---

FLUTTER DATA & STATE OPTIMIZATION AUDIT RULE - "DATA GRAVITY CHECK"
====================================================================

Run this rule before shipping or debugging data processing, controllers, streams, and state architecture.

---

RULE 1: BUILD-TIME DATA PROCESSING GRAVITY
-------------------------------------------
Check: Are collections filtered, sorted, mapped, or transformed inside build()?
Test:  Search build() for .where(), .sort(), .map(), .reversed, .take(), or deduplication loops.
Fail:  Heavy transformations (e.g., merging logs, sorting timestamps, deduplicating records) running inside build().
Fix:   Move data computations to the controller or State class. Compute only when raw data changes, and cache the result.
       Example:
       // BAD: Re-sorting and filtering on every frame/rebuild
       Widget build(BuildContext context) {
         final filtered = logs.where((l) => l.isDone).toList()..sort(...);
         ...
       }
       // GOOD: Computed once in controller / when items update
       List<StudyLog> get sortedCompletedLogs => _cachedSortedCompletedLogs;

---

RULE 2: ALGORITHMIC LOOKUP GRAVITY (O(1) Map/Set vs O(N) List Scans)
---------------------------------------------------------------------
Check: Are nested iterations repeatedly scanning lists using .firstWhere() or .contains()?
Test:  Inspect data merging/joining logic (e.g., matching session minutes by topicId or date).
Fail:  Scanning a list inside an outer loop ($O(N \times M)$) instead of indexing into a lookup Map.
Fix:   Pre-index related records into a `Map<String, T>` or `Set<String>` for $O(1)$ constant-time lookup before looping:
       final sessionMinutesByTopic = <String, int>{
         for (final s in sessions) s.topicId: s.durationMinutes,
       };

---

RULE 3: FUTUREBUILDER RE-EXECUTION GRAVITY
-------------------------------------------
Check: Is a Future instantiated directly in FutureBuilder(future: ...)?
Test:  Search for FutureBuilder(future: someAsyncCall()) inside build().
Fail:  New Future created on every widget rebuild, re-fetching database or network repeatedly.
Fix:   Instantiate and cache the Future in initState() or inside the controller:
       late Future<List<Module>> _modulesFuture;
       @override
       void initState() {
         super.initState();
         _modulesFuture = _loadModules();
       }

---

RULE 4: STREAM SUBSCRIPTION & SCOPE GRAVITY
--------------------------------------------
Check: Are StreamBuilders wrapped around large screen areas, or are database streams unmanaged?
Test:  Search for StreamBuilder wrapping Scaffold, Screen, or large Column sections.
Fail:  Entire screen rebuilt on every incoming streaming record event.
Fix:   - Scope StreamBuilder strictly to the leaf widget displaying dynamic stream data.
       - Prefer listening to streams inside dedicated ChangeNotifier controllers, updating state surgically and calling notifyListeners() only when relevant data changes.

---

RULE 5: CONTROLLER & RESOURCE DISPOSAL GRAVITY
-----------------------------------------------
Check: Are all controllers, focus nodes, timers, and stream subscriptions disposed?
Test:  Inspect dispose() in StatefulWidget and dedicated ChangeNotifier controllers.
Fail:  Undisposed StreamSubscription, Timer, TextEditingController, or FocusNode leaking memory and firing zombie rebuilds on unmounted widgets.
Fix:   Always cancel subscriptions and call .dispose() in dispose():
       @override
       void dispose() {
         _subscription?.cancel();
         _debounceTimer?.cancel();
         _textController.dispose();
         _focusNode.dispose();
         super.dispose();
       }

---

RULE 6: EXPENSIVE OBJECT ALLOCATION GRAVITY
--------------------------------------------
Check: Are formatters, regular expressions, or parsers created repeatedly inside loops or build()?
Test:  Search for DateFormat(...), RegExp(...), or jsonDecode() invoked per list item or per build frame.
Fail:  Allocating new DateFormat('yyyy-MM-dd') or RegExp instances on every item render.
Fix:   Cache formatters and regexes as static final constants at class or file level:
       static final DateFormat _dayFormat = DateFormat('yyyy_MM_dd');
       static final RegExp _sanitizeRegex = RegExp(r'[^a-zA-Z0-9]');

---

RULE 7: STATE CONTROLLER GRANULARITY GRAVITY
---------------------------------------------
Check: Does a single notifyListeners() trigger rebuilds across unrelated features or properties?
Test:  Inspect controller notifyListeners() invocations. Does toggling a filter chip notify entire screen data trees?
Fail:  Massive monolithic controllers where a tiny local change triggers global re-renders.
Fix:   - Separate controllers by feature domain (e.g. OngoingModulesController, RevisionController).
       - Use fine-grained ValueNotifier for lightweight local primitives (e.g., active tab index, expanded card id).

---

RULE 8: WATCH VS READ GRAVITY (AppProvider & Context)
-----------------------------------------------------
Check: Are reactive listeners used where only a one-time read is needed?
Test:  Search for watch(), Consumer(), or ref.watch() inside tap callbacks or event handlers.
Fail:  Subscribing the widget to rebuild on state changes when only executing an imperative action (e.g. button click, navigation).
Fix:   Use one-time read access:
       AppProvider.read<MyController>(context).doAction();
       context.read<MyController>().doAction();

---

RULE 9: REACTIVE CACHED SETTINGS & STORAGE GRAVITY
---------------------------------------------------
Check: Are components displaying cached configurations or preferences static or using one-off FutureBuilders?
Test:  Toggle a setting elsewhere in the app. Does the dependent UI update without full-screen refresh or app restart?
Fail:  Using a one-off FutureBuilder/get method that evaluates only on mount, or triggering full-screen setState() from a parent to update minor cached preferences.
Fix:   Expose a broadcast stream (e.g. StreamController.broadcast()) or ValueNotifier from the storage/service layer, and subscribe surgically.

---

RULE 10: BUILD PURITY GRAVITY (NO SIDE EFFECTS)
------------------------------------------------
Check: Does build() contain side effects, async triggers, or mutations?
Test:  Search build() for API calls, analytics logging, database writes, controller mutations, or Navigator calls.
Fail:  Business logic executed inside build(), or triggering notifyListeners()/setState() during build phase.
Fix:   Move side effects to initState(), event callbacks, or controller service methods.

---

RULE 11: DEBOUNCE & THROTTLE INPUT GRAVITY
-------------------------------------------
Check: Do text inputs, search queries, or slider adjustments trigger heavy database queries or filters on every raw change?
Test:  Rapid typing in search bar triggers instant heavy SQLite queries or collection joins.
Fail:  10 fast keystrokes trigger 10 sequential database queries and UI rebuild storms.
Fix:   Debounce user inputs (e.g. 250–350ms) using a Timer before dispatching queries or heavy filter logic:
       void onSearchChanged(String query) {
         _debounceTimer?.cancel();
         _debounceTimer = Timer(const Duration(milliseconds: 300), () => _filterLogs(query));
       }

---

RULE 12: IMMUTABLE COLLECTION CHURN GRAVITY
--------------------------------------------
Check: Are huge models or lists cloned repeatedly with .copyWith() or .toList() in tight inner loops?
Test:  Inspect heavy transformation routines for unnecessary intermediate list allocations.
Fail:  Creating dozens of intermediate transient lists and copies, causing high GC pause times.
Fix:   Build target collections in a single imperative pass with pre-allocated capacity or single-pass builders.

===================================================
DATA OPTIMIZATION SCORE
===================================================
SCORE: Count how many data rules your screen & controller pass.
12/12 = Production Grade Data Layer
10-11 = Very Good
8-9   = Acceptable, address data processing soon
6-7   = Needs Optimization
Below 6 = High Risk of Lag & Memory Leaks
