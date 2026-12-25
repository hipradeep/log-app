# FIREBASE PROJECT ISOLATION RULE

## Scope
This rule applies when working on the **Firebase variant** of the app:
`log_app/log_app_firebase/`

---

## ⛔ STRICT PROHIBITION

**DO NOT read, modify, create, or delete ANY file inside:**
```
log_app/log_app_offline/
```

This includes — but is not limited to:
- `log_app_offline/lib/**`
- `log_app_offline/android/**`
- `log_app_offline/pubspec.yaml`
- `log_app_offline/pubspec.lock`
- `log_app_offline/assets/**`
- Any file with path containing `log_app_offline`

---

## ✅ ALLOWED SCOPE

All work must remain exclusively within:
```
log_app/log_app_firebase/
```

Shared root-level files that are safe to touch:
- `log_app/.gitignore`
- `log_app/.agents/rules/`
- `log_app/hinotes/`

---

## WHY THIS RULE EXISTS

`log_app_firebase` and `log_app_offline` are two separate Flutter projects
with different architectures, dependencies, and service layers.
Cross-contamination of code changes will break builds and introduce
hard-to-trace bugs in each variant.

---

## ENFORCEMENT

If a task requires changes that span both projects, **STOP** and ask the user
which project to apply them to. Never assume or apply to both silently.

---

## 🎨 GLOBAL DESIGN SYSTEM RULE (Lavender Soft UI)

Every new component, widget, bottom sheet, dialog, or screen created or redesigned in `log_app/log_app_firebase/` **MUST** strictly follow the **Lavender Soft UI** global design system:
- Spec: [lavender_soft_ui_design_system.md](file:///f:/Development/android_apps/log_app/app_designs/log_app_firebase_v2_lavender_soft/lavender_soft_ui_design_system.md)
- Full Screen Layout (`FullScreenPage`): [full_screen_rules.md](file:///f:/Development/android_apps/log_app/app_designs/log_app_firebase_v2_lavender_soft/full_screen_rules.md)
- **Visual Direction**: Soft Minimalism + Card-Based UI, 4dp spacing system (`4, 8, 12, 16, 20, 24, 32, 40dp`), Inter font scale, subtle 1dp semantic borders, minimal shadows, and consistent corner radii (`22-24dp` large cards, `18dp` standard cards, `12dp` inputs, `24-26dp` buttons, `100dp` badges).
- **Theme Parity**: Support both Light (`#F7F5FF` background, `#FFFFFF` surface, `#873DF0` primary) and Dark (`#0D1020` background, `#171C30` surface, `#9A6BFF` primary) themes via centralized `AppTheme` / `ColorScheme` tokens—never hardcode screen-specific colors, arbitrary font sizes, excessive gradients, or heavy glassmorphism.

---

## 🔤 UTF-8 & EMOJI ENCODING RULE

- **Preserve UTF-8**: Always read and write Dart/config files as **UTF-8** (no BOM). Never use PowerShell 5.1 `Get-Content` / `Set-Content` / `>` redirection without `-Encoding UTF8` (or `[System.IO.File]` with `UTF8Encoding($false)`) on files containing emojis or Unicode characters, as Windows `ANSI`/`CP1252` re-encoding corrupts 4-byte emojis into `dY...` / ``.
- **Prefer Unicode Escapes or Icons in CLI Edits**: When editing emoji literals via scripts or terminal commands, use `\u{...}` Dart Unicode escapes or dedicated `IconData` tokens where appropriate, and verify emoji strings visually after saving.
