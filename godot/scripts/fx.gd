extends RefCounted

# Procedural textures/materials/primitives so the prototype needs no external art files.
const Pal = preload("res://scripts/pal.gd")

static var _glow: ImageTexture
static var _swirl: ImageTexture


static func glow_texture() -> ImageTexture:
    if _glow != null:
        return _glow
    var n := 64
    var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
    for y in n:
        for x in n:
            var dx := (x + 0.5) / n * 2.0 - 1.0
            var dy := (y + 0.5) / n * 2.0 - 1.0
            var d := clampf(1.0 - sqrt(dx * dx + dy * dy), 0.0, 1.0)
            img.set_pixel(x, y, Color(1, 1, 1, d * d))
    _glow = ImageTexture.create_from_image(img)
    return _glow


static func swirl_texture() -> ImageTexture:
    if _swirl != null:
        return _swirl
    var n := 256
    var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
    for y in n:
        for x in n:
            var dx := (x + 0.5) / n * 2.0 - 1.0
            var dy := (y + 0.5) / n * 2.0 - 1.0
            var r := sqrt(dx * dx + dy * dy)
            if r > 1.0:
                img.set_pixel(x, y, Color(1, 1, 1, 0))
                continue
            var ang := atan2(dy, dx)
            var arms := 0.5 + 0.5 * sin(ang * 3.0 + r * 14.0)
            var edge := smoothstep(1.0, 0.82, r)
            var core := pow(1.0 - r, 1.5)
            var a := clampf((arms * 0.7 + core * 0.8) * edge, 0.0, 1.0)
            img.set_pixel(x, y, Color(1, 1, 1, a))
    _swirl = ImageTexture.create_from_image(img)
    return _swirl


static func sandstone_texture(a: Color, b: Color, seed_value: int) -> ImageTexture:
    var n := 256
    var strata := FastNoiseLite.new()
    strata.noise_type = FastNoiseLite.TYPE_PERLIN
    strata.seed = seed_value
    strata.frequency = 0.02
    var grain := FastNoiseLite.new()
    grain.noise_type = FastNoiseLite.TYPE_PERLIN
    grain.seed = seed_value + 7
    grain.frequency = 0.12
    var img := Image.create(n, n, true, Image.FORMAT_RGBA8)
    for y in n:
        for x in n:
            var s := 0.5 + 0.5 * strata.get_noise_2d(float(x), float(y) * 9.0)
            var g := 0.5 + 0.5 * grain.get_noise_2d(float(x), float(y))
            var t := clampf(s * 0.6 + g * 0.4, 0.0, 1.0)
            img.set_pixel(x, y, a.lerp(b, t))
    img.generate_mipmaps()
    return ImageTexture.create_from_image(img)


static func lit(color: Color, tex: Texture2D = null, rough: float = 0.9, double_sided: bool = false) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    if tex != null:
        m.albedo_texture = tex
    m.roughness = rough
    if double_sided:
        m.cull_mode = BaseMaterial3D.CULL_DISABLED
    return m


static func additive(tint: Color, tex: Texture2D = null) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
    m.cull_mode = BaseMaterial3D.CULL_DISABLED
    m.albedo_color = tint
    m.albedo_texture = tex if tex != null else glow_texture()
    return m


static func _attach(parent: Node, mesh: Mesh, shape: Shape3D, pos: Vector3, mat: Material, nm: String) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.name = nm
    mi.mesh = mesh
    mi.material_override = mat
    mi.position = pos
    parent.add_child(mi)
    if shape != null:
        var body := StaticBody3D.new()
        var cs := CollisionShape3D.new()
        cs.shape = shape
        body.add_child(cs)
        mi.add_child(body)
    return mi


static func box(parent: Node, pos: Vector3, size: Vector3, mat: Material, nm: String = "Box", collider: bool = true) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var shape: Shape3D = null
    if collider:
        var bs := BoxShape3D.new()
        bs.size = size
        shape = bs
    return _attach(parent, mesh, shape, pos, mat, nm)


static func cylinder(parent: Node, pos: Vector3, radius: float, height: float, mat: Material, nm: String = "Cylinder", collider: bool = true) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    mesh.radial_segments = 14
    mesh.rings = 1
    var shape: Shape3D = null
    if collider:
        var cs := CylinderShape3D.new()
        cs.radius = radius
        cs.height = height
        shape = cs
    return _attach(parent, mesh, shape, pos, mat, nm)


static func sphere(parent: Node, pos: Vector3, radius: float, mat: Material, nm: String = "Sphere", collider: bool = true, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    mesh.radial_segments = 20
    mesh.rings = 10
    var shape: Shape3D = null
    if collider:
        var ss := SphereShape3D.new()
        ss.radius = radius
        shape = ss
    var mi := _attach(parent, mesh, shape, pos, mat, nm)
    if scl != Vector3.ONE:
        mi.scale = scl
    return mi


static func capsule(parent: Node, pos: Vector3, radius: float, height: float, mat: Material, nm: String = "Capsule", collider: bool = true) -> MeshInstance3D:
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = height
    var shape: Shape3D = null
    if collider:
        var cs := CapsuleShape3D.new()
        cs.radius = radius
        cs.height = height
        shape = cs
    return _attach(parent, mesh, shape, pos, mat, nm)


static func quad(parent: Node, pos: Vector3, size: Vector2, mat: Material, nm: String = "Quad") -> MeshInstance3D:
    var mesh := QuadMesh.new()
    mesh.size = size
    return _attach(parent, mesh, null, pos, mat, nm)


# Sky + fog environment used by every world.
static func make_environment(sky_top: Color, sky_horizon: Color, ground: Color, fog_color: Color, fog_density: float) -> Environment:
    var env := Environment.new()
    var sky := Sky.new()
    var psm := ProceduralSkyMaterial.new()
    psm.sky_top_color = sky_top
    psm.sky_horizon_color = sky_horizon
    psm.ground_horizon_color = sky_horizon
    psm.ground_bottom_color = ground
    sky.sky_material = psm
    env.background_mode = Environment.BG_SKY
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_energy = 1.0
    env.fog_enabled = true
    env.fog_light_color = fog_color
    env.fog_density = fog_density
    return env


static func make_wind() -> AudioStreamWAV:
    var rate := 22050
    var n := rate * 6
    var bytes := PackedByteArray()
    bytes.resize(n * 2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 5
    var lp := 0.0
    var lp2 := 0.0
    for i in n:
        var w := rng.randf() * 2.0 - 1.0
        lp += 0.02 * (w - lp)
        lp2 += 0.01 * (lp - lp2)
        var mod := 0.55 + 0.45 * sin(float(i) / float(n) * TAU * 2.0)
        var fade := minf(1.0, minf(float(i), float(n - i)) / 6000.0)
        var v := clampf(lp2 * 9.0 * mod * fade, -1.0, 1.0)
        bytes.encode_s16(i * 2, int(v * 32000.0))
    var s := AudioStreamWAV.new()
    s.format = AudioStreamWAV.FORMAT_16_BITS
    s.mix_rate = rate
    s.stereo = false
    s.data = bytes
    s.loop_mode = AudioStreamWAV.LOOP_FORWARD
    s.loop_begin = 0
    s.loop_end = n
    return s
