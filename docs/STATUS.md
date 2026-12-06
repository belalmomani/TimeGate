# STATUS (honest) — version 0.2.0 (Godot 4 port)

## Build state
- **Nothing has been compiled or run in Godot.** No Godot, Android SDK or network exists where this was written. All GDScript is unverified source; expect parse/runtime errors on the first CI run.
- Checked locally only by tools/validate_repo.py: JSON packs, resource paths, no tabs/indent, bracket balance, packs identical to the Unity copy, builder registration, package name.
- No APK exists yet. The previous Unity build never got past compile (its only seen error was fixed); Unity is now archived.

## What the Godot version contains (source only)
Gate room (ring, swirling portal, dice) · flying spirit (CharacterBody3D, joystick/look/up/down/boost/slow, collision slide, bounds, first/third person) · travel: random (only truly playable sites), by country, by civilization, by year · site details with confidence + references · favorites/history/achievements/settings (AR/EN + RTL, volume, quality) · Petra and Jerash procedural worlds (primitives, labelled artistic reconstruction) · Petra merchant NPC with offline reviewed dialogue + optional AI proxy · quests · save with merge · Firebase auth/progress sync + Supabase read via REST · ad policy + consent (Start.io SDK NOT connected) · Android back/pause handling.

## Known gaps / risks
- Engine version `4.7.2` and the Docker tag `barichello/godot-ci:4.7.2` come from web search, not from a test: if the image tag is missing, use the newest tag on Docker Hub.
- export_presets.cfg is hand-written; Godot may rewrite or reject some keys.
- Multi-touch uses raw touch events (not tested on a device). Arabic shaping relies on Godot's advanced text server + DejaVu Sans (not tested).
- Spirit light trail not ported. No licensed assets, voice, animated characters. 44 of 46 sites are "in development".
- Start.io ads, Analytics/Crashlytics not integrated.

## Owner actions
Push, run "Build Android (Godot)", send the log. Add signing secrets (ANDROID_KEYSTORE_BASE64/PASS, ANDROID_KEYALIAS_NAME) and optional service secrets when ready.
