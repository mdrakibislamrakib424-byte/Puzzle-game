# Coding Standards

## বাধ্যতামূলক
1. **সব Typed:** variable, parameter, return type।
   `var lives: int = 3` / `func move(dir: Vector2i) -> bool:`
2. **Error Handling:** `Error` রিটার্ন চেক করা; `null` চেক; ব্যর্থতা `Log.error/warn` দিয়ে লগ।
3. **Comment:** প্রতিটি Script-এর শুরুতে `##` Doc Comment; জটিল Logic-এ কারণ লেখা।
4. **Additive Change:** আগের Feature মুছব না; নতুন Behaviour যোগ করব।
5. **ছোট Script:** একটি Script = একটি দায়িত্ব। ৩০০ লাইনের বেশি হলে ভাগ করা।

## Naming
| ধরন | নিয়ম | উদাহরণ |
|---|---|---|
| File | snake_case | `grid_manager.gd` |
| Class / Enum | PascalCase | `GameState` |
| Function / Variable | snake_case | `get_value()` |
| Constant | UPPER_SNAKE | `SAVE_VERSION` |
| Private | `_` প্রিফিক্স | `_data` |
| Signal | অতীত কাল | `level_completed` |

## নিষেধ
- Magic number (Constant বানাও)
- Logic Script-এ UI Node ছোঁয়া
- Manager-এ Manager-এর ভেতরের variable সরাসরি বদলানো (Method/Event ব্যবহার করো)
- `print()` (শুধু `Log.*`)
- Secret/Key Repo-তে রাখা

## Test
- নতুন Logic = নতুন Unit Test (`tests/unit/test_*.gd`)।
- CI ফেল করলে Merge নয়।
