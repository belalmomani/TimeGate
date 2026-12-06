# TimeGate — Godot 4 version
Engine: Godot 4.x (GDScript, GL Compatibility renderer, Android). No Unity, no license needed.
The Unity project is kept in the repo root (Assets/, Packages/, ProjectSettings/) as an archive; it is not built any more.

## Run / edit locally
Open `godot/project.godot` in Godot 4.x and press Play (mouse emulates touch).

## Build the APK on GitHub
Workflow `.github/workflows/build-godot.yml` (uses the barichello/godot-ci image, Godot pinned in `GODOT_VERSION`).
- Signed with your release key if these secrets exist: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASS`, `ANDROID_KEYALIAS_NAME` (key password = keystore password).
- Without them it exports a DEBUG-signed APK (installable, but not usable for store updates).
- Optional public values (secrets): `FIREBASE_API_KEY`, `FIREBASE_PROJECT_ID`, `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `AI_PROXY_URL` → written to `godot/data/runtime_config.json` at build time.
- Version comes from the root `version.json`.

## Layout
`scripts/` (main, ui, hud, spirit, flight_camera, worlds, gate_room, dice, services...) · `data/packs/` destination packs (must match `Assets/Resources/Packs`) · `assets/fonts/` · `scenes/main.tscn` · `export_presets.cfg`.

## Add a destination
Add `data/packs/<id>.json` (+ copy to Assets/Resources/Packs, + add the name to `pack_index.json`), write `scripts/<x>_world.gd`, register its id in `world_factory.gd`. `python3 tools/validate_repo.py` checks consistency.
