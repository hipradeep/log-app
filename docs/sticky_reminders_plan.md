# Plan: Sticky Note Reminders (`log_app_firebase`)

Add a **"Reminders"** menu card right below **"My Rules & Secrets"** on `lib/screens/dashboard_screen.dart`. Reminders are stored in the existing `notes` Firestore collection (`NoteEntity` with `type: 'reminder'`), managed in a single two-mode bottom sheet, and any **unacknowledged** reminders automatically pop up on the Home page (`DashboardScreen`) as a **Windows Sticky Notes–style dialog** on app launch until acknowledged.

---

## 1. Data Model & Firestore Service (`NoteEntity` & `NoteService`)

Reuse the `notes` collection instead of a separate collection:

- **Model**: `lib/models/note_entity.dart` (`NoteEntity`)
  - `type` (`String`, defaults to `'note'`; supports `'note'`, `'reminder'`, `'hidden'`)
  - `isAcknowledged` (`bool`, defaults to `false`)
- **Service**: `lib/services/note_service.dart` (`NoteService`)
  - `getNotesStream()` fetches only `'note'` and `'reminder'` (excludes `'hidden'`).
  - `getRemindersStream()` fetches only `type == 'reminder'` from `notes`.
  - `getHiddenNotesStream()` fetches only `type == 'hidden'` from `notes` (used by **My Rules & Secrets**).
  - `getUnacknowledgedReminders()` fetches `type == 'reminder'` where `!isAcknowledged`.
  - `acknowledgeReminder(id)` / `reactivateReminder(id)` updates `isAcknowledged` on the `notes` document.
- **Note Write Screen**: `lib/screens/note_write_screen.dart`
  - Below the description field, a `Divider` + `NoteTypeSelector` displays **"Note"** (default) and **"Reminder"** chips (never showing `'hidden'`).

---

## 2. Dashboard Menu Entry (`lib/screens/dashboard_screen.dart`)

- **Placement**: The Reminders tile sits next to **Personal Notes** in `_DashboardMenuCard` in `_buildActivitiesAndCalendarSection`.
- **UI**: A `_MenuTile` in the shared menu card, styled like the study_log profile menu (32px tinted icon square, bold title, chevron), streaming `NoteService.getRemindersStream()` for an unacknowledged count badge. The card uses `AppTheme.surface(context)`, `AppTheme.borderColor(context)` and `AppTheme.defaultBorderRadius`, with indented dividers between tiles.
- **Action**: Tapping opens `RemindersSheet` via `showModalBottomSheet`.

---

## 3. Single-Sheet Two-Mode UI (`lib/widgets/reminders_sheet.dart`)

Single `StatefulWidget` bottom sheet (`RemindersSheet`) mirroring `RulesSecretsSheet` exactly (same glass container, cached stream subscription, `AnimatedSize` + `AnimatedSwitcher`, shared `Sheet*` widgets):

- **Mode A (List View)**: Streams `NoteService.getRemindersStream()` (`type == 'reminder'`) into numbered heading-only rows (`SheetListRow`) separated by dividers. Long-press a row to reveal the delete icon (confirmation dialog). Header has the title, active count, and `SheetCloseButton`; the **Add Reminder** button (`SheetAddButton`) sits below the list.
- **Mode B (In-Sheet Note Editor)**: `SheetBackButton` + `"New Reminder"` / `"Edit Reminder"` + save (`SheetIconButton`), borderless title and multiline content fields, and an acknowledge toggle for existing reminders. Saves with `type: 'reminder'`.

---

## 4. Windows Sticky Notes–Style Dialog on App Open (`lib/widgets/sticky_note_reminder_dialog.dart`)

- **Trigger**: In `DashboardScreen.initState()` (once per launch via `_hasShownStartupRemindersThisLaunch`), fetches `NoteService.getUnacknowledgedReminders()` and shows `StickyNoteReminderDialog` if non-empty.
- **Design**:
  - Windows Sticky Notes–style card with top pin header strip, `1 / N` pager when multiple reminders are pending, scrollable title/content, and subtle swipe hint at the bottom.
- **Swipe & Button Actions**:
  - **Swipe Left** (`DismissDirection.endToStart`) or **Ignore** button: Dismisses the current reminder for this launch without acknowledging (will appear again on next app launch).
  - **Swipe Right** (`DismissDirection.startToEnd`) or **Acknowledge** button: Marks `isAcknowledged: true` in Firestore via `NoteService.acknowledgeReminder(id)` and advances to the next reminder (or closes if none remain).
