extends Node3D

# Rotates its node around Z (portal discs).
var speed := 20.0   # degrees per second


func _process(delta: float) -> void:
    rotate_z(deg_to_rad(speed) * delta)
