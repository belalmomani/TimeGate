extends Node

# Local progress/settings. JSON in user://, atomic-ish write, backup, never auto-deletes progress.
const SAVE_PATH := "user://save.json"
const CURRENT_SCHEMA := 1

var data: Dictionary = {}


func _init() -> void:
    data = _defaults()


func _defaults() -> Dictionary:
    return {
        "schemaVersion": CURRENT_SCHEMA,
        "updatedUtc": "",
        "volume": 1.0,
        "adsConsent": 0,
        "tripsSinceAd": 0,
        "language": "ar",
        "lastSiteId": "",
        "visits": [],
        "favorites": [],
        "inspectedPois": [],
        "completedQuests": [],
        "sensitivity": 1.0,
        "invertY": false,
        "reduceEffects": false,
        "quality": 1,
        "arabicMode": 0,
    }


func load_save() -> void:
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
    if typeof(parsed) != TYPE_DICTIONARY:
        push_warning("[TimeGate] Save unreadable; keeping a copy and starting fresh.")
        DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE_PATH), ProjectSettings.globalize_path(SAVE_PATH) + ".corrupt-" + str(int(Time.get_unix_time_from_system())))
        data = _defaults()
        return
    var d := _defaults()
    for k in parsed.keys():
        d[k] = parsed[k]
    d["schemaVersion"] = maxi(int(d["schemaVersion"]), CURRENT_SCHEMA)
    data = d


func save() -> void:
    data["updatedUtc"] = Time.get_datetime_string_from_system(true)
    var tmp := SAVE_PATH + ".tmp"
    var f := FileAccess.open(tmp, FileAccess.WRITE)
    if f == null:
        push_warning("[TimeGate] Save failed (storage full?): error %d" % FileAccess.get_open_error())
        return
    f.store_string(JSON.stringify(data))
    f.close()
    if FileAccess.file_exists(SAVE_PATH):
        DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE_PATH), ProjectSettings.globalize_path(SAVE_PATH) + ".bak")
    DirAccess.copy_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(SAVE_PATH))
    DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))


func add_visit(pack_id: String, site_id: String) -> void:
    data["visits"].append({"packId": pack_id, "siteId": site_id, "utc": Time.get_datetime_string_from_system(true)})
    while data["visits"].size() > 200:
        data["visits"].pop_front()
    data["lastSiteId"] = site_id
    save()


func is_favorite(site_id: String) -> bool:
    return data["favorites"].has(site_id)


func toggle_favorite(site_id: String) -> void:
    if data["favorites"].has(site_id):
        data["favorites"].erase(site_id)
    else:
        data["favorites"].append(site_id)
    save()


# Conflict policy: union of progress (nothing is ever lost); settings come from whichever side was saved last.
func merge_from(r: Dictionary) -> void:
    for key in ["favorites", "inspectedPois", "completedQuests"]:
        for v in r.get(key, []):
            if not data[key].has(v):
                data[key].append(v)
    var seen := {}
    for v in data["visits"]:
        seen["%s|%s|%s" % [v.get("packId", ""), v.get("siteId", ""), v.get("utc", "")]] = true
    for v in r.get("visits", []):
        var k := "%s|%s|%s" % [v.get("packId", ""), v.get("siteId", ""), v.get("utc", "")]
        if not seen.has(k):
            seen[k] = true
            data["visits"].append(v)
    data["visits"].sort_custom(func(a, b): return str(a.get("utc", "")) < str(b.get("utc", "")))
    while data["visits"].size() > 200:
        data["visits"].pop_front()
    if str(r.get("updatedUtc", "")) > str(data.get("updatedUtc", "")):
        for key in ["language", "sensitivity", "invertY", "reduceEffects", "quality", "volume", "arabicMode", "lastSiteId"]:
            if r.has(key):
                data[key] = r[key]
    save()
