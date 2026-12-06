# Changelog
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
