extends RefCounted

# Written by the HUD (touch zones), read by the spirit and the camera.
static var move := Vector2.ZERO        # x: strafe, y: forward/back
static var vertical := 0.0             # -1 down .. +1 up
static var look_delta := Vector2.ZERO  # accumulated drag in viewport units
static var boost := false
static var slow := false


static func consume_look() -> Vector2:
    var l := look_delta
    look_delta = Vector2.ZERO
    return l


static func reset() -> void:
    move = Vector2.ZERO
    vertical = 0.0
    look_delta = Vector2.ZERO
    boost = false
    slow = false
