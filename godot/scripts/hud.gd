extends Control

# In-flight HUD: virtual joystick, hold buttons (up/down/boost/slow), look-drag area, top bar, toast, interact button.
# Multi-touch is handled here with raw touch events so several fingers can be used at once.
const Pal = preload("res://scripts/pal.gd")
const TouchState = preload("res://scripts/touch_state.gd")

var ui                          # ui.gd instance (builds buttons / labels, tells us when a popup is open)
var _joy_base: Panel
var _joy_knob: Panel
var _holds: Array = []          # [{"panel": Panel, "role": String}]
var _blockers: Array = []       # Controls that must receive normal GUI input (buttons)
var _touches: Dictionary = {}   # finger index -> role
var _quest: Label
var _toast: Label
var _interact: Button
var _joy_radius := 100.0


func setup(ui_ref) -> void:
    ui = ui_ref
    set_anchors_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE

    _joy_base = Panel.new()
    _joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _place(_joy_base, 0.0, 1.0, 70.0, -310.0, 240.0, 240.0)
    _joy_base.add_theme_stylebox_override("panel", _circle(Color(0.1, 0.5, 0.8, 0.18), Color(0.25, 0.8, 1.0, 0.6), 120))
    add_child(_joy_base)
    _joy_knob = Panel.new()
    _joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _joy_knob.position = Vector2(70, 70)
    _joy_knob.size = Vector2(100, 100)
    _joy_knob.add_theme_stylebox_override("panel", _circle(Color(0.25, 0.8, 1.0, 0.55), Color(0, 0, 0, 0), 50))
    _joy_base.add_child(_joy_knob)

    _add_hold("▲", 1.0, 1.0, -180.0, -180.0, "up")
    _add_hold("▼", 1.0, 1.0, -180.0, -300.0, "down")
    _add_hold("»", 1.0, 1.0, -310.0, -180.0, "boost")
    _add_hold("~", 1.0, 1.0, -310.0, -300.0, "slow")

    var top := HBoxContainer.new()
    top.mouse_filter = Control.MOUSE_FILTER_IGNORE
    top.set_anchors_preset(Control.PRESET_TOP_WIDE)
    top.offset_left = 20.0
    top.offset_right = -20.0
    top.offset_top = 20.0
    top.offset_bottom = 90.0
    top.add_theme_constant_override("separation", 12)
    add_child(top)
    var b1: Button = ui.small_btn("⟲ " + Loc.t("gate"), func(): ui.app.return_to_gate())
    var b2: Button = ui.small_btn(Loc.t("camView"), func(): ui.app.toggle_view())
    var b3: Button = ui.small_btn("◎ " + Loc.t("camReset"), func(): ui.app.reset_cam())
    for b in [b1, b2, b3]:
        top.add_child(b)
        _blockers.append(b)
    _quest = ui.label("", 26, Pal.GOLD, 0.0, 0.0)
    _quest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top.add_child(_quest)

    _toast = ui.label("", 34, Color(1, 1, 0.4), 0.0, 0.0)
    _toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _toast.set_anchors_preset(Control.PRESET_TOP_WIDE)
    _toast.offset_top = 110.0
    _toast.offset_bottom = 170.0
    add_child(_toast)

    _interact = ui.btn("", func(): ui.app.interact_nearest(), true, true)
    _interact.anchor_left = 0.5
    _interact.anchor_right = 0.5
    _interact.anchor_top = 1.0
    _interact.anchor_bottom = 1.0
    _interact.offset_left = -300.0
    _interact.offset_right = 300.0
    _interact.offset_top = -150.0
    _interact.offset_bottom = -70.0
    _interact.visible = false
    add_child(_interact)
    _blockers.append(_interact)


func _circle(bg: Color, border: Color, r: int) -> StyleBoxFlat:
    var sb := StyleBoxFlat.new()
    sb.bg_color = bg
    sb.border_color = border
    sb.set_border_width_all(3)
    sb.set_corner_radius_all(r)
    return sb


# Places a control relative to an anchor corner: (ax, ay) anchor, (ox, oy) offset of top-left, size (w, h).
func _place(c: Control, ax: float, ay: float, ox: float, oy: float, w: float, h: float) -> void:
    c.anchor_left = ax
    c.anchor_right = ax
    c.anchor_top = ay
    c.anchor_bottom = ay
    c.offset_left = ox
    c.offset_top = oy
    c.offset_right = ox + w
    c.offset_bottom = oy + h


func _add_hold(text: String, ax: float, ay: float, ox: float, oy: float, role: String) -> void:
    var p := Panel.new()
    p.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _place(p, ax, ay, ox, oy, 110.0, 110.0)
    var sb := _circle(Color(0.05, 0.2, 0.35, 0.55), Pal.GOLD, 55)
    sb.set_border_width_all(2)
    p.add_theme_stylebox_override("panel", sb)
    var l: Label = ui.label(text, 48, Pal.TEXT, 0.0, 0.0)
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    l.set_anchors_preset(Control.PRESET_FULL_RECT)
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    p.add_child(l)
    add_child(p)
    _holds.append({"panel": p, "role": role})


func set_interact(label_text: String) -> void:
    if label_text == "":
        _interact.visible = false
    else:
        _interact.visible = true
        _interact.text = ui.fx(Loc.t("interact") + ": " + label_text, 30)


func set_quest(s: String) -> void:
    _quest.text = ui.fx(s, 26)


func set_toast(s: String) -> void:
    var shown: String = ui.fx(s, 34)
    if _toast.text != shown:
        _toast.text = shown


func _input(event: InputEvent) -> void:
    if not visible or ui.popup_open():
        return
    if event is InputEventScreenTouch:
        var te := event as InputEventScreenTouch
        if te.pressed:
            _on_down(te.index, te.position)
        else:
            _on_up(te.index)
    elif event is InputEventScreenDrag:
        var de := event as InputEventScreenDrag
        _on_move(de.index, de.position, de.relative)


func _over_blocker(pos: Vector2) -> bool:
    for b in _blockers:
        if is_instance_valid(b) and b.is_visible_in_tree() and b.get_global_rect().has_point(pos):
            return true
    return false


func _on_down(idx: int, pos: Vector2) -> void:
    if _touches.has(idx) or _over_blocker(pos):
        return
    for h in _holds:
        if h["panel"].get_global_rect().grow(14.0).has_point(pos):
            _touches[idx] = h["role"]
            _apply_hold(h["role"], true)
            return
    if _joy_base.get_global_rect().grow(30.0).has_point(pos) and not _touches.values().has("joy"):
        _touches[idx] = "joy"
        _update_joy(pos)
        return
    if pos.x > size.x * 0.4:
        _touches[idx] = "look"


func _on_move(idx: int, pos: Vector2, rel: Vector2) -> void:
    if not _touches.has(idx):
        return
    var role: String = _touches[idx]
    if role == "joy":
        _update_joy(pos)
    elif role == "look":
        TouchState.look_delta += rel


func _on_up(idx: int) -> void:
    if not _touches.has(idx):
        return
    var role: String = _touches[idx]
    _touches.erase(idx)
    match role:
        "joy":
            TouchState.move = Vector2.ZERO
            _joy_knob.position = Vector2(70, 70)
        "up", "down", "boost", "slow":
            _apply_hold(role, false)


func _apply_hold(role: String, down: bool) -> void:
    match role:
        "up":
            TouchState.vertical = 1.0 if down else (0.0 if TouchState.vertical > 0.0 else TouchState.vertical)
        "down":
            TouchState.vertical = -1.0 if down else (0.0 if TouchState.vertical < 0.0 else TouchState.vertical)
        "boost":
            TouchState.boost = down
        "slow":
            TouchState.slow = down


func _update_joy(pos: Vector2) -> void:
    var center := _joy_base.get_global_rect().get_center()
    var off := pos - center
    if off.length() > _joy_radius:
        off = off.normalized() * _joy_radius
    _joy_knob.position = Vector2(120, 120) + off - Vector2(50, 50)
    TouchState.move = Vector2(off.x / _joy_radius, -off.y / _joy_radius)


func release_all() -> void:
    _touches.clear()
    TouchState.reset()
