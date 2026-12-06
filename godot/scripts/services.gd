extends Node

# Optional cloud services over plain REST (no SDK, no google-services.json):
#  - Firebase Auth + Firestore (progress sync), - Supabase read-only content, - your own AI proxy.
# Public values come from res://data/runtime_config.json, generated in CI from GitHub secrets.
# Nothing here pretends to be connected: every feature stays off until its values exist.
const AUTH_PATH := "user://auth.cfg"

var ai_url := ""
var fb_api_key := ""
var fb_project := ""
var sb_url := ""
var sb_anon := ""

var _refresh := ""
var _uid := ""
var _email := ""
var _id_token := ""
var _expires_at := 0.0
var _last_ai := -100.0


func _ready() -> void:
    var path := "res://data/runtime_config.json"
    if FileAccess.file_exists(path):
        var c = JSON.parse_string(FileAccess.get_file_as_string(path))
        if typeof(c) == TYPE_DICTIONARY:
            var u := str(c.get("aiProxyUrl", ""))
            if u.begins_with("https://"):
                ai_url = u
            fb_api_key = str(c.get("firebaseApiKey", ""))
            fb_project = str(c.get("firebaseProjectId", ""))
            var su := str(c.get("supabaseUrl", ""))
            if su.begins_with("https://"):
                sb_url = su.rstrip("/")
            sb_anon = str(c.get("supabaseAnonKey", ""))
    var cf := ConfigFile.new()
    if cf.load(AUTH_PATH) == OK:
        _refresh = str(cf.get_value("auth", "refresh", ""))
        _uid = str(cf.get_value("auth", "uid", ""))
        _email = str(cf.get_value("auth", "email", ""))


# ---------------- status ----------------
func firebase_enabled() -> bool:
    return fb_api_key != "" and fb_project != ""


func supabase_enabled() -> bool:
    return sb_url != "" and sb_anon != ""


func ai_enabled() -> bool:
    return ai_url != ""


func ads_enabled() -> bool:
    return false  # Start.io SDK is not connected yet (needs App ID + plugin).


func signed_in() -> bool:
    return _refresh != ""


func email() -> String:
    return _email


func status_lines() -> Array:
    return [
        "Start.io: needs App ID + SDK plugin (see docs/SERVICES.md)",
        ("Firebase (REST): signed in as " + _email) if signed_in() else ("Firebase (REST): configured, signed out" if firebase_enabled() else "Firebase: not configured"),
        "Supabase: configured (anon key, read-only)" if supabase_enabled() else "Supabase: not configured",
        "AI guide: proxy URL set (untested)" if ai_enabled() else "AI guide: needs secure proxy URL (no API keys in the APK)",
    ]


func show_interstitial(done: Callable) -> void:
    done.call(false)


# ---------------- Firebase ----------------
func _store_tokens(id_token: String, refresh: String, uid: String, mail: String, expires_in: String) -> void:
    _id_token = id_token
    _refresh = refresh
    _uid = uid
    if mail != "":
        _email = mail
    var secs := int(expires_in) if expires_in.is_valid_int() else 3000
    _expires_at = Time.get_unix_time_from_system() + secs - 60
    var cf := ConfigFile.new()
    cf.set_value("auth", "refresh", _refresh)
    cf.set_value("auth", "uid", _uid)
    cf.set_value("auth", "email", _email)
    cf.save(AUTH_PATH)


func _friendly(r: Dictionary) -> String:
    if r["error"] != "":
        return "network: " + r["error"]
    var b: String = r["text"]
    if b.contains("EMAIL_EXISTS"):
        return "EMAIL_EXISTS"
    if b.contains("INVALID_LOGIN_CREDENTIALS") or b.contains("INVALID_PASSWORD") or b.contains("EMAIL_NOT_FOUND"):
        return "INVALID_LOGIN"
    if b.contains("WEAK_PASSWORD"):
        return "WEAK_PASSWORD"
    if b.contains("OPERATION_NOT_ALLOWED"):
        return "Email/Password sign-in is not enabled in the Firebase console"
    return "HTTP %d" % int(r["code"])


func _auth_url(op: String) -> String:
    return "https://identitytoolkit.googleapis.com/v1/accounts:%s?key=%s" % [op, fb_api_key]


func _doc_url() -> String:
    return "https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents/users/%s" % [fb_project, _uid]


func _bearer() -> PackedStringArray:
    return PackedStringArray(["Content-Type: application/json", "Authorization: Bearer " + _id_token])


# Returns "" on success, otherwise an error code string.
func sign_in(mail: String, password: String, create: bool) -> String:
    if not firebase_enabled():
        return "not configured"
    var body := JSON.stringify({"email": mail, "password": password, "returnSecureToken": true})
    var r: Dictionary = await Http.send(HTTPClient.METHOD_POST, _auth_url("signUp" if create else "signInWithPassword"), body, PackedStringArray(["Content-Type: application/json"]))
    if r["code"] != 200:
        return _friendly(r)
    var j = JSON.parse_string(r["text"])
    if typeof(j) != TYPE_DICTIONARY:
        return "bad response"
    _store_tokens(str(j.get("idToken", "")), str(j.get("refreshToken", "")), str(j.get("localId", "")), str(j.get("email", mail)), str(j.get("expiresIn", "")))
    return ""


func sign_out() -> void:
    _id_token = ""
    _refresh = ""
    _uid = ""
    _email = ""
    DirAccess.remove_absolute(ProjectSettings.globalize_path(AUTH_PATH))


func _ensure_token() -> String:
    if not signed_in():
        return "signed out"
    if _id_token != "" and Time.get_unix_time_from_system() < _expires_at:
        return ""
    var body := "grant_type=refresh_token&refresh_token=" + _refresh.uri_encode()
    var r: Dictionary = await Http.send(HTTPClient.METHOD_POST, "https://securetoken.googleapis.com/v1/token?key=" + fb_api_key, body, PackedStringArray(["Content-Type: application/x-www-form-urlencoded"]))
    if r["code"] != 200:
        if r["error"] == "":
            sign_out()
        return _friendly(r)
    var j = JSON.parse_string(r["text"])
    if typeof(j) != TYPE_DICTIONARY:
        return "bad response"
    _store_tokens(str(j.get("id_token", "")), str(j.get("refresh_token", "")), str(j.get("user_id", "")), "", str(j.get("expires_in", "")))
    return ""


# Pull remote progress, merge (union; never loses data), push the merged result. Returns "" on success.
func sync_progress() -> String:
    var err: String = await _ensure_token()
    if err != "":
        return err
    var r: Dictionary = await Http.send(HTTPClient.METHOD_GET, _doc_url(), "", _bearer())
    if r["code"] == 200:
        var d = JSON.parse_string(r["text"])
        if typeof(d) == TYPE_DICTIONARY and d.has("fields") and d["fields"].has("progress"):
            var remote = JSON.parse_string(str(d["fields"]["progress"].get("stringValue", "")))
            if typeof(remote) == TYPE_DICTIONARY:
                SaveStore.merge_from(remote)
    elif r["code"] != 404:
        return _friendly(r)
    var body := JSON.stringify({"fields": {
        "progress": {"stringValue": JSON.stringify(SaveStore.data)},
        "updatedUtc": {"stringValue": str(SaveStore.data.get("updatedUtc", ""))},
    }})
    var r2: Dictionary = await Http.send(HTTPClient.METHOD_PATCH, _doc_url() + "?updateMask.fieldPaths=progress&updateMask.fieldPaths=updatedUtc", body, _bearer())
    return "" if r2["code"] == 200 else _friendly(r2)


# Deletes the cloud document and then the Firebase account. Local data is untouched.
func delete_account() -> String:
    var err: String = await _ensure_token()
    if err != "":
        return err
    var r: Dictionary = await Http.send(HTTPClient.METHOD_DELETE, _doc_url(), "", _bearer())
    if r["code"] != 200 and r["code"] != 404:
        return _friendly(r)
    var r2: Dictionary = await Http.send(HTTPClient.METHOD_POST, _auth_url("delete"), JSON.stringify({"idToken": _id_token}), PackedStringArray(["Content-Type: application/json"]))
    if r2["code"] == 200:
        sign_out()
        return ""
    return _friendly(r2)


# ---------------- Supabase ----------------
func supabase_published_packs() -> Dictionary:
    var h := PackedStringArray(["apikey: " + sb_anon, "Authorization: Bearer " + sb_anon])
    var r: Dictionary = await Http.send(HTTPClient.METHOD_GET, sb_url + "/rest/v1/packs?select=id,pack_version,status&published=eq.true", "", h)
    if r["code"] != 200:
        return {"ok": false, "text": r["error"] if r["error"] != "" else "HTTP %d" % int(r["code"])}
    var j = JSON.parse_string(r["text"])
    if typeof(j) != TYPE_ARRAY:
        return {"ok": false, "text": "bad response"}
    var lines: Array = []
    for p in j:
        lines.append("%s v%s (%s)" % [p.get("id", ""), p.get("pack_version", ""), p.get("status", "")])
    return {"ok": true, "text": "\n".join(lines)}


# ---------------- AI proxy (your own server; the LLM key never ships in the APK) ----------------
func ai_ask(character_id: String, question: String) -> Dictionary:
    var now := Time.get_ticks_msec() / 1000.0
    if now - _last_ai < 3.0:
        return {"ok": false, "text": "rate limit"}
    _last_ai = now
    var q := question.substr(0, 300)
    var body := JSON.stringify({"characterId": character_id, "question": q, "lang": Loc.lang})
    var r: Dictionary = await Http.send(HTTPClient.METHOD_POST, ai_url, body, PackedStringArray(["Content-Type: application/json"]))
    if r["code"] != 200:
        return {"ok": false, "text": r["error"] if r["error"] != "" else "HTTP %d" % int(r["code"])}
    var j = JSON.parse_string(r["text"])
    if typeof(j) != TYPE_DICTIONARY or str(j.get("answer", "")) == "":
        return {"ok": false, "text": "empty response"}
    return {"ok": true, "text": str(j["answer"]).substr(0, 600)}
