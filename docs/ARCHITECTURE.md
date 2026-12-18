# Architecture

## নীতি
1. **Logic আর UI আলাদা।** Puzzle Logic (scripts/grid, arrows, solver) কখনো Node/Scene জানবে না, তাই Unit Test করা যায়।
2. **Data-driven।** Level, Config, Reward সব JSON (`data/`)।
3. **Event দিয়ে যোগাযোগ।** Systems একে অপরকে সরাসরি ডাকে না; `EventBus` ব্যবহার করে।
4. **Offline first।** Online ফিচার ঐচ্ছিক।

## Autoload (Singleton) ও Load ক্রম

| ক্রম | নাম | দায়িত্ব |
|---|---|---|
| 1 | EventBus | Global Signal |
| 2 | Log | Leveled Logging |
| 3 | SaveManager | Save/Load, Backup, Migration |
| 4 | AudioManager | Bus, SFX Pool, Music |
| 5 | GameManager | Game State Machine, Auto-save |

ক্রম গুরুত্বপূর্ণ: পরের Autoload আগেরগুলো `_ready()`-তে ব্যবহার করতে পারে।

## Game State
`BOOT -> MENU -> PLAYING <-> PAUSED -> MENU` (বাকি Transition Block হয়)।

## Folder
```
scripts/core      Shared base, constants, boot
scripts/managers  Autoload managers
scripts/arrows    Arrow types & behaviour   (Phase 01)
scripts/grid      Grid & board logic        (Phase 01)
scripts/solver    Solver, validator         (Phase 05)
scripts/generator Level generator           (Phase 06)
scripts/ui        UI controllers            (Phase 07)
scripts/online    Supabase client           (Phase 11)
scenes/           boot, game, ui, menus
data/levels       Level JSON
data/config       Difficulty, rewards, shop
tests/unit        Unit tests
tools/            Level validator, batch scripts
```

## Save File
`user://save.json` = `{version, checksum, payload}`। Atomic write, `save.bak` Backup, নতুন Key নিজে থেকে Default থেকে Merge হয়। JSON-এ সংখ্যা Float হয়ে যায়, তাই Integer পড়তে সবসময় `get_int()`।

## Test
`godot --headless --path . res://tests/test_runner.tscn`। `tests/unit/test_*.gd` ফাইলের `test_*` ফাংশন নিজে থেকে চলে। GUT পরে Additive ভাবে যোগ করা যাবে।

## Gameplay (Phase 01)
```
scripts/grid/direction.gd       ৮ দিক
scripts/grid/grid_model.gd      Board-এর নিয়ম (Pure Logic)
scripts/grid/puzzle_session.gd  Life, Move, Undo, Win/Lose
scripts/grid/level_loader.gd    JSON -> LevelData
scripts/solver/greedy_solver.gd Solvability ও Difficulty
scripts/ui/board_view.gd        Board আঁকা, Animation, Tap
scripts/ui/game_screen.gd       HUD, Button, Overlay
scripts/ui/palette.gd           সব Colour এক জায়গায়
```
Logic (`grid`, `solver`) UI জানে না। UI `PuzzleSession`-এর Signal শুনে Animation চালায়।

## Phase 01 Part 2 যোগ
```
scripts/arrows/arrow.gd           Arrow-এর ডেটা (ধরন, দিক, ঘর, Layer ...)
scripts/solver/greedy_solver.gd   Order-নির্ভর নয় এমন Board
scripts/solver/exact_solver.gd    Moving/Expansion Board (DFS + Memo)
scripts/solver/puzzle_solver.gd   সঠিক Solver বেছে নেয়
```
Undo এখন Board-এর Snapshot ধরে রাখে, তাই নতুন Mechanic যোগ করলেও Undo নিজে থেকে কাজ করে।
