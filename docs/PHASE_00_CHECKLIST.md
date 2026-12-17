# Phase 00 - Definition of Done

- [x] Repo Structure ও Folder
- [x] project.godot (Portrait 1080x1920, GL Compatibility, Typed Warning)
- [x] Android Export Preset (arm64 + armv7)
- [x] GitHub Actions: Unit Tests
- [x] GitHub Actions: Debug APK Build (+ Version Code = Run Number)
- [x] Autoload: EventBus, Log, SaveManager, AudioManager, GameManager
- [x] Save: Atomic write, Checksum, Backup, Migration, Default Merge
- [x] Test Framework + ১৬টি Test
- [x] Coding Standards, Git Workflow, Architecture Docs
- [x] .gitignore, .gitattributes, .editorconfig, CHANGELOG, VERSION, PR Template

## তোমার যাচাই (GitHub-এ Push করার পর)
- [ ] Actions -> **Unit Tests** সবুজ
- [ ] Actions -> **Build Android Debug APK** সবুজ
- [ ] APK ফোনে Install করে "ARROW MASTERS v0.1.0" লেখা দেখা যায়
- [ ] সব ঠিক হলে `v0.1.0` Tag দেওয়া

## পরে করার (Phase 00-এর বাইরে, Phase 17-এ)
- Release Keystore ও Signed AAB
- Package Name চূড়ান্ত করা: এখন `com.jidan.arrowmasters`। Play Store-এ Upload-এর পর এটা আর বদলানো যায় না।
