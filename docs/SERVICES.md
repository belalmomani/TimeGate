# Services — code written (REST), NOT connected or tested
Source of truth (no duplication): **Firebase** = auth + per-user progress/favorites sync; **Supabase** = historical content tables (`supabase/migrations/0001_init.sql`, RLS: read-only published content for anon). AI guide = your secure proxy only.
| Service | Needs from you | Where it goes |
|---|---|---|
| Firebase | Web API key + project id | CI secrets `FIREBASE_API_KEY`, `FIREBASE_PROJECT_ID` |
| Supabase | project URL + **anon** key; apply the SQL | CI secrets `SUPABASE_URL`, `SUPABASE_ANON_KEY`; never the service_role key |
| Start.io | real App ID + official Unity plugin (use test ads in dev) | not wired yet (SDK package + version needed) |
| AI guide | URL of your server proxy holding the LLM key | CI secret `AI_PROXY_URL` |

## Implemented in code (untested until first build)
- **Firebase via REST** (`Services/FirebaseRestSync.cs`): email/password sign-in/up/out, token refresh, Firestore progress sync (union merge, nothing lost), account + cloud data deletion. No SDK, no google-services.json. Analytics/Crashlytics are NOT included (they need the SDK).
- **Supabase via REST** (`Services/SupabaseClient.cs`): read-only published content with the anon key.
- Values reach the app through `Assets/Resources/runtime_config.json`, generated in CI from GitHub secrets (all optional; missing = feature off).
- Firebase console setup: Authentication → enable Email/Password; Firestore → create database; paste `firebase/firestore.rules` and Publish.
- Known limit: the refresh token is kept in PlayerPrefs (not encrypted).
- Ads: `Core/AdPolicy.cs` (gate-only, consent-gated, capped) + consent dialog; the Start.io SDK itself is not connected.
