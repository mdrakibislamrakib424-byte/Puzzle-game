# Changelog

Format: [Keep a Changelog](https://keepachangelog.com) | Versioning: [SemVer](https://semver.org)

## [0.7.0] - Close-packed lines, harder levels
### Changed
- All 200 levels rebuilt with more, smaller cells on the same board footprint, so neighbouring lines sit closer together (level 1: 10 x 13, level 10: 14 x 18, level 100: 19 x 24, level 200: 21 x 27)
- Snake tails reach past the cell centre and one-cell arrows are longer, so there are no empty-looking gaps
- Line thickness 0.20 -> 0.18 of a cell (`line_width` in `theme_library.gd`); lines stay thin in pixels because cells are smaller
- Levels 81-200 have about 2x more of every rule and 1.5x longer dependency chains (harder)
- Much more tangled levels: dependency chains must cover 70% of the snakes (was 50%), at most 4 snakes are free at the start, snakes bend more and are longer (up to 14-48 cells); levels 1-4 are real puzzles too
- Tests: max board 21 x 27; level 80 is at least 3x the area of level 1

## [0.6.1] - Slimmer lines
### Changed
- Line thickness 30% -> 20% of a cell, slightly smaller arrow heads (one number per theme: `line_width` in `theme_library.gd`)

## [0.6.0] - Thick maze look, long snakes
### Changed
- Lines are now thick (about a third of a cell) so the board looks like a tight maze; smaller arrow heads
- Levels 5-200 rebuilt with a new generator: long winding snakes (up to 38 cells), long chains, very few free snakes at the start
- The generator builds boards from the outside in, so every level is solvable by construction (and checked again with the Python rules copy)
- `tools/generate_levels.py` now only makes the gentle levels 1-4; `tools/generate_lab_levels.py 5-200` makes the rest
### Fixed
- Board lines no longer look thin on big boards

## [0.5.0] - 200 levels, colourful arrows
### Added
- 90 new levels (111-200): full boards that mix 3-7 rules (rotating, locked, hidden, frozen, bombs, gems, colours, two floors, odd shapes ...)
- Every arrow gets its own colour; touching arrows never share a colour
- Every theme has 8 different line colours (Paper and Graphite are no longer one-colour)
### Changed
- Levels 5-80 regenerated: bigger boards (up to 15 x 20), many short twisting snakes, very long chains, few free snakes at the start
- Levels 1-4 stay gentle
- Lab levels 81-110 regenerated denser with the same rules
- All boards use the same line thickness (never thinner than the 15 x 20 board)
- Tests: tier check is now "rounds >= 40% of the snakes" for levels 5-80, full boards for 81-200, 8 colours per theme

## [0.4.0] - Start page, full-board levels
### Added
- Start page shown first: choose how to play (Normal / Practice / No Mistake), pick board colours, then pick a level
- HOME button in the game to return to the start page
- `tools/generate_levels.py` and `tools/generate_lab_levels.py` (reproducible, solvable by construction)
- `tools/model.py`: Python copy of the game rules and solvers used to verify generated levels
### Changed
- Maze levels 1-80 regenerated: every board is completely filled with snake arrows
- Levels 1-10 gentle, 11-20 harder, 21-80 very hard but always solvable (rounds: 4 / 8 / 12 / 20+)
- Arrow head now always points the way its body is going, so a snake leaves where its arrow points
- Mechanic Lab levels 81-110 rebuilt as hard full snake boards (one new rule per level, then mixes)
- Level tests check full boards, difficulty tiers and the Mechanic Lab

## [0.3.0] - Maze redesign
### Added
- Six colour themes (Paper default, Night, Ocean, Forest, Sunset, Graphite) with thin flat lines or glossy lines
- Custom background picture from the phone gallery, adjustable dimming
- Settings screen
- 80 maze levels: every board a little bigger than the one before, easy until level 10, clearly harder after
### Changed
- Mechanic levels moved to 81-110
- Theme manager autoload; theme and background saved in the save file

## [0.2.1] - Maze update
### Added
- Bent "snake" arrows (`body` cells) that slide out along their own body
- 50 dense Maze levels (World 1), generated so every one is solvable and needs 6+ rounds of planning
- Level list screen (LEVELS button), stars per level, Android back button support
### Changed
- Arrows are drawn as rounded snake lines with arrow heads (outline, highlight, shadow)
- Earlier mechanic levels moved to World 2 (levels 51-80)

## [0.2.0] - Phase 01 complete
### Added
- Arrow types: long, curved, double, rotating, locked, hidden, multi-colored (ordered), special, moving, frozen, explosive (chain reaction)
- Grid types: irregular (holes, walls), multi-layer, expandable
- Modes: unlimited practice, no-mistake challenge, one-time recovery
- Optional double-tap confirm, selection highlight, tap animation, nearest-arrow touch picking, release check and debounce
- Exact solver for order-dependent boards, solver facade
- Snapshot-based undo covering every mechanic
- 20 new levels (11-30) introducing each mechanic
### Changed
- GridModel rewritten around arrow objects; Part 1 API kept compatible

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
