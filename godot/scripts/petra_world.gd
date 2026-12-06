extends RefCounted

# Procedural Petra prototype (Siq corridor + Treasury plaza). ARTISTIC RECONSTRUCTION from primitives.
# Replace with licensed scanned/modelled assets as they are acquired (see docs/ASSETS.md).
const Fx = preload("res://scripts/fx.gd")
const NpcBuilder = preload("res://scripts/npc_builder.gd")

const SIZE_X := 200.0
const SIZE_Z := 400.0
const N := 128

static var _n_big: FastNoiseLite
static var _n_small: FastNoiseLite
static var _n_floor: FastNoiseLite


static func _make_noise(seed_value: int) -> FastNoiseLite:
    var n := FastNoiseLite.new()
    n.noise_type = FastNoiseLite.TYPE_PERLIN
    n.seed = seed_value
    n.frequency = 1.0
    return n


static func _plaza(z: float) -> float:
    return smoothstep(0.0, 1.0, (z - 95.0) / 30.0)


static func _center_x(z: float) -> float:
    return sin(z * 0.025) * 18.0 * (1.0 - _plaza(z))


static func height(x: float, z: float) -> float:
    if _n_big == null:
        _n_big = _make_noise(11)
        _n_small = _make_noise(12)
        _n_floor = _make_noise(13)
    var plaza := _plaza(z)
    var d := absf(x - _center_x(z))
    var hw := lerpf(5.5, 48.0, plaza)
    var wall := smoothstep(0.0, 1.0, (d - hw) / 14.0)
    var n := (0.5 + 0.5 * _n_big.get_noise_2d(x * 0.045 + 10.0, z * 0.045 + 3.0)) * 10.0 + (0.5 + 0.5 * _n_small.get_noise_2d(x * 0.2, z * 0.2)) * 1.5
    var cliff := wall * (55.0 + n * 2.0)
    var far_wall := smoothstep(0.0, 1.0, (z - 150.0) / 16.0) * 75.0
    var near_wall := smoothstep(0.0, 1.0, (-182.0 - z) / 14.0) * 60.0
    var floor_h := (0.5 + 0.5 * _n_floor.get_noise_2d(x * 0.1, z * 0.1)) * 0.8
    return floor_h + cliff + far_wall + near_wall


static func build(site: Dictionary) -> Dictionary:
    var root := Node3D.new()
    root.name = "World_Petra"

    var env := Fx.make_environment(Color(0.35, 0.55, 0.85), Color(0.78, 0.7, 0.62), Color(0.3, 0.22, 0.18), Color(0.78, 0.7, 0.62), 0.0035)
    var we := WorldEnvironment.new()
    we.environment = env
    root.add_child(we)
    var sun := DirectionalLight3D.new()
    sun.light_color = Color(1.0, 0.93, 0.8)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 160.0
    sun.rotation_degrees = Vector3(-48.0, 155.0, 0.0)
    root.add_child(sun)

    # terrain
    var sand := Fx.sandstone_texture(Color(0.78, 0.45, 0.30), Color(0.93, 0.68, 0.5), 7)
    var mat := Fx.lit(Color.WHITE, sand, 0.95, true)
    var row := N + 1
    var heights := PackedFloat32Array()
    heights.resize(row * row)
    for zi in row:
        for xi in row:
            var x := (float(xi) / N - 0.5) * SIZE_X
            var z := (float(zi) / N - 0.5) * SIZE_Z
            heights[zi * row + xi] = height(x, z)
    var dx := SIZE_X / N
    var dz := SIZE_Z / N
    var verts := PackedVector3Array()
    var norms := PackedVector3Array()
    var uvs := PackedVector2Array()
    verts.resize(row * row)
    norms.resize(row * row)
    uvs.resize(row * row)
    for zi in row:
        for xi in row:
            var k := zi * row + xi
            var x := (float(xi) / N - 0.5) * SIZE_X
            var z := (float(zi) / N - 0.5) * SIZE_Z
            verts[k] = Vector3(x, heights[k], z)
            uvs[k] = Vector2(x / 14.0, z / 14.0)
            var hl := heights[zi * row + maxi(xi - 1, 0)]
            var hr := heights[zi * row + mini(xi + 1, N)]
            var hd := heights[maxi(zi - 1, 0) * row + xi]
            var hu := heights[mini(zi + 1, N) * row + xi]
            norms[k] = Vector3((hl - hr) / (2.0 * dx), 1.0, (hd - hu) / (2.0 * dz)).normalized()
    var idx := PackedInt32Array()
    idx.resize(N * N * 6)
    var t := 0
    for zi in N:
        for xi in N:
            var a := zi * row + xi
            var b := a + 1
            var c := a + row
            var d := c + 1
            idx[t] = a
            idx[t + 1] = b
            idx[t + 2] = d
            idx[t + 3] = a
            idx[t + 4] = d
            idx[t + 5] = c
            t += 6
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = verts
    arrays[Mesh.ARRAY_NORMAL] = norms
    arrays[Mesh.ARRAY_TEX_UV] = uvs
    arrays[Mesh.ARRAY_INDEX] = idx
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    var terrain := MeshInstance3D.new()
    terrain.name = "Terrain"
    terrain.mesh = mesh
    terrain.material_override = mat
    root.add_child(terrain)
    terrain.create_trimesh_collision()

    # rocks along the Siq walls (low count, deterministic)
    var rng := RandomNumberGenerator.new()
    rng.seed = 1985
    var rock_mat := Fx.lit(Color.WHITE, Fx.sandstone_texture(Color(0.6, 0.36, 0.26), Color(0.82, 0.56, 0.4), 3), 0.95)
    for i in 60:
        var rz := lerpf(-170.0, 120.0, rng.randf())
        var side := -1.0 if rng.randf() < 0.5 else 1.0
        var rx := _center_x(rz) + side * (4.2 + rng.randf() * 1.2)
        var s := 0.8 + rng.randf() * 1.8
        var rock := Fx.sphere(root, Vector3(rx, height(rx, rz) + s * 0.3, rz), s, rock_mat, "Rock", true)
        rock.rotation_degrees.y = rng.randf() * 360.0

    _build_treasury(root, height(0.0, 147.0))

    var wind := AudioStreamPlayer.new()
    wind.stream = Fx.make_wind()
    wind.volume_db = -10.0
    wind.autoplay = true
    root.add_child(wind)

    var res := {"root": root, "pois": [], "npcs": []}
    var sz := -168.0
    res["spawn"] = Vector3(_center_x(sz), height(_center_x(sz), sz) + 6.0, sz)
    res["spawn_yaw"] = PI    # looking toward +Z (Godot cameras look along -Z)
    res["bounds"] = AABB(Vector3(-(SIZE_X - 4.0) / 2.0, -5.0, -(SIZE_Z - 4.0) / 2.0), Vector3(SIZE_X - 4.0, 120.0, SIZE_Z - 4.0))
    for p in site.get("pois", []):
        res["pois"].append({"def": p, "pos": Vector3(float(p["x"]), float(p["y"]), float(p["z"]))})
    for ch in site.get("characters", []):
        var node := NpcBuilder.build(ch, Vector3(float(ch["x"]), height(float(ch["x"]), float(ch["z"])), float(ch["z"])), root)
        res["npcs"].append({"def": ch, "node": node})
    return res


static func _build_treasury(parent: Node3D, base_y: float) -> void:
    var g := Node3D.new()
    g.name = "Treasury_AlKhazneh_Placeholder"
    g.position = Vector3(0, base_y, 148)
    parent.add_child(g)
    var m := Fx.lit(Color.WHITE, Fx.sandstone_texture(Color(0.85, 0.52, 0.4), Color(0.95, 0.72, 0.58), 21), 0.9)
    var dark := Fx.lit(Color(0.08, 0.06, 0.05), null, 1.0)
    Fx.box(g, Vector3(0, 19.5, 3.5), Vector3(25, 39, 7), m, "Facade")
    for i in range(-3, 3):   # lower portico (6 columns)
        var x := (i + 0.5) * 3.6
        Fx.cylinder(g, Vector3(x, 6.5, -0.6), 0.9, 13.0, m, "Column")
        Fx.box(g, Vector3(x, 13.2, -0.6), Vector3(2.5, 0.9, 2.5), m, "Capital")
    Fx.box(g, Vector3(0, 15, -0.2), Vector3(23, 2.6, 3.4), m, "Entablature")
    Fx.box(g, Vector3(0, 3.6, -0.05), Vector3(3.4, 7.2, 0.5), dark, "Doorway", false)
    Fx.cylinder(g, Vector3(0, 24, 0.6), 4.0, 11.0, m, "Tholos")
    Fx.sphere(g, Vector3(0, 29.8, 0.6), 4.1, m, "TholosRoof", false, Vector3(1.0, 0.88, 1.0))
    Fx.sphere(g, Vector3(0, 32.5, 0.6), 0.6, m, "Urn", false, Vector3(1.0, 1.3, 1.0))
    var pl := Fx.box(g, Vector3(-7.8, 21.5, 0.2), Vector3(10.5, 1.4, 3), m, "HalfPedimentL")
    pl.rotation_degrees.z = 13.0
    var pr := Fx.box(g, Vector3(7.8, 21.5, 0.2), Vector3(10.5, 1.4, 3), m, "HalfPedimentR")
    pr.rotation_degrees.z = -13.0
    for ux in [-9.5, -6.0, 6.0, 9.5]:
        Fx.cylinder(g, Vector3(ux, 19.0, 0.0), 0.65, 6.4, m, "UpperColumn")
