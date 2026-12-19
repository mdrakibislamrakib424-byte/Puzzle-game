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

---

# Phase 01 Part 2: উন্নত Arrow ও Board

## Arrow Object Format
সাধারণ Arrow `[x, y, dir]`। বিশেষ Arrow Object:

```json
{"x": 2, "y": 3, "dir": 0, "type": "curved", "bend": 2, "turn": 1}
```

| Field | অর্থ |
|---|---|
| `type` | `normal`, `curved`, `double`, `rotating`, `moving`, `explosive`, `special` |
| `length` | Long Arrow (২–৪ ঘর, শুধু `normal`)। Head `x,y`, শরীর পেছনে |
| `layer` | ০ = নিচে। উপরের Layer নিচেরটাকে ঢেকে রাখে |
| `lock` | এতগুলো Arrow সরানোর আগে Tap করা যাবে না |
| `hidden` | `true` হলে প্রথম Tap-এ শুধু দিক প্রকাশ পায় |
| `frozen` | `true` হলে পাশের (উপর/নিচ/ডান/বাঁ) কোনো Arrow সরলে বরফ গলে |
| `color` | রঙের নম্বর (০ থেকে)। Level-এ `ordered_colors` থাকলে ছোট নম্বর আগে |
| `bend`, `turn` | Curved: `bend` ঘর সোজা, তারপর ৯০° (`1` ঘড়ির কাঁটার দিকে, `-1` উল্টো) |
| `patrol` | Moving: প্রতিটি সফল Move-এর পর এই দিকে ১ ঘর যায়, বাধা পেলে উল্টো ঘোরে |

## Arrow ধরনের নিয়ম
- **Long:** পুরো শরীর একসাথে সরে, শরীরের যেকোনো ঘরে Tap চলে।
- **Curved:** সোজা `bend` ঘর, তারপর বাঁক নিয়ে Board-এর কিনারা পর্যন্ত পথ ফাঁকা থাকতে হবে।
- **Double:** দুই দিকের যেকোনো একটি পথ ফাঁকা হলেই বের হয়।
- **Rotating:** আটকে থাকলে ভুল গণ্য হয় না, ৯০° ঘুরে যায় (Move গোনা হয়)।
- **Locked:** `lock` সংখ্যক Arrow সরার আগে Tap করলে কিছু হয় না (Life কমে না)।
- **Hidden:** প্রথম Tap দিক দেখায়, দ্বিতীয় Tap থেকে স্বাভাবিক।
- **Frozen:** পাশের Arrow সরলে গলে। আগে Tap করলে কিছু হয় না।
- **Explosive:** সরে গেলে চারপাশের (৮ ঘর) Arrow ধ্বংস হয়; পাশের Explosive Arrow-ও ফাটে (Chain Reaction)।
- **Special:** সোনালি রত্ন। বিস্ফোরণে ধ্বংস হয় না। সংগ্রহ করলে Gems গোনা হয়।
- **Moving:** প্রতিটি সফল Exit-এর পর ১ ঘর চলে।
- **Ordered colors:** ভুল ক্রমে Tap করলে ভুল গণ্য হয়।

## Board ধরন
```json
"holes": [[0,0],[3,2]],
"walls": [[2,2]],
"ordered_colors": true,
"expansions": [{"after": 4, "width": 6, "height": 6, "arrows": [[4,4,0]]}]
```
- `holes`: খালি জায়গা (Board-এর আকার বদলায়)। Arrow বসানো যায় না, পথ আটকায় না।
- `walls`: স্থির বাধা। পথ আটকায়।
- `expansions`: `after` সংখ্যক Arrow সরলে Board বড় হয় এবং নতুন Arrow আসে। Level তখনই জেতা যখন সেগুলোও শেষ।
- Layer: একই ঘরে ভিন্ন `layer`-এর Arrow থাকতে পারে।

## Solver
Order-নির্ভর নয় এমন Level-এ দ্রুত Greedy Solver (`greedy_solver.gd`)। Moving Arrow বা Expansion থাকলে Exact Solver (`exact_solver.gd`)। এই ধরনের Level ছোট রাখো।
`puzzle_solver.gd` নিজে বেছে নেয়। CI প্রতিটি Level যাচাই করে।

---

# Maze Level (সাপ) Format

Level ১–৫০ হলো Maze Level: অনেক লম্বা, বাঁকা Arrow ("সাপ") দিয়ে ঘন করে ভরা Board।

```json
{"x": 4, "y": 2, "dir": 2, "body": [[3,2],[3,3],[2,3]]}
```

- `x, y` = মাথা (Head), `dir` = মাথা যেদিকে তাকিয়ে আছে।
- `body` = মাথার পরের ঘরগুলো, মাথা থেকে লেজের ক্রমে। প্রতিটি ঘর আগেরটার ঠিক পাশের (উপর/নিচ/ডান/বাঁ) হতে হবে।
- সাপের যেকোনো ঘরে Tap করলে পুরো সাপ নড়ে।
- শুধু **মাথার সামনের সোজা পথ** দেখা হয়। পথ ফাঁকা হলে সাপ নিজের শরীরের পথ ধরে ধীরে ধীরে বেরিয়ে যায়।
- `body` শুধু `normal` Arrow-এ চলে।

## Level ধারাবাহিকতা
| Level | ধরন |
|---|---|
| 1 – 80 | Maze: প্রতিটি Board আগেরটার চেয়ে একটু বড় (৬×৮ থেকে ১৯×২৫ পর্যন্ত)। ১–১০ সহজ, ১১ থেকে স্পষ্ট কঠিন |
| 81 – 110 | Mechanic Lab: সাপ দিয়ে ভরা কঠিন Board, প্রতিটিতে একটা নতুন Mechanic (94 ও 95 ছাড়া সব Board পুরো ভরা); `python3 tools/generate_lab_levels.py 81-110` |
| 111 – 200 | Challenge: ৩–৭টি Mechanic মেশানো, সব Board পুরো ভরা (Level ৫–২০০ সব `python3 tools/generate_lab_levels.py ৫-২০০` দিয়ে তৈরি, লম্বা প্যাঁচানো সাপ) |

Maze Level তৈরির নিয়ম: Level ১–৮০-এর প্রতিটি Board সাপ দিয়ে সম্পূর্ণ ভরা (কোনো ঘর ফাঁকা নেই)। প্রতিটি Level Solver দিয়ে যাচাই হয়।
- Level ১–১০: সহজ, কমপক্ষে ৪ ধাপের নির্ভরতা (`count_layers`)
- Level ১১–২০: আরও জটিল, কমপক্ষে ৮ ধাপ
- Level ২১–৮০: অনেক কঠিন দেখতে, কিন্তু ভেবে সমাধান করা যায়, কমপক্ষে ১২ ধাপ (Level ৫১–৮০: ২০ ধাপ)
- প্রতিটিতে ৮টির বেশি সাপ থাকতে হয়।

নতুন Maze Level বানাতে `python3 tools/generate_levels.py` চালাও (Level সবসময় solvable হয়)।
