# Level Format

ফাইল: `data/levels/world_XX/level_YYY.json` (World = ৫০টি Level করে)।

```json
{
  "id": 1,
  "world": 1,
  "name": "First Steps",
  "difficulty": "beginner",
  "width": 4,
  "height": 4,
  "lives": 3,
  "par_moves": 5,
  "objective": "clear_all",
  "arrows": [
    [1, 0, 4],
    [3, 2, 6]
  ]
}
```

| Field | অর্থ |
|---|---|
| `id` | Level নম্বর (ফাইলের নামের সাথে মিলতে হবে) |
| `width`, `height` | Grid সাইজ |
| `lives` | সর্বোচ্চ ভুলের সুযোগ |
| `arrows` | `[x, y, direction]`, `x` বাঁ থেকে, `y` উপর থেকে (০ থেকে শুরু) |

## Direction
`0` উপর, `1` উপর-ডান, `2` ডান, `3` নিচ-ডান, `4` নিচ, `5` নিচ-বাঁ, `6` বাঁ, `7` উপর-বাঁ।

## নিয়ম
- Arrow-তে Tap করলে সে নিজের দিকে সরে। রাস্তায় অন্য Arrow না থাকলে Board থেকে বের হয়ে যায়।
- রাস্তায় অন্য Arrow থাকলে Block হয় এবং একটা Life কমে।
- সব Arrow সরালে Level জেতা।
- Star: ০ ভুল = ৩, ১ ভুল = ২, বেশি = ১।

## Solvability
প্রতিটি Level Solver দিয়ে যাচাই হয় (`tests/unit/test_level_loader.gd`)। Solvable নয় এমন Level যোগ করলে CI ফেল করবে।
Arrow সরালে শুধু জায়গা খালি হয়, তাই যেকোনো ক্রমে সরানো যায় এমন Arrow সরিয়ে গেলেই সমাধান মেলে; এটাই `greedy_solver.gd`।

## নতুন Level যোগ
১. পরের নম্বরে নতুন JSON ফাইল বানাও। ২. Push করো। CI Test নিজেই যাচাই করবে।
