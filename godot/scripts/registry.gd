extends Node

# Loads destination packs (data separate from code) and answers availability questions.
const WorldFactory = preload("res://scripts/world_factory.gd")

var packs: Array = []


func _ready() -> void:
    load_packs()


func load_packs() -> void:
    packs.clear()
    var idx = JSON.parse_string(FileAccess.get_file_as_string("res://data/packs/pack_index.json"))
    if typeof(idx) != TYPE_ARRAY:
        push_warning("[TimeGate] pack_index.json missing or invalid")
        return
    for fname in idx:
        var p = JSON.parse_string(FileAccess.get_file_as_string("res://data/packs/%s.json" % str(fname)))
        if typeof(p) == TYPE_DICTIONARY and p.has("id"):
            packs.append(p)
        else:
            push_warning("[TimeGate] Invalid pack: %s" % str(fname))


# A site is truly available only if its pack is playable, the site is flagged playable,
# and a world builder with that id is registered in code.
func is_available(pack: Dictionary, site: Dictionary) -> bool:
    return pack.get("status", "") == "playable" and bool(site.get("playable", false)) and WorldFactory.has_builder(str(site.get("worldBuilder", "")))


func all_sites() -> Array:
    var out: Array = []
    for p in packs:
        for s in p.get("sites", []):
            out.append({"pack": p, "site": s})
    return out


func available_sites() -> Array:
    return all_sites().filter(func(e): return is_available(e["pack"], e["site"]))


func find_site(site_id: String) -> Dictionary:
    for e in all_sites():
        if e["site"].get("id", "") == site_id:
            return e["site"]
    return {}


func find_pack_of_site(site_id: String) -> Dictionary:
    for e in all_sites():
        if e["site"].get("id", "") == site_id:
            return e["pack"]
    return {}
