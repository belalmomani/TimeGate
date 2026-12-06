extends RefCounted

# Procedural Jerash (Gerasa) prototype: Hadrian's Arch, Oval Plaza, colonnaded Cardo, Temple of Artemis.
# ARTISTIC RECONSTRUCTION from primitives; proportions are approximate, not survey data.
const Fx = preload("res://scripts/fx.gd")

const SX := 240.0
const SZ := 440.0
const N := 96

static var _n1: FastNoiseLite
static var _n2: FastNoiseLite


static func height(x: float, z: float) -> float:
    if _n1 == null:
        _n1 = FastNoiseLite.new()
        _n1.noise_type = FastNoiseLite.TYPE_PERLIN
        _n1.seed = 21
        _n1.frequency = 1.0
        _n2 = FastNoiseLite.new()
        _n2.noise_type = FastNoiseLite.TYPE_PERLIN
        _n2.seed = 22
        _n2.frequency = 1.0
    var flat := smoothstep(0.0, 1.0, (absf(x) - 40.0) / 60.0)
    return 0.1 + (0.5 + 0.5 * _n1.get_noise_2d(x * 0.03 + 4.0, z * 0.03 + 9.0)) * 6.0 * flat + (0.5 + 0.5 * _n2.get_noise_2d(x * 0.2, z * 0.2)) * 0.2


static func build(site: Dictionary) -> Dictionary:
    var root := Node3D.new()
    root.name = "World_Jerash"
    var env := Fx.make_environment(Color(0.38, 0.58, 0.88), Color(0.8, 0.78, 0.72), Color(0.35, 0.3, 0.25), Color(0.8, 0.78, 0.72), 0.0025)
    var we := WorldEnvironment.new()
    we.environment = env
    root.add_child(we)
    var sun := DirectionalLight3D.new()
    sun.light_color = Color(1.0, 0.95, 0.85)
    sun.light_energy = 1.2
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 160.0
    sun.rotation_degrees = Vector3(-50.0, 150.0, 0.0)
    root.add_child(sun)

    var lime := Fx.lit(Color.WHITE, Fx.sandstone_texture(Color(0.78, 0.72, 0.58), Color(0.93, 0.88, 0.76), 31), 0.9)
    var paving := Fx.lit(Color.WHITE, Fx.sandstone_texture(Color(0.45, 0.42, 0.38), Color(0.65, 0.6, 0.52), 41), 0.9)
    var ground := Fx.lit(Color.WHITE, Fx.sandstone_texture(Color(0.55, 0.5, 0.32), Color(0.72, 0.66, 0.45), 51), 0.95, true)

    var row := N + 1
    var heights := PackedFloat32Array()
    heights.resize(row * row)
    for zi in row:
        for xi in row:
            heights[zi * row + xi] = height((float(xi) / N - 0.5) * SX, (float(zi) / N - 0.5) * SZ)
    var dx := SX / N
    var dz := SZ / N
    var verts := PackedVector3Array()
    var norms := PackedVector3Array()
    var uvs := PackedVector2Array()
    verts.resize(row * row)
    norms.resize(row * row)
    uvs.resize(row * row)
    for zi in row:
        for xi in row:
            var k := zi * row + xi
            var x := (float(xi) / N - 0.5) * SX
            var z := (float(zi) / N - 0.5) * SZ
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
    terrain.material_override = ground
    root.add_child(terrain)
    terrain.create_trimesh_collision()

    # Hadrian's Arch (z = -150): three passages approximated by pillars + lintels
    for px in [-18.0, -12.0, -5.5, 5.5, 12.0, 18.0]:
        var ph := 16.0 if absf(px) < 8.0 else 11.0
        Fx.box(root, Vector3(px, ph / 2.0, -150), Vector3(3.2, ph, 3.4), lime, "ArchPillar")
    Fx.box(root, Vector3(0, 17.2, -150), Vector3(14.5, 3.0, 3.4), lime, "ArchLintel")
    Fx.box(root, Vector3(-15, 11.8, -150), Vector3(12, 1.8, 3.4), lime, "ArchLintelL")
    Fx.box(root, Vector3(15, 11.8, -150), Vector3(12, 1.8, 3.4), lime, "ArchLintelR")

    # Oval Plaza (centre z = -85): paved ellipse ringed by columns
    var ca := 22.0
    var cb := 34.0
    var cz := -85.0
    var oval := Fx.cylinder(root, Vector3(0, 0.15, cz), 1.0, 0.1, paving, "OvalPaving", false)
    oval.scale = Vector3(ca, 1.0, cb)
    for i in 40:
        var an := float(i) / 40.0 * TAU
        _column(root, lime, Vector3(cos(an) * (ca + 1.5), 0, cz + sin(an) * (cb + 1.5)), 7.0)

    # Cardo: paved street z = -45 .. 150 with two rows of columns
    Fx.box(root, Vector3(0, 0.15, 52.5), Vector3(12, 0.2, 195), paving, "Cardo", false)
    var zz := -45.0
    while zz <= 150.0:
        _column(root, lime, Vector3(-7, 0, zz), 8.0)
        _column(root, lime, Vector3(7, 0, zz), 8.0)
        zz += 8.0

    # Temple of Artemis (z ~ 190): podium, 6 front columns, cella, entablature
    Fx.box(root, Vector3(0, 1.25, 190), Vector3(30, 2.5, 36), lime, "TemplePodium")
    for i in 6:
        _column(root, lime, Vector3(-12.0 + i * 4.8, 2.5, 174), 13.0, 0.9)
    Fx.box(root, Vector3(0, 8.5, 194), Vector3(16, 12, 24), lime, "TempleCella")
    Fx.box(root, Vector3(0, 16.2, 175), Vector3(26, 1.6, 4), lime, "TempleEntablature")

    var wind := AudioStreamPlayer.new()
    wind.stream = Fx.make_wind()
    wind.volume_db = -14.0
    wind.autoplay = true
    root.add_child(wind)

    var res := {"root": root, "pois": [], "npcs": []}
    res["spawn"] = Vector3(0, height(0.0, -200.0) + 7.0, -200)
    res["spawn_yaw"] = PI
    res["bounds"] = AABB(Vector3(-(SX - 4.0) / 2.0, -5.0, -(SZ - 4.0) / 2.0), Vector3(SX - 4.0, 100.0, SZ - 4.0))
    for p in site.get("pois", []):
        res["pois"].append({"def": p, "pos": Vector3(float(p["x"]), float(p["y"]), float(p["z"]))})
    return res


static func _column(parent: Node3D, m: Material, base_pos: Vector3, h: float, radius: float = 0.55) -> void:
    Fx.cylinder(parent, base_pos + Vector3.UP * (h / 2.0), radius, h, m, "Column")
    Fx.box(parent, base_pos + Vector3.UP * (h + 0.3), Vector3(radius * 2.8, 0.6, radius * 2.8), m, "Capital")
