# Git Workflow

## Branch
| Branch | কাজ |
|---|---|
| `main` | Stable, শুধু পরীক্ষিত Code |
| `dev` | দৈনিক কাজ |
| `feature/<নাম>` | বড় ফিচার (যেমন `feature/arrow-movement`) |

নিয়ম: `feature/*` -> `dev` -> (Test পাস) -> `main`।

## Commit Message (Conventional)
```
feat: add arrow collision detection
fix: correct undo after chain reaction
test: add solver deadlock tests
docs: update roadmap
chore: bump version to 0.2.0
```

## Version (SemVer)
- `0.x.0` = প্রতি Phase শেষে (Phase 00 = 0.1.0, Phase 01 = 0.2.0 ...)
- `x.y.Z` = Bug Fix
- Play Store Release = `1.0.0`
- Version বদলাতে হলে: `project.godot`, `export_presets.cfg`, `VERSION`, `CHANGELOG.md`

## Release Tag
Phase শেষ + Test পাস হলে: `git tag v0.1.0 && git push --tags`

## Secret
Keystore ও Password কখনো Repo-তে নয়। GitHub -> Settings -> Secrets-এ রাখা হবে (Phase 17)।
