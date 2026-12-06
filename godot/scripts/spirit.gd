extends CharacterBody3D

# Free-flight spirit: glowing energy body, particles, light; slides along surfaces (floating CharacterBody3D).
const Fx = preload("res://scripts/fx.gd")
const Pal = preload("res://scripts/pal.gd")
const TouchState = preload("res://scripts/touch_state.gd")

var cam: Camera3D
var bounds := AABB(Vector3(-200, -5, -200), Vector3(400, 200, 400))
var safe_point := Vector3.ZERO
var cruise := 10.0
var fast := 32.0
var slow_speed := 3.5
var accel := 18.0
var radius := 0.6
var frozen := false
var clamped := false

var _halo: MeshInstance3D
var _visuals: Array = []
var _particles: CPUParticles3D


func setup(reduce_effects: bool) -> void:
    motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
    var cs := CollisionShape3D.new()
    var shape := SphereShape3D.new()
    shape.radius = radius
    cs.shape = shape
    add_child(cs)

    var e := Pal.ENERGY
    _visuals.append(Fx.sphere(self, Vector3.ZERO, 0.5, Fx.additive(Color(e.r, e.g, e.b, 0.28)), "Aura", false, Vector3(0.9, 1.5, 0.9)))
    _visuals.append(Fx.sphere(self, Vector3(0, 0.1, 0), 0.19, Fx.additive(Color(0.9, 1.0, 1.0, 0.9)), "Core", false))
    _visuals.append(Fx.sphere(self, Vector3(0, 0.62, 0), 0.17, Fx.additive(Color(e.r, e.g, e.b, 0.45)), "Head", false))

    var halo_mat := Fx.additive(Color(e.r, e.g, e.b, 0.22))
    halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    _halo = Fx.quad(self, Vector3.ZERO, Vector2(4, 4), halo_mat, "Halo")
    _visuals.append(_halo)

    _particles = CPUParticles3D.new()
    _particles.name = "Particles"
    _particles.amount = 14 if reduce_effects else 50
    _particles.lifetime = 1.3
    _particles.local_coords = false
    _particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
    _particles.emission_sphere_radius = 0.55
    _particles.direction = Vector3.UP
    _particles.spread = 180.0
    _particles.initial_velocity_min = 0.1
    _particles.initial_velocity_max = 0.4
    _particles.gravity = Vector3.ZERO
    var pm := Fx.additive(Color(1, 1, 1, 1))
    pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
    pm.vertex_color_use_as_albedo = true
    pm.particles_anim_h_frames = 1
    pm.particles_anim_v_frames = 1
    pm.particles_anim_loop = false
    var q := QuadMesh.new()
    q.size = Vector2(0.3, 0.3)
    q.material = pm
    _particles.mesh = q
    var g := Gradient.new()
    g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
    g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.9), Color(e.r, e.g, e.b, 0)])
    _particles.color_ramp = g
    add_child(_particles)
    _visuals.append(_particles)

    var lamp := OmniLight3D.new()
    lamp.light_color = e
    lamp.omni_range = 6.0 if reduce_effects else 14.0
    lamp.light_energy = 0.8 if reduce_effects else 1.8
    add_child(lamp)


func set_visible_visuals(v: bool) -> void:
    for n in _visuals:
        if n is Node3D:
            n.visible = v


func _process(_delta: float) -> void:
    var s := 1.0 + 0.05 * sin(Time.get_ticks_msec() / 1000.0 * 3.0)
    if _halo != null:
        _halo.scale = Vector3.ONE * s


func _physics_process(delta: float) -> void:
    var dt := minf(delta, 0.05)
    var wish := Vector3.ZERO
    if not frozen and cam != null:
        var b := cam.global_transform.basis
        wish = (-b.z) * TouchState.move.y + b.x * TouchState.move.x + Vector3.UP * TouchState.vertical
        if wish.length_squared() > 1.0:
            wish = wish.normalized()
    var spd := fast if TouchState.boost else (slow_speed if TouchState.slow else cruise)
    var target := wish * spd
    var a := (accel if target.length_squared() > velocity.length_squared() else accel * 1.6) * dt
    velocity = velocity.move_toward(target, a)
    move_and_slide()

    # ground guard against tunnelling through the terrain mesh
    var p := global_position
    var space := get_world_3d().direct_space_state
    var rq := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 400.0, p + Vector3.DOWN * 400.0)
    rq.exclude = [get_rid()]
    var hit := space.intersect_ray(rq)
    if not hit.is_empty():
        var min_y: float = hit["position"].y + radius + 0.25
        if p.y < min_y:
            p.y = min_y
    var c := Vector3(clampf(p.x, bounds.position.x, bounds.end.x), clampf(p.y, bounds.position.y, bounds.end.y), clampf(p.z, bounds.position.z, bounds.end.z))
    clamped = (c - p).length_squared() > 0.0001
    p = c
    if is_nan(p.x + p.y + p.z):
        p = safe_point
    global_position = p

    var flat := Vector3(velocity.x, 0.0, velocity.z)
    if flat.length_squared() > 0.5:
        rotation.y = lerp_angle(rotation.y, atan2(-flat.x, -flat.z), 4.0 * dt)


func reset_to(pos: Vector3) -> void:
    global_position = pos
    velocity = Vector3.ZERO
