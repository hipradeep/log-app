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
