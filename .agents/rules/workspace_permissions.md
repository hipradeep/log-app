# Workspace Permissions & Autonomous Execution Policy

## 1. Scope & Pre-Approved Access
- **Workspace Scope**: Full read and write access is granted across the entire `/log_app` directory and all its subprojects (`study_log`, `hinotes`, `budget_app`, `budget_app2`, `test_app`, `log_app_offline`, `log_app_firebase`, etc.).
- **File Modifications**: The agent is authorized to read, create, and modify code files directly to fulfill user requests without asking conversational confirmation before each edit.

## 2. Git Commands & Workflow
- **Git Operations**: Git commands (`git status`, `git diff`, `git add`, `git log`) are pre-approved to inspect state and stage changes.
- **Commit & Push**: Execute `git commit` and `git push` automatically whenever the user includes `#CNP` in their prompt.
- **Autonomous Execution**: Proceed directly with necessary file updates and command executions rather than stopping to ask repetitive "Should I proceed?" questions.

## 3. Study Log Execution & Command Permissions Policy
- For `study_log/`, refer to [study_log_agent.md](file:///c:/Users/hipradeep/Documents/android_apps/log_app/.agents/rules/study_log_agent.md):
  - `flutter analyze`: Permission is **permanently and unconditionally granted each time and at any time** within `study_log/` to inspect diagnostics, verify compilation, and maintain zero lint/type errors.
  - `flutter build apk`: Strictly forbidden on intermediate phases; granted exclusively at the end of all phases.
  - Build failure recovery: Auto-retry cycle with `flutter analyze` and rebuild until green.
