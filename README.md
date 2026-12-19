# ARROW MASTERS

Professional arrow logic puzzle game for Android, built with **Godot 4.3**.
Offline first. 500 levels, 10 worlds, 35+ mechanics (see `docs/ROADMAP.md`).

## Status
**Phase 01 - Core Gameplay complete** (v0.7.0): close-packed snake-maze boards, thin lines, themes, own background, 200 levels. See `docs/PHASE_01_PROGRESS.md`.

## Workflow
Code lives on GitHub. GitHub Actions runs unit tests and builds the APK on every push to `dev` / `main`.
Download the APK from **Actions -> Build Android Debug APK -> Artifacts**.

## Docs
- `docs/ROADMAP.md` - full 18-phase plan
- `docs/ARCHITECTURE.md` - structure and autoloads
- `docs/CODING_STANDARDS.md` - code rules
- `docs/GIT_WORKFLOW.md` - branches and commits
- `docs/PHASE_00_CHECKLIST.md` - Phase 00 Definition of Done
- `docs/PHASE_01_PROGRESS.md` - Phase 01 progress
- `docs/LEVEL_FORMAT.md` - level JSON format
- `docs/THEMES.md` - themes and background picture

## Run tests locally (optional)
```
godot --headless --path . res://tests/test_runner.tscn
```
