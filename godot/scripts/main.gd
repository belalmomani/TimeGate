extends Node

# TimeGate app controller: gate room <-> flying in a historical world. Everything else lives in ui.gd / hud.gd.
const Pal = preload("res://scripts/pal.gd")
const TouchState = preload("res://scripts/touch_state.gd")
const GateRoom = preload("res://scripts/gate_room.gd")
const WorldFactory = preload("res://scripts/world_factory.gd")
const SpiritScript = preload("res://scripts/spirit.gd")
const FlightCameraScript = preload("res://scripts/flight_camera.gd")
const UiScript = preload("res://scripts/ui.gd")
const Quests = preload("res://scripts/quests.gd")
const AdPolicy = preload("res://scripts/ad_policy.gd")

enum State { GATE, FLYING }

var state: State = State.GATE
var ui
var cam
var gate_room: Node3D
var dice
var world: Dictionary = {}
var spirit
var cur_site: Dictionary = {}
var near_poi = null
var near_npc = null
var busy := false


func _ready() -> void:
    SaveStore.load_save()
    Loc.lang = str(SaveStore.data.get("language", "ar"))
    DisplayServer.screen_set_keep_on(true)
    cam = FlightCameraScript.new()
    cam.name = "Camera"
    cam.far = 1500.0
    cam.fov = 62.0
    add_child(cam)
    ui = UiScript.new()
    ui.name = "UI"
    add_child(ui)
    ui.setup(self)
    apply_settings()
    _show_gate()


func apply_settings() -> void:
    var d: Dictionary = SaveStore.data
    Engine.max_fps = 30 if int(d["quality"]) == 0 else 60
    AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(d["volume"]), 0.0001)))
    get_viewport().scaling_3d_scale = 0.75 if int(d["quality"]) == 0 else 1.0
    if cam != null:
        cam.sensitivity = float(d["sensitivity"])
        cam.invert_y = bool(d["invertY"])
    _apply_world_quality()
    SaveStore.save()


func _apply_world_quality() -> void:
    if world.is_empty():
        return
    var shadows: bool = int(SaveStore.data["quality"]) > 0
    for n in world["root"].get_children():
        if n is DirectionalLight3D:
            (n as DirectionalLight3D).shadow_enabled = shadows


func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_GO_BACK_REQUEST:
        if state == State.FLYING and not busy:
            if ui.popup_open():
                return
            return_to_gate()
        elif state == State.GATE and not busy:
            get_tree().quit()
    elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
        SaveStore.save()


# ---------------------------------------------------------------- gate
func _show_gate() -> void:
    state = State.GATE
    near_poi = null
    near_npc = null
    if not world.is_empty():
        world["root"].queue_free()
        world = {}
    if spirit != null and is_instance_valid(spirit):
        spirit.queue_free()
    spirit = null
    cam.target = null
    if gate_room != null and is_instance_valid(gate_room):
        gate_room.queue_free()
    var g: Dictionary = GateRoom.build()
    gate_room = g["root"]
    dice = g["dice"]
    add_child(gate_room)
    cam.make_current()
    cam.look_at_from_position(Vector3(0, 3, 12), Vector3(0, 4.5, -3))
    ui.show_home()
    ui.set_fade(0.0, Pal.ENERGY)
    if Svc.ads_enabled() and int(SaveStore.data["adsConsent"]) == 0:
        ui.show_consent(_on_consent)


func _on_consent(ok: bool) -> void:
    SaveStore.data["adsConsent"] = 1 if ok else 2
    SaveStore.save()


func _process(_delta: float) -> void:
    if state == State.GATE:
        var t := Time.get_ticks_msec() / 1000.0
        if cam != null and cam.target == null:
            cam.global_position = Vector3(sin(t * 0.25) * 1.2, 3.0 + sin(t * 0.17) * 0.3, 12.0)
        return
    if spirit == null or world.is_empty():
        return
    near_poi = null
    near_npc = null
    var best := INF
    var label_text := ""
    var sp: Vector3 = spirit.global_position
    for p in world["pois"]:
        var d := sp.distance_to(p["pos"])
        if d <= float(p["def"].get("radius", 20.0)) and d < best:
            best = d
            near_poi = p
            label_text = Loc.pick(p["def"].get("name", {}))
    for n in world["npcs"]:
        var d := sp.distance_to(n["node"].global_position)
        if d <= float(n["def"].get("radius", 10.0)) and d < best:
            best = d
            near_npc = n
            near_poi = null
            label_text = Loc.pick(n["def"].get("name", {}))
    ui.set_interact(label_text)
    ui.set_toast(Loc.t("edge") if spirit.clamped else "")
    var q = Quests.active(cur_site)
    if q != null:
        var pr: Vector2i = Quests.progress(q)
        ui.set_quest("%s: %s (%d/%d)" % [Loc.t("quest"), Loc.pick(q.get("title", {})), pr.x, pr.y])
    else:
        ui.set_quest("★ " + Loc.t("questDone"))


# ---------------------------------------------------------------- dice / travel
# Awaitable: returns {"pack":..., "site":...} or null when nothing is playable.
func roll_dice():
    if busy:
        return null
    busy = true
    var avail: Array = Registry.available_sites()
    var pick = null
    if avail.size() > 0:
        pick = avail[randi() % avail.size()]
    dice.visible = true
    await dice.roll(randi() % 6)
    await get_tree().create_timer(0.4).timeout
    if dice != null and is_instance_valid(dice):
        dice.visible = false
    busy = false
    return pick


func begin_travel(pack: Dictionary, site: Dictionary) -> void:
    if busy or not Registry.is_available(pack, site):
        return
    _travel(pack, site)


func _fade(a: float, b: float, dur: float) -> void:
    var t := 0.0
    while t < 1.0:
        t += get_process_delta_time() / dur
        ui.set_fade(lerpf(a, b, minf(t, 1.0)), Pal.ENERGY.lerp(Color.WHITE, 0.4))
        await get_tree().process_frame
    ui.set_fade(b, Pal.ENERGY)


func _travel(pack: Dictionary, site: Dictionary) -> void:
    busy = true
    await _fade(0.0, 1.0, 0.9)
    ui.hide_hud()
    if gate_room != null and is_instance_valid(gate_room):
        gate_room.queue_free()
    gate_room = null
    cur_site = site
    world = WorldFactory.build(str(site["worldBuilder"]), site)
    add_child(world["root"])
    spirit = SpiritScript.new()
    spirit.name = "Spirit"
    add_child(spirit)
    spirit.setup(bool(SaveStore.data["reduceEffects"]))
    spirit.bounds = world["bounds"]
    spirit.safe_point = world["spawn"]
    spirit.cam = cam
    spirit.global_position = world["spawn"]
    spirit.rotation.y = float(world["spawn_yaw"])
    cam.setup(spirit, float(world["spawn_yaw"]))
    cam.first_person = false
    cam.sensitivity = float(SaveStore.data["sensitivity"])
    cam.invert_y = bool(SaveStore.data["invertY"])
    _apply_world_quality()
    SaveStore.add_visit(str(pack["id"]), str(site["id"]))
    SaveStore.data["tripsSinceAd"] = int(SaveStore.data["tripsSinceAd"]) + 1
    SaveStore.save()
    state = State.FLYING
    ui.show_hud()
    await _fade(1.0, 0.0, 0.9)
    busy = false


func return_to_gate() -> void:
    if busy:
        return
    _return()


func _return() -> void:
    busy = true
    TouchState.reset()
    await _fade(0.0, 1.0, 0.7)
    ui.hide_hud()
    _show_gate()
    await _fade(1.0, 0.0, 0.7)
    busy = false
    AdPolicy.try_show(true, Time.get_ticks_msec() / 1000.0)


# ---------------------------------------------------------------- interaction
func interact_nearest() -> void:
    if spirit == null:
        return
    if near_npc != null:
        spirit.frozen = true
        TouchState.reset()
        ui.show_chat(near_npc["def"], _unfreeze)
        return
    if near_poi == null:
        return
    var poi: Dictionary = near_poi["def"]
    var completed = Quests.inspect(cur_site, poi)
    spirit.frozen = true
    TouchState.reset()
    ui.show_poi(poi, completed, _unfreeze)


func _unfreeze() -> void:
    if spirit != null and is_instance_valid(spirit):
        spirit.frozen = false


func toggle_view() -> void:
    if cam == null or spirit == null:
        return
    cam.first_person = not cam.first_person
    spirit.set_visible_visuals(not cam.first_person)


func reset_cam() -> void:
    if cam != null:
        cam.reset_view()
