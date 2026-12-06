# TimeGate | بوابة الزمن
Android 3D time-travel exploration game. Package id (fixed forever): `com.timegate.timetravel`.
You fly as a blue energy spirit through a time gate into historical sites. Current engine: **Godot 4** (see `godot/README.md`, built by `.github/workflows/build-godot.yml`, no license). The earlier Unity 6 project is kept in the repo root as an archive (its workflow is manual-only).

## Layout
`Assets/Scripts/{Core,Data,Travel,UI,World,Services,Dialogue}` code · `Assets/Resources/Packs/*.json` destination packs (data separate from code) · `Assets/Editor/BuildScript.cs` CI entry · `tools/validate_repo.py` pre-build checks · `supabase/` SQL · `firebase/` rules · `docs/` status, assets, services.

## Add a destination
1. Add `Assets/Resources/Packs/<id>.json` (status `planned` until playable). 2. Implement a world builder, register it in `World/WorldFactory.cs`. 3. Set `playable:true`, `worldBuilder`. Random travel and menus pick it up automatically; planned/unbuilt sites are shown as "in development" and never selectable.

## Build (CI)
Secrets: `UNITY_LICENSE`, `UNITY_EMAIL`, `UNITY_PASSWORD`; optional signing: `ANDROID_KEYSTORE_NAME/BASE64/PASS`, `ANDROID_KEYALIAS_NAME/PASS`; optional services: `FIREBASE_API_KEY`, `FIREBASE_PROJECT_ID`, `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `AI_PROXY_URL`. Push to `main` → APK artifact; push tag `v0.1.0` → GitHub Release. Bump `version.json` (versionCode strictly increasing; same keystore forever). Unity version is in `ProjectSettings/ProjectVersion.txt`.

## Honest status → docs/STATUS.md
