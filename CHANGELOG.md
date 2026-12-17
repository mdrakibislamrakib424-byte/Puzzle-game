# Changelog

Format: [Keep a Changelog](https://keepachangelog.com) | Versioning: [SemVer](https://semver.org)

## [Unreleased]

## [0.1.1] - Phase 01 Part 1: Core Gameplay
### Added
- Grid model with 8-direction arrows, blocked/exit detection, undo
- Puzzle session (lives, moves, mistakes, star rating) and greedy solver
- JSON level loader and 10 verified prototype levels (World 1)
- Game screen with vector graphics, animations, particles, HUD and win/lose overlay
- Progress and statistics saved via SaveManager
- Unit tests for grid, session, solver, levels and a game-screen smoke test
### Changed
- Boot scene now opens the game after a short splash
- CI test job fails on script/parse errors in the log

## [0.1.0] - Phase 00 Foundation
### Added
- Godot 4.3 project (Portrait 1080x1920, GL Compatibility renderer)
- Autoloads: EventBus, Log, SaveManager, AudioManager, GameManager
- SaveManager: atomic write, checksum, auto-backup, version migration, additive defaults
- Boot scene
- Headless unit-test framework (`tests/`) with 16 starter tests
- Android export preset and GitHub Actions: Unit Tests + Debug APK build
- Documentation: Roadmap, Architecture, Coding Standards, Git Workflow
