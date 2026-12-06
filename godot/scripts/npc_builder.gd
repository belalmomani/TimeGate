extends RefCounted

# PLACEHOLDER character from primitives (no licensed character model/skeleton yet). Faces the camera when near.
const Fx = preload("res://scripts/fx.gd")


class NpcIdle:
    extends Node3D
    var _base := Vector3.ZERO
    var _phase := 0.0

    func _ready() -> void:
        _base = position
        _phase = randf() * 6.0

    func _process(delta: float) -> void:
        position = _base + Vector3.UP * sin(Time.get_ticks_msec() / 1000.0 * 1.2 + _phase) * 0.03
        var cam := get_viewport().get_camera_3d()
        if cam == null:
            return
        var to := cam.global_position - global_position
        to.y = 0.0
        if to.length() < 18.0 and to.length_squared() > 0.01:
            rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 2.0 * delta)


static func build(character: Dictionary, ground_pos: Vector3, parent: Node3D) -> Node3D:
    var go := NpcIdle.new()
    go.name = "NPC_" + str(character.get("id", "npc"))
    go.position = ground_pos + Vector3.UP * 0.95
    parent.add_child(go)
    var cloth := Fx.lit(Color(0.55, 0.32, 0.2))
    var skin := Fx.lit(Color(0.72, 0.52, 0.38))
    var wrap := Fx.lit(Color(0.85, 0.8, 0.68))
    Fx.capsule(go, Vector3.ZERO, 0.38, 1.9, cloth, "Body", true)
    Fx.sphere(go, Vector3(0, 1.12, 0), 0.19, skin, "Head", false)
    Fx.sphere(go, Vector3(0, 1.22, 0), 0.23, wrap, "Headwrap", false, Vector3(1.0, 0.65, 1.0))
    var mark_mat := Fx.additive(Color(0.99, 0.8, 0.3, 0.7))
    mark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    Fx.quad(go, Vector3(0, 2.2, 0), Vector2(1.2, 1.2), mark_mat, "Marker")
    return go
