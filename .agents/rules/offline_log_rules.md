# OFFLINE PROJECT ISOLATION RULE

## Scope
This rule applies when working on the **offline variant** of the app:
`log_app/log_app_offline/`

---

## ⛔ STRICT PROHIBITION

**DO NOT read, modify, create, or delete ANY file inside:**
```
log_app/log_app_firebase/
```

This includes — but is not limited to:
- `log_app_firebase/lib/**`
- `log_app_firebase/android/**`
- `log_app_firebase/pubspec.yaml`
- `log_app_firebase/pubspec.lock`
- `log_app_firebase/assets/**`
- Any file with path containing `log_app_firebase`

---

## ✅ ALLOWED SCOPE

All work must remain exclusively within:
```
log_app/log_app_offline/
```

Shared root-level files that are safe to touch:
- `log_app/.gitignore`
- `log_app/.agents/rules/`
- `log_app/hinotes/`

---

## WHY THIS RULE EXISTS

`log_app_offline` and `log_app_firebase` are two separate Flutter projects
with different architectures, dependencies, and service layers.
Cross-contamination of code changes will break builds and introduce
hard-to-trace bugs in each variant.

---

## ENFORCEMENT

If a task requires changes that span both projects, **STOP** and ask the user
which project to apply them to. Never assume or apply to both silently.
