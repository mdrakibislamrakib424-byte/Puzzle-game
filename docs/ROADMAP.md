# ARROW MASTERS — Final Professional Roadmap (Godot 4)

> প্রজেক্টের নাম আপাতত ARROW MASTERS (পরে বদলানো যাবে)।
> Genre: Logic + Strategy + Brain Puzzle | Platform: Android | Offline First + Optional Online
> Model: Free-to-Play + Ads + Optional Purchases | Dev: Solo

---

## ০. মূল নিয়ম (সব Phase-এ প্রযোজ্য)

1. একটি Phase শেষ → Testing → Bug Fix → তারপর পরের Phase।
2. সব পরিবর্তন Additive: আগের কোনো Feature কখনো মুছব না।
3. Code Standard: Typed GDScript, Error Handling, Comment, ছোট ও একক-দায়িত্বের Script।
4. সব Level JSON Data দিয়ে চলবে; Engine বারবার বদলাতে হবে না।
5. Offline Classic Mode-এর জন্য Internet কখনো বাধ্যতামূলক নয়।
6. Arrow Puzzle-এর নাম, Logo, Artwork, Level, Code কপি করব না। সব নিজস্ব।
7. প্রতিটি Phase-এ "Definition of Done" পূরণ না হলে পরের Phase শুরু নয়।
8. সব কাজ GitHub-এ: Code → Commit → GitHub Actions → APK।

---

## ১. Technology Stack (Godot 4)

| কাজ | প্রযুক্তি |
|---|---|
| Engine | Godot 4.x (Android Export) |
| Language | Typed GDScript |
| Puzzle Logic | Custom Puzzle Engine (UI থেকে আলাদা, Pure Logic) |
| UI | Godot Control Nodes + Theme Resource |
| Level Data | JSON (`data/levels/`) |
| Local Save | JSON Save File + Version Number + Checksum |
| Unit Test | GUT (Godot Unit Test) |
| Backend / Auth / DB | Supabase (REST API, Godot HTTPRequest) |
| Ads | AdMob (Godot Android Plugin) |
| Purchase | Google Play Billing (Godot Android Plugin) |
| Crash / Analytics | Firebase Crashlytics / Analytics |
| Localization | Godot TranslationServer (English + বাংলা) |
| Version Control | GitHub |
| Build | GitHub Actions (Debug APK → Signed AAB) |

---

## ২. Repository Structure

```
.github/workflows/    # CI: build, test, release
addons/               # GUT, AdMob, Billing plugins
assets/sprites|audio|fonts|themes/
data/levels/          # world_01/level_001.json ...
data/config/          # difficulty, rewards, shop
scenes/game|ui|menus/
scripts/core|managers|arrows|grid|solver|generator|ui|online/
tests/                # GUT test files
tools/                # Level validator, level batch scripts
docs/                 # ROADMAP.md, DESIGN.md, CHANGELOG.md
```

---

## ৩. Phase 00 — Foundation (নতুন যোগ করা, সবার আগে)

মূল Roadmap-এ ছিল না, কিন্তু এটা ছাড়া Professional কাজ সম্ভব নয়।

- Repo Structure ও Folder তৈরি (GitHub Actions দিয়ে)।
- `project.godot`: Portrait Orientation, Stretch Mode, Mobile Renderer।
- Android Export Preset ও GitHub Actions-এ Debug APK Build।
- Autoload (Singleton) কাঠামো: GameManager, SaveManager, AudioManager, EventBus।
- Code Standard Document ও Naming Convention।
- GUT Test Framework বসানো।
- Git Branch নিয়ম: `main` (Stable), `dev` (কাজ), `feature/*`।
- CHANGELOG ও Version Numbering (`0.1.0` থেকে)।

**Done:** খালি Project থেকে CI Debug APK Build হয়ে ফোনে খোলে।

---

## ৪. Phase 01 — Core Gameplay System

**১. Advanced Arrow System:** ৮ দিকের Movement; Horizontal, Vertical, Diagonal; Short, Long, Curved, Double, Rotating, Locked, Hidden, Multi-colored, Special, Moving, Frozen, Explosive Arrow।

**২. Grid System:** 4×4, 5×5, 6×6, 7×7, 8×8, 10×10, Custom, Irregular, Multi-layer, Expandable Grid।

**৩. Movement Logic:** Accurate Path Detection, Blocked Path Detection, Arrow Collision, Movement ও Direction Validation, Exit ও Boundary Detection, Dynamic Grid Update, Sequential Movement, Chain Reaction।

**৪. Life ও Mistake System:** Limited Lives, Mistake Counter, Unlimited Practice Mode, Perfect Clear, Retry, Undo, Recovery Option, No Mistake Challenge।

**৫. Touch Controls:** Single Tap, Double Tap (ঐচ্ছিক), Smooth Selection, Haptic Feedback, Tap Animation, Touch Accuracy, Accidental Tap Protection।

**Done:** ১০টি Prototype Level পুরো খেলা যায়; Logic-এর Unit Test পাস।

---

## ৫. Phase 02 — Advanced Puzzle Mechanics (৩৫টি)

প্রতিটি Mechanic ধীরে ধীরে Introduce হবে, প্রতিটির আলাদা Tutorial Level ও Unit Test থাকবে।

| গ্রুপ | Mechanics |
|---|---|
| Arrow ধরন | 1 Rotating, 2 Moving, 3 Locked, 4 Key Unlock, 5 Bomb, 6 Teleport, 7 Split, 8 Merge, 9 Double Direction, 10 Invisible, 11 Frozen, 12 Color Switch, 13 Magnetic, 14 Mirror |
| Gate ও Block | 15 Portal Gate, 16 Moving Block, 17 Rotating Block, 18 One-way Gate, 19 Timed Gate, 20 Pressure Switch, 27 Disappearing Block |
| নিয়ম ও Logic | 21 Chain Reaction, 22 Multi-exit Puzzle, 23 Restricted Move, 24 Limited Path, 25 Reverse Direction, 26 Gravity Shift |
| বিশেষ Board | 28 Arrow Conveyor, 29 Multi-layer Board, 30 Combination Puzzle, 31 Color Matching, 32 Numbered Arrow, 33 Laser Barrier, 34 Moving Exit, 35 Boss Puzzle Mechanism |

**Done:** ৩৫টির প্রতিটি আলাদা Test Level-এ কাজ করে এবং একে অপরের সাথে ভাঙে না।

---

## ৬. Phase 03 — World ও Level System

**১০টি World, লক্ষ্য ৫০০ Level:**

| World | নাম | Level |
|---|---|---|
| 1 | Beginner Valley | 1–50 |
| 2 | Arrow City | 51–100 |
| 3 | Block Kingdom | 101–150 |
| 4 | Rotation World | 151–200 |
| 5 | Frozen Maze | 201–250 |
| 6 | Magnetic Zone | 251–300 |
| 7 | Portal Dimension | 301–350 |
| 8 | Dark Labyrinth | 351–400 |
| 9 | Quantum World | 401–450 |
| 10 | Master Universe | 451–500 |

**Difficulty:** Beginner, Easy, Normal, Medium, Hard, Very Hard, Expert, Master, Grandmaster।

**Progression:** Level ও World Unlock, ১–৩ Star, Perfect Clear, Replay, Level Skip, Level ও World Completion Reward, Progress %, Best Score, Best Time (ঐচ্ছিক)।

**Objective:** সব Arrow সরানো; নির্দিষ্ট রঙ; নির্দিষ্ট ক্রম; নির্দিষ্ট Move; ভুল না করা; সব Key সংগ্রহ; সব Exit Unlock; Special Object উদ্ধার; নির্দিষ্ট সংখ্যক Arrow বাঁচানো।

**Done:** World 1 (৫০ Level) পুরো Playable, Progress Save হয়।

---

## ৭. Phase 04 — Game Modes

- **Classic:** মূল Puzzle, ধাপে ধাপে কঠিন, No Timer Option।
- **Time Attack:** Timer, Fast Completion, Time Bonus, Speed Ranking।
- **Endless:** একের পর এক Puzzle, বাড়তি Difficulty, Endless Score, Highest Record।
- **Expert:** No Hint, Limited Life, কঠিন Grid, Perfect Solution।
- **Daily Challenge:** প্রতিদিন নতুন Puzzle, Daily Reward, Streak, Daily Trophy।
- **Weekly Tournament:** সবার একই Puzzle, Weekly Ranking, Top Player Reward, History।
- **Special Event:** Halloween, Winter, Summer, Anniversary, Limited-time Level।

**Done:** প্রতিটি Mode আলাদা Menu থেকে চালু হয়; Daily Puzzle Date-Seed দিয়ে সবার জন্য এক।

---

## ৮. Phase 05 — Hint, Undo ও Puzzle Solver

- **Hint:** Safe Arrow Highlight, Next Best Move, Step-by-Step, Full Solution Preview, Mistake ও Blocked Path Explanation, Smart Recommendation, Cooldown, Free ও Rewarded Hint।
- **Undo ও Recovery:** Last ও Multiple Move Undo, Full Restart, Auto Recovery, Mistake History, Move Replay, Solution Replay।
- **Smart Solver:** Solvability Checker, Valid Move Detection, Deadlock Detection, Multiple Solution Detection, Minimum Move, Optimal Solution, Hint Generation, Difficulty Analyzer।

Solver শুধু Hint-এর জন্য নয়, Level তৈরির সময়ও Validator হিসেবে কাজ করবে।

**Done:** ১০০টি Level-এর Solver ফলাফল Brute-force যাচাইয়ের সাথে মেলে।

---

## ৯. Phase 06 — Procedural Level Generation

- **Generator:** Random Grid ও Arrow Placement, Grid Pattern, Obstacle, Random Difficulty, Mechanic Combination, Unique Puzzle।
- **Validation:** প্রতিটি Puzzle Solvable, অন্তত একটি Solution, Infinite Loop নয়, Unfair Deadlock নয়, Difficulty পরীক্ষা, Duplicate Detection।
- **Adaptive Difficulty:** সহজ হলে কঠিন প্রস্তাব; বারবার ব্যর্থ হলে Practice; বেশি Hint হলে Tutorial; দক্ষ হলে Expert Challenge। সবকিছু Offline Data ও Player-এর অনুমতির ভিত্তিতে; হঠাৎ Difficulty বদলাবে না।
- **Seed System (নতুন):** একই Seed = একই Puzzle (Daily/Tournament/Share-এর জন্য জরুরি)।

**Done:** ১০,০০০ Generated Puzzle-এর ১০০% Solver দিয়ে Valid।

---

## ১০. Phase 07 — Professional UI/UX

- **Main Menu:** Logo, Play, Continue, World Map, Daily Challenge, Tournament, Events, Shop, Profile, Achievement, Settings।
- **In-Game UI:** Level Number, Board, Undo, Hint, Restart, Life, Move Counter, Progress, Pause, Victory ও Failure Screen।
- **World Map:** ১০ World, Unlock Animation, Level Progress, Star Collection, Completion, Special Challenge, Locked Preview।
- **Animation:** Arrow Exit, Selection Effect, Grid Transition, Victory, Failure, Reward, Menu Transition, Particle, Button Interaction।
- **Accessibility:** Color-blind Mode, High Contrast, Larger Arrow, Reduced Motion, Haptic ও Sound Toggle, Left/Right-hand Layout, Multi-language।
- **Tutorial ও Onboarding (নতুন):** প্রথম ৫ মিনিটের গাইড, প্রতিটি নতুন Mechanic-এর Intro Popup, Skip Option।

**Done:** নতুন Player কোনো ব্যাখ্যা ছাড়া প্রথম ১০ Level শেষ করতে পারে।

---

## ১১. Phase 08 — Reward ও Collection

- **Collectibles:** Arrow Skin, Grid Theme, Board Background, Arrow Trail, Victory Effect, Sound Pack, Puzzle Frame, Special Visual Effect।
- **Reward:** Stars, Gems, Daily, Weekly, Achievement, World Completion, Event, Tournament Reward।
- **Gallery:** Unlocked ও Locked Theme, Rare ও Legendary, Progress, Equipped Theme, Completion Bonus।

**Done:** Theme বদলালে Game-এ সাথে সাথে প্রয়োগ হয়, Save-এ থাকে।

---

## ১২. Phase 09 — Achievement, Quest ও Statistics

- **Achievement (৬০+):** First Puzzle, ১০/৫০/১০০/৫০০ Level, Perfect Player, No Mistake Master, Speed Solver, Expert Solver, Daily Champion, Puzzle Genius, Grandmaster ইত্যাদি।
- **Quest:** Daily, Weekly, Monthly, Special Event, Collection, Expert Challenge।
- **Statistics:** Total Levels, Wins, Failures, Moves, Average Moves, Hints, Perfect Levels, Fastest Completion, Highest Difficulty, Total Playtime।

**Done:** সব Achievement-এর Trigger Test করা, Duplicate Reward নেই।

---

## ১৩. Phase 10 — Custom Puzzle Creator

- **Level Editor:** Custom Grid Size, Arrow Placement ও Direction, Block, Special Object, Exit, Mechanic, Difficulty, Background, Level Name ও Description।
- **Test ও Validation:** Play Test, Restart, Undo/Redo, Solvability ও Difficulty Check, Duplicate Detection, Save Draft।
- **Community Sharing:** Publish, Share Level Code, Import, Download, Like, Rate, Report, Featured Puzzle।
- **Moderation (নতুন):** Report করা Level Review Queue; অনুপযুক্ত Content Hide।

**Done:** Editor-এ বানানো Level Export → Import → Play সম্পূর্ণ কাজ করে।

---

## ১৪. Phase 11 — Online ও Competitive

- **Leaderboard:** Global, Country, Friends, Weekly, Monthly, Tournament।
- **Multiplayer:** 1v1 Race, Same Puzzle Competition, Turn-based Battle, Friend Challenge, Private Room।
- **Friend System:** Add, Profile, Challenge, Compare, Block, Report।
- **Cloud Save:** Login, Online Save, Restore, Device Sync, Account Recovery, Conflict Protection।

**নিয়ম:** Online ফিচার ছাড়াও পুরো Offline Classic চলবে।

**Done:** দুই Device-এ Cloud Save Sync ও Leaderboard Submit সঠিক।

---

## ১৫. Phase 12 — Monetization

- **Ads:** Rewarded Video, Optional Hint Ad, Extra Undo Ad, Daily Reward Ad, Double Reward Ad, Interstitial, Optional Banner। Puzzle চলার মাঝখানে Ad নয়; Level শেষে Ad-এর সংখ্যা নিয়ন্ত্রিত।
- **In-App Purchase:** Remove Ads, Premium Theme Pack, Special Arrow Skin, Hint Pack, Gem Pack, Starter Bundle, Cosmetic Bundle।
- **Premium Membership:** Ad-free, Exclusive Theme, Premium Pack, Monthly Cosmetic Reward, Profile Badge।
- **Shop:** Theme, Arrow Skin, Effect, Gem Shop, Special Offers, Seasonal Shop।

মূল ৫০০ Level টাকা না দিয়েও শেষ করা যাবে।

**Done:** Test Purchase ও Test Ad সফল; Restore Purchase কাজ করে।

---

## ১৬. Phase 13 — Technical Architecture Hardening

Phase 00-তে কাঠামো বসে; এখানে চূড়ান্ত শক্তিশালী করা হবে।

- **Managers:** Game, Grid, Arrow, Movement, Collision, Solver, Generator, Validator, Difficulty Analyzer, Hint, Undo, Reward, Save, Audio, UI, Online, Analytics।
- **Level JSON ফিল্ড:** Level ID, World ID, Grid Size, Arrow Position ও Direction, Obstacle, Mechanics, Objective, Difficulty, Solution, Reward।
- **Save ও Backup:** Auto Save, Manual Backup, Restore, Local Data Validation, Cloud Backup, Offline Progress, Sync Conflict, **Data Version Migration**।
- **Security:** Server-side Reward Validation, Anti-Cheat, Leaderboard Validation, Duplicate Reward Protection, Secure Auth, Supabase Row Level Security, Rate Limiting, Purchase Verification।

**Done:** পুরনো Save File নতুন Version-এ Migrate হয়ে খোলে।

---

## ১৭. Phase 14 — Graphics, Sound ও Polish

- **Graphics:** Premium 2D Vector, HD Arrow, Smooth Grid, Clean Background, Multiple Theme, Light/Dark Mode, Colorful Effect, Responsive Layout, Professional Icon।
- **Sound:** Selection, Movement, Blocked, Victory, Failure, Button, Reward, Background ও Ambient Music।
- **Visual Feedback:** Correct Move Glow, Incorrect Shake, Blocked Path Highlight, Grid Clear, Combo, Perfect Clear, Special Reward Effect।

---

## ১৮. Phase 15 — Performance ও Android Optimization

- Low-end Android Support, 60 FPS Target, Optional 30 FPS।
- RAM, Asset, Texture, Battery Optimization; Fast Loading; ছোট Initial Download; Memory Leak Prevention।
- Screen: 16:9, 18:9, 19.5:9, 20:9, Tablet, বিভিন্ন Resolution, Portrait, Safe Area।
- Offline: Classic Mode, Progress, Level Access, Local Achievement ও Statistics, Online হলে Sync।
- **Budget (নতুন):** APK/AAB সাইজ সীমা ঠিক করা; Cold Start সময় সীমা।

---

## ১৯. Phase 16 — Testing ও QA

- **Gameplay:** প্রতিটি Direction, Grid Size, Collision, Path Detection, Mechanic, Solver, Level Validation, Hint ও Undo Accuracy।
- **Bug:** Crash, Save Loss, UI Overlap, Touch Error, ভুল Movement, Infinite Loop, Duplicate Reward, Loading Error।
- **Player Test:** Beginner, Normal, Expert; Difficulty, Tutorial ও Ad Experience Feedback।
- **Beta:** Internal → Closed Testing; Bug ও Performance Report; Final Fix।
- **Automated (নতুন):** প্রতি Commit-এ GUT Test ও Level Validator CI-তে চলবে; ফেল করলে Build বন্ধ।

---

## ২০. Phase 17 — Google Play Release

- **Branding:** Original Logo, Icon, Splash, Loading Screen, Feature Graphic, Screenshots, Trailer, Promo Image।
- **Play Requirements:** Signed AAB, Unique Package Name, Version Management, Privacy Policy, Terms, Data Safety, Content Rating, Ads Declaration, Testing Requirements, Store Description।
- **Global Launch:** English + বাংলা, Global Availability, Support, Crash ও Release Monitoring।
- **Signing (নতুন):** Keystore GitHub Secrets-এ; কখনো Repo-তে নয়; Keystore-এর Backup আলাদা জায়গায়।
- **Staged Rollout (নতুন):** ১০% → ৫০% → ১০০%।

---

## ২১. Phase 18 — Post-Launch

- **Updates:** নতুন World, Level Pack, Mechanic, Theme, Event, Achievement, Challenge।
- **Community:** Website, Facebook Page, YouTube, Puzzle Sharing, Competition, Feedback System।
- **Future:** আরও Mechanic, Mode, Community Feature, ভাষা, Advanced Editor, Competitive Feature।

---

## ২২. Release Stages (Level সংখ্যা)

| Stage | Level |
|---|---|
| Prototype | 10 |
| Alpha | 30 |
| Beta | 100 |
| Version 1.0 | 200 (সম্পূর্ণ পরীক্ষিত) |
| Version 1.5 | 350 |
| Version 2.0 | 500 |

---

## ২৩. সময়ের অনুমান (Solo)

| কাজ | সময় |
|---|---|
| Foundation + Core | ২–৪ সপ্তাহ |
| Mechanics | ৩–৫ সপ্তাহ |
| Level ও World | ৩–৫ সপ্তাহ |
| UI, Graphics, Sound | ৩–৫ সপ্তাহ |
| Solver, Generator, Editor | ৪–৮ সপ্তাহ |
| Online ও Monetization | ৩–৬ সপ্তাহ |
| Optimization ও Testing | ৩–৫ সপ্তাহ |

মোট প্রায় ৬–১০ মাস বা বেশি।

---

## ২৪. ঝুঁকি ও সতর্কতা

- **Scope বড়:** Online/Multiplayer/Editor অনেক কাজ। v1.0 Release-এর জন্য Offline Core + ২০০ Level আগে শেষ করাই নিরাপদ।
- **Level Quality:** সংখ্যার জন্য Level নয়; প্রতিটি Level Solver দিয়ে যাচাই ও Playtest করা।
- **Ad Policy:** Ads ও Data Safety Declaration সঠিক না হলে Play Store Reject হতে পারে।
- **Backup:** Keystore ও Supabase Config হারালে Update দেওয়া যাবে না।

---

## ২৫. চূড়ান্ত লক্ষ্য

**৫০০ Level | ১০ World | ৩৫+ Mechanic | ৮+ Mode | ৬০+ Achievement | ১৮ Phase (+ Phase 00)**

Gameplay ভালো হবে, Level Quality থাকবে, কম ক্ষমতার Android-এও Smooth চলবে।
