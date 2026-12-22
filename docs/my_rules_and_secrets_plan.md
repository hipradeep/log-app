# Plan: "Personal Notes" Menu & In-Sheet Notes (`log_app_firebase`)

> **Status: Implemented.** The menu label is **"Personal Notes"** (the original request/draft called it "My Rules & Secrets"). Code identifiers stay unchanged: `RulesSecretsSheet`, `RuleSecretEntity`, `RuleSecretService`, and the Firestore collection `rules_secrets`.

Add a **"Personal Notes"** menu card below the **Completed Today** section on `lib/screens/dashboard_screen.dart` that opens a bottom sheet listing all saved notes, and switches **within the same sheet** to a note-style viewer/editor when an item is tapped or created.

---

## 1. Data Model & Firestore Service

Dedicated model and Firestore service (mirroring `lib/models/note_entity.dart` and `lib/services/note_service.dart`) so personal notes stay separate from daily journal entries in `NotesScreen`:

- **Model**: `lib/models/rule_secret_entity.dart` (`RuleSecretEntity`)
  - Fields: `id`, `title`, `content`, `isPinned`, `createdAt`, `updatedAt`
  - Methods: `toFirestore()`, `fromFirestore(DocumentSnapshot)`, `copyWith(...)`
- **Service**: `lib/services/rule_secret_service.dart` (`RuleSecretService`)
  - Firestore collection: `rules_secrets`
  - `Stream<List<RuleSecretEntity>> getRulesStream()` (ordered by `isPinned` desc, `updatedAt` desc)
  - `Future<String> addRule(String title, String content, {bool isPinned = false})`
  - `Future<void> updateRule(String id, String title, String content, {bool? isPinned})` (pin is only written when provided)
  - `Future<void> deleteRule(String id)`
- **DI Registration**: `RuleSecretService` is registered in `lib/services/service_locator.dart` via `getIt`.

---

## 2. Dashboard Menu Entry (`lib/screens/dashboard_screen.dart`)

- **Placement**: Below the **Completed Today** section in `_buildActivitiesAndCalendarSection`, and also visible when there are no activities at all (the empty-state branch renders it under `AppEmptyState`).
- **UI**: A single `_DashboardMenuCard` styled like the study_log profile menu card:
  - Rounded surface card with border and soft shadow, containing `_MenuTile` rows (32px tinted icon square, bold title, trailing chevron) separated by indented dividers.
  - Tiles: **Personal Notes** (`Icons.lock_outline_rounded`) and **Reminders** (`Icons.sticky_note_2_outlined`, with an unacknowledged-count badge).
- **Action**: Tapping the Personal Notes tile opens `RulesSecretsSheet` via `showModalBottomSheet` (`isScrollControlled: true`, `backgroundColor: Colors.transparent`).

---

## 3. Single-Sheet Two-Mode UI (`lib/widgets/rules_secrets_sheet.dart`)

A single `StatefulWidget` bottom sheet (`RulesSecretsSheet`) styled like `lib/widgets/glass_modal_sheet.dart` that switches **in-place** between two views using `AnimatedSize` + `AnimatedSwitcher` (no second sheet or route push):

### Mode A: Personal Notes List View
- **Header**: `"Personal Notes"` title, saved-count subtitle, and the same circular Close (`X`) button used by the check-in sheet.
- **Body**:
  - The Firestore stream is subscribed once in `initState` and cached in state, rendering a plain `ListView.separated` (no card containers) with `ValueKey(item.id)` and thin dividers.
  - Each row shows only the note heading: a 1-based index (`1`, `2`, …), the title, and a trailing chevron.
  - **Long press** a row to swap its chevron for a red delete icon; tapping the icon asks for confirmation and deletes the note. Tapping elsewhere cancels the delete affordance.
  - Empty state ("No notes yet") with an **Add Note** button pinned below the list.
- **Tap**: Opens **Mode B** inside the same sheet.

### Mode B: In-Sheet Note Viewer / Editor
- **Header**: App-bar-style circular back arrow (`<-`) to return to **Mode A** in the same sheet, `"Edit Note"` / `"New Note"` title, and Save (`Check`) button. Pin and delete actions live outside the editor (delete is via long press in the list).
- **Body** (note-style layout matching `lib/screens/note_write_screen.dart`):
  - Borderless Title `TextField` (`AppTheme.headingMedium`).
  - Multiline Content `TextField` (`AppTheme.bodyMedium`, `keyboardType: TextInputType.multiline`).
  - Keyboard-aware bottom padding using `MediaQuery.viewInsetsOf(context).bottom`.
- **Save / Back Behavior**:
  - Saving persists via `RuleSecretService` (`addRule` or `updateRule`) and returns to **Mode A**.
  - Tapping Back (`<-`) auto-saves changes (if non-empty and modified) and transitions back to **Mode A** in the same sheet. The system back gesture is intercepted with `PopScope` while editing.
- **Resource Disposal**: `TextEditingController`s and `FocusNode`s are disposed in `dispose()`.

### Implementation Notes
- Pinned items are sorted client-side on top of the server-side `updatedAt` ordering, so no Firestore composite index is required.
- Shared sheet components: `SheetListRow`, `SheetAddButton`, `SheetCloseButton`, `SheetBackButton`, and `SheetIconButton` (`lib/widgets/`) are reused by the Personal Notes and Reminders sheets so both follow the same pattern.

---

## 4. Verification Plan

1. `"Personal Notes"` menu appears below **Completed Today** on `DashboardScreen`.
2. Tapping it opens `RulesSecretsSheet` showing the list of notes.
3. Tapping `+` or an existing note switches **inside the same sheet** to the note editor.
4. Saving, editing, deleting (long press → delete icon), and pressing Back (`<-`) work smoothly with Firestore persistence and zero memory leaks.
