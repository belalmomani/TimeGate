extends RefCounted

# Maps a pack's "worldBuilder" id to the script that builds that world.
const PetraWorld = preload("res://scripts/petra_world.gd")
const JerashWorld = preload("res://scripts/jerash_world.gd")

const BUILDERS := ["petra_v1", "jerash_v1"]


static func has_builder(id: String) -> bool:
    return BUILDERS.has(id)


# Returns {"root": Node3D, "spawn": Vector3, "spawn_yaw": float, "bounds": AABB, "pois": Array, "npcs": Array}
static func build(id: String, site: Dictionary) -> Dictionary:
    match id:
        "petra_v1":
            return PetraWorld.build(site)
        "jerash_v1":
            return JerashWorld.build(site)
    return {}
