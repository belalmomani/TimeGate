extends Camera3D

# Third/first-person camera that follows the spirit; look comes from touch drag.
const TouchState = preload("res://scripts/touch_state.gd")

var target: Node3D
var sensitivity := 1.0
var invert_y := false
var first_person := false
var yaw := 0.0          # radians, same convention as rotation.y
var pitch := 12.0       # degrees, positive = looking down
var distance := 7.0
var _smooth := Vector3.ZERO
var _initialized := false


func setup(t: Node3D, start_yaw: float) -> void:
    target = t
    yaw = start_yaw
    pitch = 12.0
    _initialized = false
    make_current()


func reset_view() -> void:
    if target != null:
        yaw = target.rotation.y
        pitch = 12.0


func _process(delta: float) -> void:
    if target == null:
        return
    var l := TouchState.consume_look() * (0.12 * sensitivity)
    yaw -= deg_to_rad(l.x)
    pitch = clampf(pitch + l.y * (-1.0 if invert_y else 1.0), -80.0, 80.0)
    rotation = Vector3(-deg_to_rad(pitch), yaw, 0.0)
    var pivot := target.global_position + Vector3.UP * 0.5
    if first_person:
        global_position = pivot
        return
    var desired := pivot + global_transform.basis.z * distance
    var space := get_world_3d().direct_space_state
    var rq := PhysicsRayQueryParameters3D.create(pivot, desired)
    if target is CollisionObject3D:
        rq.exclude = [(target as CollisionObject3D).get_rid()]
    var hit := space.intersect_ray(rq)
    if not hit.is_empty():
        var dir := (desired - pivot).normalized()
        desired = pivot + dir * maxf(0.6, pivot.distance_to(hit["position"]) - 0.2)
    if not _initialized:
        _smooth = desired
        _initialized = true
    _smooth = _smooth.lerp(desired, 1.0 - exp(-14.0 * delta))
    global_position = _smooth
