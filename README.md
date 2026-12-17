# ARROW MASTERS

Professional arrow logic puzzle game for Android, built with **Godot 4.3**.
Offline first. 500 levels, 10 worlds, 35+ mechanics (see `docs/ROADMAP.md`).

## Status
**Phase 00 - Foundation** complete (v0.1.0). Next: Phase 01 - Core Gameplay.

## Workflow
Code lives on GitHub. GitHub Actions runs unit tests and builds the APK on every push to `dev` / `main`.
Download the APK from **Actions -> Build Android Debug APK -> Artifacts**.

## Docs
- `docs/ROADMAP.md` - full 18-phase plan
- `docs/ARCHITECTURE.md` - structure and autoloads
- `docs/CODING_STANDARDS.md` - code rules
- `docs/GIT_WORKFLOW.md` - branches and commits
- `docs/PHASE_00_CHECKLIST.md` - Definition of Done

## Run tests locally (optional)
```
godot --headless --path . res://tests/test_runner.tscn
```
