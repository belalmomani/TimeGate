# Changelog
## 0.2.3 (versionCode 5)
- Manual Arabic shaping is now the DEFAULT (was auto). Home screen has Latin-only buttons: Language (EN/AR) and Arabic fix (MANUAL/AUTO/ENGINE), usable even if Arabic renders badly.
- About shows the app version and the current Arabic mode.

## 0.2.2 (versionCode 4)
- Added manual Arabic shaping fallback (joined letters + visual ordering + own line wrapping). Automatic when the engine text server cannot shape; can be forced via Settings (AUTO/MANUAL/ENGINE).

## 0.2.1 (versionCode 3)
- Fix: Arabic text broken into single letters — small buttons no longer use word-wrap with shrink width; labels get a definite minimum width.
- About screen now shows the active text server and a visual Arabic test line.
- project.godot: text driver explicitly set to Advanced.

## 0.2.0 (versionCode 2) — Godot 4 port, NOT BUILT YET
- Whole game ported from Unity to Godot 4 (GDScript): gate room + dice, flying spirit, travel (random/country/civilization/year), Petra + Jerash worlds, NPC chat, quests, achievements, save + merge, Firebase/Supabase/AI REST, ad policy + consent, AR/EN with RTL.
- New CI: build-godot.yml (no license needed). Unity workflow is manual-only (archived).
- Not ported: spirit light trail (particles only), Unity-specific editor build script.

## 0.1.0 (versionCode 1) — unreleased, NOT BUILT
- Foundation: Unity project skeleton, flying spirit, time-gate room + dice, Petra + Jerash prototypes (procedural), save system, CI workflow.
- Added: Petra merchant NPC, offline chat, AI proxy client (unverified), PackDownloader, Firebase REST auth+progress sync, Supabase REST client, Account screen, runtime_config from CI secrets, firestore.rules.
- Added: AdPolicy + consent (SDK not connected), by-year travel, achievements, volume.
- Data: 46 Jordan sites registered (2 playable, 44 planned; planned descriptions owner-supplied and unverified).
- Fix: shadowed local variable in PetraWorld (CS0136).
