extends Node3D

# Time dice: custom cube mesh with a pip atlas; roll() animates and settles on a chosen face toward the camera.
const NORMALS := [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0)]
const PIPS := [1, 6, 2, 5, 3, 4]

var rolling := false


func _ready() -> void:
    var mi := MeshInstance3D.new()
    mi.mesh = _build_mesh()
    var m := StandardMaterial3D.new()
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    m.cull_mode = BaseMaterial3D.CULL_DISABLED
    m.albedo_texture = _build_texture()
    mi.material_override = m
    add_child(mi)


static func _build_mesh() -> ArrayMesh:
    var verts := PackedVector3Array()
    var uvs := PackedVector2Array()
    var idx := PackedInt32Array()
    for f in 6:
        var n: Vector3 = NORMALS[f]
        var u := Vector3(0, 0, 1) if f >= 4 else Vector3(0, 1, 0)
        var r := n.cross(u)
        var c := n * 0.5
        var b := f * 4
        verts.append(c - r * 0.5 - u * 0.5)
        verts.append(c - r * 0.5 + u * 0.5)
        verts.append(c + r * 0.5 + u * 0.5)
        verts.append(c + r * 0.5 - u * 0.5)
        var col := f % 3
        var row := f / 3
        var u0 := col / 3.0
        var u1 := (col + 1) / 3.0
        var v0 := row / 2.0
        var v1 := (row + 1) / 2.0
        uvs.append(Vector2(u0, v1))
        uvs.append(Vector2(u0, v0))
        uvs.append(Vector2(u1, v0))
        uvs.append(Vector2(u1, v1))
        idx.append_array(PackedInt32Array([b, b + 1, b + 2, b, b + 2, b + 3]))
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = verts
    arrays[Mesh.ARRAY_TEX_UV] = uvs
    arrays[Mesh.ARRAY_INDEX] = idx
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    return mesh


static func _pip_positions(n: int) -> Array:
    var a := 0.27
    var b := 0.5
    var c := 0.73
    match n:
        1:
            return [Vector2(b, b)]
        2:
            return [Vector2(a, a), Vector2(c, c)]
        3:
            return [Vector2(a, a), Vector2(b, b), Vector2(c, c)]
        4:
            return [Vector2(a, a), Vector2(c, a), Vector2(a, c), Vector2(c, c)]
        5:
            return [Vector2(a, a), Vector2(c, a), Vector2(b, b), Vector2(a, c), Vector2(c, c)]
    return [Vector2(a, a), Vector2(c, a), Vector2(a, b), Vector2(c, b), Vector2(a, c), Vector2(c, c)]


static func _build_texture() -> ImageTexture:
    var cell := 128
    var img := Image.create(cell * 3, cell * 2, false, Image.FORMAT_RGBA8)
    img.fill(Color(0.93, 0.86, 0.68))
    var ink := Color(0.05, 0.12, 0.2)
    for f in 6:
        var cx0 := (f % 3) * cell
        var cy0 := (f / 3) * cell
        for p in _pip_positions(PIPS[f]):
            var px := cx0 + int(p.x * cell)
            var py := cy0 + int(p.y * cell)
            for y in range(-13, 14):
                for x in range(-13, 14):
                    if x * x + y * y <= 169:
                        img.set_pixel(px + x, py + y, ink)
    return ImageTexture.create_from_image(img)


# Spins, then settles with face `face_index` toward the camera (+Z). Awaitable.
func roll(face_index: int) -> void:
    rolling = true
    var axis := Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized()
    if axis.length_squared() < 0.1:
        axis = Vector3.UP
    var base_pos := position
    var t := 0.0
    var dur := 2.2
    while t < dur:
        var dt := get_process_delta_time()
        t += dt
        var k := 1.0 - t / dur
        rotate(axis, deg_to_rad(720.0) * k * dt)
        position = base_pos + Vector3.UP * absf(sin(t * 6.0)) * 0.8 * k
        await get_tree().process_frame
    var start := quaternion
    var end := Quaternion(NORMALS[face_index], Vector3(0, 0, 1))
    var s := 0.0
    while s < 1.0:
        s += get_process_delta_time() * 3.0
        quaternion = start.slerp(end, minf(s, 1.0))
        position = base_pos
        await get_tree().process_frame
    quaternion = end
    position = base_pos
    rolling = false
