# Study Log Agent & Phased Execution Rules

Dedicated autonomous agent rules for the `study_log` project (`c:\Users\hipradeep\Documents\android_apps\log_app\study_log`).

---

## 1. Workspace Permissions
* **Full Access Granted**: Full read, write, create, and refactoring permissions across `study_log/`.
* **Autonomous Edits**: Proceed with necessary file modifications without asking repetitive conversational permission before each edit.
* **Git Operations**: Stage, commit, and push automatically upon user invocation of `#CNP`.

---

## 2. Phased Execution Lifecycle
When implementation is divided into sequential phases:

1. **Continuous Analysis Permission (`flutter analyze`)**:
   * Permission is **permanently and unconditionally granted each time and at any time** to execute:
     ```powershell
     # Cwd: study_log
     flutter analyze
     ```
   * **Every Time Usage**: Run `flutter analyze` whenever needed—after every code edit, during debugging, after each phase, or to verify clean diagnostics with zero errors. No conversational permission is required.

2. **Strict APK Build Guard**:
   * `flutter build apk` is **strictly prohibited** during intermediate phases (Phase 1 through Phase N-1).
   * **Strictly build only at the end of all phases**.

3. **Final Phase Completion**:
   * At the end of the **last phase (Phase N)**:
     * Run `flutter analyze` (permission granted).
     * Run `flutter build apk` (permission granted strictly at the end of all phases).

4. **Self-Healing Build Retry Loop**:
   * If `flutter build apk` fails:
     1. Run `flutter analyze` to inspect errors.
     2. Diagnose gradle/compilation issues and apply fixes.
     3. Re-run `flutter analyze` to ensure clean diagnostics.
     4. Re-run `flutter build apk`.
     5. Repeat this cycle until the build succeeds.

5. **Recurring Workflows**:
   * For recurring or iterative tasks, the rule persists: `flutter analyze` per phase, `flutter build apk` strictly and only at the end of all phases.
