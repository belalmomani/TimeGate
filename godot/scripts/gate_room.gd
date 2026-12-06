extends RefCounted

# The time-gate room: stone ring, swirling portal, pillars, and the time dice. Camera sits at +Z looking toward -Z.
const Fx = preload("res://scripts/fx.gd")
const Pal = preload("res://scripts/pal.gd")
const Spinner = preload("res://scripts/spinner.gd")
const Dice = preload("res://scripts/dice.gd")


# Returns {"root": Node3D, "dice": Node3D}
static func build() -> Dictionary:
    var root := Node3D.new()
    root.name = "GateRoom"

    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Pal.NIGHT
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.12, 0.16, 0.24)
    env.ambient_light_energy = 1.0
    env.fog_enabled = true
    env.fog_light_color = Pal.NIGHT
    env.fog_density = 0.02
    var we := WorldEnvironment.new()
    we.environment = env
    root.add_child(we)

    var stone := Fx.lit(Color.WHITE, Fx.sandstone_texture(Color(0.16, 0.17, 0.2), Color(0.32, 0.33, 0.38), 11), 0.8)
    var gold := Fx.lit(Pal.GOLD, null, 0.35)
    Fx.box(root, Vector3(0, -0.5, 0), Vector3(60, 1, 60), stone, "Floor", false)

    var ring := Node3D.new()
    ring.name = "Ring"
    ring.position = Vector3(0, 5.2, -3)
    root.add_child(ring)
    var count := 30
    var radius := 4.6
    for i in count:
        var a := float(i) / count * TAU
        var blk := Fx.box(ring, Vector3(cos(a) * radius, sin(a) * radius, 0), Vector3(1.5, 1.35, 1.4), gold if i % 5 == 0 else stone, "Block", false)
        blk.rotation = Vector3(0, 0, a + PI / 2.0)
    Fx.box(root, Vector3(-6.4, 2.6, -3), Vector3(1.8, 5.2, 1.8), stone, "PillarL", false)
    Fx.box(root, Vector3(6.4, 2.6, -3), Vector3(1.8, 5.2, 1.8), stone, "PillarR", false)

    var swirl := Fx.swirl_texture()
    var disc1 := Fx.quad(ring, Vector3(0, 0, -0.1), Vector2(8.6, 8.6), Fx.additive(Color(0.35, 0.85, 1.0, 0.9), swirl), "Portal")
    var disc2 := Fx.quad(ring, Vector3(0, 0, -0.15), Vector2(6.4, 6.4), Fx.additive(Color(0.5, 0.9, 1.0, 0.8), swirl), "Portal2")
    _attach_spin(disc1, 25.0)
    _attach_spin(disc2, -40.0)

    var portal_light := OmniLight3D.new()
    portal_light.light_color = Pal.ENERGY
    portal_light.omni_range = 22.0
    portal_light.light_energy = 3.2
    portal_light.position = Vector3(0, 5.2, 1)
    root.add_child(portal_light)
    var dl := DirectionalLight3D.new()
    dl.light_color = Color(0.6, 0.7, 1.0)
    dl.light_energy = 0.5
    dl.rotation_degrees = Vector3(-35, 160, 0)
    root.add_child(dl)

    var dice := Dice.new()
    dice.name = "Dice"
    dice.position = Vector3(0, 1.5, 2.2)
    dice.scale = Vector3.ONE * 1.8
    dice.visible = false
    root.add_child(dice)
    return {"root": root, "dice": dice}


# Makes a MeshInstance3D spin around its local Z by driving it from a small helper node.
static func _attach_spin(node: Node3D, speed_deg: float) -> void:
    var helper := Spinner.new()
    helper.speed = speed_deg
    var parent := node.get_parent()
    var pos := node.position
    parent.remove_child(node)
    helper.position = pos
    node.position = Vector3.ZERO
    helper.add_child(node)
    parent.add_child(helper)
