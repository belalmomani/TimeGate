extends Node

# All menus and popups, built in code (Godot Control nodes). RTL is handled by Control.layout_direction.
const Pal = preload("res://scripts/pal.gd")
const TouchState = preload("res://scripts/touch_state.gd")
const Dialogue = preload("res://scripts/dialogue.gd")
const Hud = preload("res://scripts/hud.gd")
const Arabic = preload("res://scripts/arabic.gd")

var app                    # main.gd instance
var root: Control
var menu: Control
var hud                    # hud.gd instance (untyped: we call its own methods)
var popup: Control
var fade: ColorRect
var _theme: Theme
var _font: FontFile
var _period_year := 100
var _confirm_delete := false
var _sb_cache := {}
var _wrap_w := 740.0   # pixel width used when wrapping manually shaped Arabic text


func setup(app_ref) -> void:
    app = app_ref
    var layer := CanvasLayer.new()
    layer.layer = 10
    add_child(layer)
    _font = load("res://assets/fonts/DejaVuSans.ttf")
    _theme = Theme.new()
    _theme.default_font = _font
    _theme.default_font_size = 30
    root = Control.new()
    root.set_anchors_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.theme = _theme
    layer.add_child(root)
    fade = ColorRect.new()
    fade.set_anchors_preset(Control.PRESET_FULL_RECT)
    fade.color = Color(Pal.ENERGY.r, Pal.ENERGY.g, Pal.ENERGY.b, 0.0)
    fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(fade)
    _apply_direction()


func _apply_direction() -> void:
    root.layout_direction = Control.LAYOUT_DIRECTION_RTL if Loc.is_rtl() else Control.LAYOUT_DIRECTION_LTR


func popup_open() -> bool:
    return popup != null and is_instance_valid(popup)


# ---------------------------------------------------------------- building blocks
func _sb(bg: Color, border: Color, radius: int = 16, width: int = 2) -> StyleBoxFlat:
    var key := "%s|%s|%d|%d" % [bg, border, radius, width]
    if _sb_cache.has(key):
        return _sb_cache[key]
    var sb := StyleBoxFlat.new()
    sb.bg_color = bg
    sb.border_color = border
    sb.set_border_width_all(width)
    sb.set_corner_radius_all(radius)
    sb.content_margin_left = 24
    sb.content_margin_right = 24
    sb.content_margin_top = 14
    sb.content_margin_bottom = 14
    _sb_cache[key] = sb
    return sb


func _manual() -> bool:
    return Loc.is_rtl() and Arabic.active()


# Pre-shapes Arabic when the engine cannot (otherwise returns the text unchanged). wrap_w: 0 = single line.
func fx(text: String, size: int = 30, wrap_w: float = 0.0) -> String:
    if not _manual():
        return text
    if wrap_w > 0.0:
        return Arabic.wrapped(text, _font, size, wrap_w)
    return Arabic.line(text)


func label(text: String, size: int = 30, color: Color = Pal.TEXT, min_w: float = 160.0, wrap_w: float = -1.0) -> Label:
    var l := Label.new()
    var ww := _wrap_w if wrap_w < 0.0 else wrap_w
    if _manual():
        l.text = Arabic.wrapped(text, _font, size, ww)
        l.text_direction = Control.TEXT_DIRECTION_LTR
        l.autowrap_mode = TextServer.AUTOWRAP_OFF
    else:
        l.text = text
        l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    l.custom_minimum_size = Vector2(min_w, 0)
    l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", color)
    return l


func btn(text: String, cb: Callable, primary: bool = true, enabled: bool = true, wrap: bool = true) -> Button:
    var b := Button.new()
    if _manual():
        b.text = Arabic.line(text)
        b.text_direction = Control.TEXT_DIRECTION_LTR
    else:
        b.text = text
    b.custom_minimum_size = Vector2(0, 72)
    b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    if wrap and not _manual():
        b.set("autowrap_mode", TextServer.AUTOWRAP_WORD_SMART)
    b.add_theme_font_size_override("font_size", 30)
    b.add_theme_color_override("font_color", Pal.TEXT)
    b.add_theme_color_override("font_hover_color", Color.WHITE)
    b.add_theme_color_override("font_pressed_color", Color.WHITE)
    b.add_theme_color_override("font_disabled_color", Color(0.6, 0.65, 0.7))
    var bg := Color(0.04, 0.3, 0.52, 0.95) if primary else Color(0.08, 0.12, 0.2, 0.95)
    var border: Color = Pal.GOLD if primary else Pal.ENERGY_DEEP
    b.add_theme_stylebox_override("normal", _sb(bg, border))
    b.add_theme_stylebox_override("hover", _sb(bg.lightened(0.15), border))
    b.add_theme_stylebox_override("pressed", _sb(bg.lightened(0.3), border))
    b.add_theme_stylebox_override("focus", _sb(bg, border))
    b.add_theme_stylebox_override("disabled", _sb(Color(0.08, 0.1, 0.14, 0.7), Color(0.3, 0.3, 0.3)))
    b.disabled = not enabled
    b.pressed.connect(cb)
    return b


func small_btn(text: String, cb: Callable) -> Button:
    var b := btn(text, cb, false, true, false)
    b.custom_minimum_size = Vector2(0, 56)
    b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    b.clip_text = false
    b.add_theme_font_size_override("font_size", 26)
    return b


func _clear(node: Node) -> void:
    for c in node.get_children():
        node.remove_child(c)
        c.queue_free()


func _clear_menu() -> void:
    if menu != null and is_instance_valid(menu):
        menu.queue_free()
    menu = null


# Creates a side panel with a title, a scrolling content column, and an optional back button.
func _new_panel(title: String, back: Callable) -> VBoxContainer:
    _clear_menu()
    _apply_direction()
    _wrap_w = 740.0
    menu = Control.new()
    menu.set_anchors_preset(Control.PRESET_FULL_RECT)
    menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(menu)
    var hb := HBoxContainer.new()
    hb.set_anchors_preset(Control.PRESET_FULL_RECT)
    hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
    menu.add_child(hb)
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(820, 0)
    var psb := StyleBoxFlat.new()
    psb.bg_color = Pal.PANEL
    psb.content_margin_left = 36
    psb.content_margin_right = 36
    psb.content_margin_top = 30
    psb.content_margin_bottom = 20
    panel.add_theme_stylebox_override("panel", psb)
    hb.add_child(panel)
    var vb := VBoxContainer.new()
    vb.add_theme_constant_override("separation", 10)
    panel.add_child(vb)
    vb.add_child(label(title, 54, Pal.GOLD))
    var sc := ScrollContainer.new()
    sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
    sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    vb.add_child(sc)
    var content := VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 10)
    sc.add_child(content)
    if back.is_valid():
        vb.add_child(btn(Loc.t("back"), back, false))
    root.move_child(fade, -1)
    return content


func _year_str(y: int) -> String:
    if y < 0:
        return ("%d ق.م" % -y) if Loc.is_rtl() else ("%d BCE" % -y)
    return ("%d م" % y) if Loc.is_rtl() else ("%d CE" % y)


func _period(pack: Dictionary) -> String:
    if pack.get("periodConfidence", "") == "unknown":
        return Loc.t("periodUnknown")
    var conf := ""
    if pack.get("periodConfidence", "") == "approximate":
        conf = " (تقريبًا)" if Loc.is_rtl() else " (approx.)"
    return _year_str(int(pack.get("yearFrom", 0))) + " – " + _year_str(int(pack.get("yearTo", 0))) + conf


func _conf(c: String) -> String:
    if c == "documented":
        return Loc.t("conf_documented")
    if c == "approximate":
        return Loc.t("conf_approximate")
    return Loc.t("conf_artistic")


# ---------------------------------------------------------------- screens
func show_home() -> void:
    hide_hud()
    var p := _new_panel(Loc.t("title"), Callable())
    p.add_child(label(Loc.t("subtitle"), 30, Pal.ENERGY))
    p.add_child(btn(Loc.t("random"), random_screen))
    p.add_child(btn(Loc.t("byCountry"), func(): country_list(show_home)))
    p.add_child(btn(Loc.t("byCiv"), func(): civ_list(show_home)))
    p.add_child(btn(Loc.t("byPeriod"), period_screen))
    p.add_child(btn(Loc.t("achievements"), achievements_screen, false))
    p.add_child(btn(Loc.t("history"), history_screen, false))
    p.add_child(btn(Loc.t("favorites"), favorites_screen, false))
    p.add_child(btn(Loc.t("account"), account_screen, false))
    p.add_child(btn(Loc.t("settings"), settings_screen, false))
    p.add_child(btn(Loc.t("about"), about_screen, false))
    # Latin-only helpers: still readable if Arabic text ever renders badly.
    var tools := HFlowContainer.new()
    tools.alignment = FlowContainer.ALIGNMENT_CENTER
    tools.add_child(small_btn("Language: " + ("EN" if Loc.is_rtl() else "AR"), _toggle_language_home))
    var names := ["MANUAL", "AUTO", "ENGINE"]
    tools.add_child(small_btn("Arabic fix: " + names[clampi(int(SaveStore.data.get("arabicMode", 0)), 0, 2)], _cycle_arabic_home))
    p.add_child(tools)


func _toggle_language_home() -> void:
    Loc.lang = "en" if Loc.lang == "ar" else "ar"
    SaveStore.data["language"] = Loc.lang
    SaveStore.save()
    show_home()


func _cycle_arabic_home() -> void:
    SaveStore.data["arabicMode"] = (int(SaveStore.data.get("arabicMode", 0)) + 1) % 3
    SaveStore.save()
    show_home()


func random_screen() -> void:
    var p := _new_panel(Loc.t("random"), show_home)
    var result := VBoxContainer.new()
    result.add_theme_constant_override("separation", 10)
    p.add_child(result)
    result.add_child(btn(Loc.t("roll"), func(): _random_roll(result)))


func _random_roll(result: VBoxContainer) -> void:
    _clear(result)
    result.add_child(label(Loc.t("rolling"), 40, Pal.ENERGY))
    var r = await app.roll_dice()
    if not is_instance_valid(result):
        return
    _clear(result)
    if r == null:
        result.add_child(label(Loc.t("noPlayable")))
        return
    var pk: Dictionary = r["pack"]
    var st: Dictionary = r["site"]
    result.add_child(label(Loc.pick(st.get("name", {})), 46, Pal.GOLD))
    result.add_child(label(Loc.t("country") + ": " + Loc.pick(pk.get("country", {}))))
    result.add_child(label(Loc.t("civ") + ": " + Loc.pick(pk.get("civilization", {}))))
    result.add_child(label(Loc.t("period") + ": " + _period(pk)))
    result.add_child(btn(Loc.t("confirm"), func(): app.begin_travel(pk, st)))
    result.add_child(btn(Loc.t("reroll"), func(): _random_roll(result), false))


func _entries_of(packs: Array) -> Array:
    var out: Array = []
    for pk in packs:
        for s in pk.get("sites", []):
            out.append({"pack": pk, "site": s})
    return out


func country_list(back: Callable) -> void:
    var p := _new_panel(Loc.t("byCountry"), back)
    var groups := {}
    for pk in Registry.packs:
        var code: String = pk.get("countryCode", "")
        if not groups.has(code):
            groups[code] = []
        groups[code].append(pk)
    for code in groups.keys():
        var packs: Array = groups[code]
        var entries := _entries_of(packs)
        var cname := Loc.pick(packs[0].get("country", {}))
        p.add_child(btn("%s  (%d)" % [cname, entries.size()], func(): site_list(cname, entries, func(): country_list(back))))


func civ_list(back: Callable) -> void:
    var p := _new_panel(Loc.t("byCiv"), back)
    var groups := {}
    for pk in Registry.packs:
        var key := Loc.pick(pk.get("civilization", {}))
        if not groups.has(key):
            groups[key] = []
        groups[key].append(pk)
    for key in groups.keys():
        var packs: Array = groups[key]
        var entries := _entries_of(packs)
        p.add_child(btn("%s — %s" % [key, _period(packs[0])], func(): site_list(key, entries, func(): civ_list(back))))


func site_list(title: String, entries: Array, back: Callable) -> void:
    var p := _new_panel(title, back)
    for e in entries:
        var pk: Dictionary = e["pack"]
        var st: Dictionary = e["site"]
        var ok := Registry.is_available(pk, st)
        var text := Loc.pick(st.get("name", {})) + ("" if ok else "  [" + Loc.t("inDev") + "]")
        p.add_child(btn(text, func(): site_detail(pk, st, func(): site_list(title, entries, back)), ok))


func site_detail(pk: Dictionary, st: Dictionary, back: Callable) -> void:
    var p := _new_panel(Loc.pick(st.get("name", {})), back)
    var ok := Registry.is_available(pk, st)
    p.add_child(label(Loc.t("country") + ": " + Loc.pick(pk.get("country", {})) + "  |  " + Loc.t("civ") + ": " + Loc.pick(pk.get("civilization", {})), 26, Pal.ENERGY))
    p.add_child(label(Loc.t("period") + ": " + _period(pk), 26, Pal.ENERGY))
    var region := Loc.pick(st.get("region", {}))
    if region != "":
        p.add_child(label(Loc.t("region") + ": " + region, 26, Pal.ENERGY))
    p.add_child(label("● " + _conf(str(st.get("confidence", ""))), 26, Pal.GOLD))
    p.add_child(label(Loc.pick(st.get("summary", {})), 30))
    if ok:
        p.add_child(label(Loc.t("placeholderNote"), 24, Color(1, 1, 0.4)))
        p.add_child(label(Loc.t("bundled"), 22, Pal.ENERGY))
    else:
        p.add_child(label(Loc.t("inDev"), 28, Color(1, 1, 0.4)))
    var refs: Array = st.get("references", [])
    if refs.size() > 0:
        p.add_child(label(Loc.t("references"), 34, Pal.GOLD))
        for r in refs:
            p.add_child(label("• " + str(r.get("title", "")) + ("" if r.get("verified", false) else " " + Loc.t("unverified")), 24))
            var url: String = str(r.get("url", ""))
            p.add_child(small_btn("↗ " + url, func(): OS.shell_open(url)))
    p.add_child(btn(Loc.t("travel"), func(): app.begin_travel(pk, st), true, ok))
    var fav := SaveStore.is_favorite(str(st.get("id", "")))
    var fav_cb := func():
        SaveStore.toggle_favorite(str(st.get("id", "")))
        site_detail(pk, st, back)
    p.add_child(btn(Loc.t("unfav") if fav else Loc.t("fav"), fav_cb, false))


func period_screen() -> void:
    var p := _new_panel(Loc.t("byPeriod"), show_home)
    p.add_child(label(Loc.t("year") + ": " + _year_str(_period_year), 46, Pal.GOLD))
    var row := HFlowContainer.new()
    row.alignment = FlowContainer.ALIGNMENT_CENTER
    p.add_child(row)
    for step in [-500, -100, -10, 10, 100, 500]:
        row.add_child(small_btn(("+" if step > 0 else "") + str(step), _period_step.bind(step)))
    p.add_child(label(Loc.t("yearNote"), 22, Color(1, 1, 0.4)))
    var found := 0
    for e in Registry.all_sites():
        var pk: Dictionary = e["pack"]
        var st: Dictionary = e["site"]
        if int(pk.get("yearFrom", 0)) <= _period_year and _period_year <= int(pk.get("yearTo", 0)):
            found += 1
            var ok := Registry.is_available(pk, st)
            var text := Loc.pick(st.get("name", {})) + " — " + Loc.pick(pk.get("civilization", {})) + ("" if ok else "  [" + Loc.t("inDev") + "]")
            p.add_child(btn(text, func(): site_detail(pk, st, period_screen), ok))
    if found == 0:
        p.add_child(label(Loc.t("noSitesYear")))


func _period_step(s: int) -> void:
    _period_year = clampi(_period_year + s, -3000, 2100)
    if _period_year == 0:
        _period_year = 1 if s > 0 else -1
    period_screen()


func achievements_screen() -> void:
    var p := _new_panel(Loc.t("achievements"), show_home)
    var d: Dictionary = SaveStore.data
    var visited := func(id: String) -> bool:
        for v in d["visits"]:
            if v.get("siteId", "") == id:
                return true
        return false
    var rows := [
        [d["visits"].size() >= 1, "أول رحلة عبر البوابة", "First trip through the gate"],
        [d["visits"].size() >= 5, "خمس رحلات", "Five trips"],
        [visited.call("petra"), "زيارة البتراء", "Visited Petra"],
        [visited.call("jerash"), "زيارة جرش", "Visited Jerash"],
        [d["inspectedPois"].has("petra_khazneh"), "فحص الخزنة", "Inspected the Treasury"],
        [d["completedQuests"].has("petra_walk_siq"), "مهمة البتراء", "Petra quest"],
        [d["completedQuests"].has("jerash_walk"), "مهمة جرش", "Jerash quest"],
        [d["favorites"].size() >= 1, "أول موقع مفضّل", "First favorite"],
    ]
    for r in rows:
        p.add_child(label(("★ " if r[0] else "☆ ") + (r[1] if Loc.is_rtl() else r[2]), 30, Pal.GOLD if r[0] else Pal.TEXT))


func history_screen() -> void:
    var p := _new_panel(Loc.t("history"), show_home)
    var visits: Array = SaveStore.data["visits"]
    if visits.is_empty():
        p.add_child(label(Loc.t("noVisits")))
    var shown := 0
    for i in range(visits.size() - 1, -1, -1):
        if shown >= 50:
            break
        var v: Dictionary = visits[i]
        var site := Registry.find_site(str(v.get("siteId", "")))
        var pk := Registry.find_pack_of_site(str(v.get("siteId", "")))
        if site.is_empty():
            continue
        shown += 1
        p.add_child(btn(Loc.pick(site.get("name", {})) + "  —  " + str(v.get("utc", "")).replace("T", " "), func(): site_detail(pk, site, history_screen), false))


func favorites_screen() -> void:
    var p := _new_panel(Loc.t("favorites"), show_home)
    var favs: Array = SaveStore.data["favorites"]
    if favs.is_empty():
        p.add_child(label(Loc.t("noFavs")))
    for id in favs:
        var site := Registry.find_site(str(id))
        var pk := Registry.find_pack_of_site(str(id))
        if site.is_empty():
            continue
        p.add_child(btn(Loc.pick(site.get("name", {})), func(): site_detail(pk, site, favorites_screen), false))


func settings_screen() -> void:
    var d: Dictionary = SaveStore.data
    var p := _new_panel(Loc.t("settings"), show_home)
    p.add_child(btn(Loc.t("language"), _toggle_language))
    p.add_child(label(Loc.t("sensitivity") + ": %.2f" % float(d["sensitivity"])))
    p.add_child(_stepper(_adjust.bind("sensitivity", -0.25, 0.25, 3.0), _adjust.bind("sensitivity", 0.25, 0.25, 3.0)))
    p.add_child(label(Loc.t("volume") + ": %d%%" % int(round(float(d["volume"]) * 100.0))))
    p.add_child(_stepper(_adjust.bind("volume", -0.25, 0.0, 1.0), _adjust.bind("volume", 0.25, 0.0, 1.0)))
    p.add_child(btn(Loc.t("invertY") + ": " + ("ON" if d["invertY"] else "OFF"), _toggle.bind("invertY"), false))
    p.add_child(btn(Loc.t("reduceFx") + ": " + ("ON" if d["reduceEffects"] else "OFF"), _toggle.bind("reduceEffects"), false))
    var qa := ["منخفضة", "متوسطة", "عالية"]
    var qe := ["low", "med", "high"]
    var qi: int = clampi(int(d["quality"]), 0, 2)
    p.add_child(btn(Loc.t("quality") + ": " + (qa[qi] if Loc.is_rtl() else qe[qi]), _cycle_quality, false))
    var am := ["MANUAL", "AUTO", "ENGINE"]
    p.add_child(btn(Loc.t("arabicMode") + ": " + am[clampi(int(d.get("arabicMode", 0)), 0, 2)], _cycle_arabic, false))
    p.add_child(label(Loc.t("services"), 34, Pal.GOLD))
    for line in Svc.status_lines():
        p.add_child(label(str(line), 22))


func _toggle_language() -> void:
    Loc.lang = "en" if Loc.lang == "ar" else "ar"
    SaveStore.data["language"] = Loc.lang
    SaveStore.save()
    settings_screen()


func _adjust(key: String, delta: float, lo: float, hi: float) -> void:
    SaveStore.data[key] = clampf(float(SaveStore.data[key]) + delta, lo, hi)
    _settings_changed()


func _toggle(key: String) -> void:
    SaveStore.data[key] = not SaveStore.data[key]
    _settings_changed()


func _cycle_arabic() -> void:
    SaveStore.data["arabicMode"] = (int(SaveStore.data.get("arabicMode", 0)) + 1) % 3
    _settings_changed()


func _cycle_quality() -> void:
    SaveStore.data["quality"] = (int(SaveStore.data["quality"]) + 1) % 3
    _settings_changed()


func _stepper(minus: Callable, plus: Callable) -> HBoxContainer:
    var row := HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 12)
    row.add_child(small_btn("−", minus))
    row.add_child(small_btn("+", plus))
    return row


func _settings_changed() -> void:
    app.apply_settings()
    settings_screen()


func _field(secret: bool) -> LineEdit:
    var le := LineEdit.new()
    le.secret = secret
    le.max_length = 120
    le.custom_minimum_size = Vector2(0, 64)
    le.add_theme_font_size_override("font_size", 28)
    le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    return le


func account_screen() -> void:
    var p := _new_panel(Loc.t("account"), show_home)
    if not Svc.firebase_enabled():
        p.add_child(label(Loc.t("cloudOff"), 28))
        return
    var status := label(Svc.status_lines()[1], 24, Pal.ENERGY)
    p.add_child(status)
    if not Svc.signed_in():
        var em := _field(false)
        var pw := _field(true)
        p.add_child(label(Loc.t("email"), 24))
        p.add_child(em)
        p.add_child(label(Loc.t("password"), 24))
        p.add_child(pw)
        var sign_in_cb := func(): _auth(status, em.text.strip_edges(), pw.text, false)
        var sign_up_cb := func(): _auth(status, em.text.strip_edges(), pw.text, true)
        p.add_child(btn(Loc.t("signIn"), sign_in_cb))
        p.add_child(btn(Loc.t("signUp"), sign_up_cb, false))
    else:
        p.add_child(btn(Loc.t("syncNow"), _sync.bind(status)))
        p.add_child(btn(Loc.t("signOut"), _sign_out, false))
        p.add_child(btn(Loc.t("deleteAcc"), _delete_account.bind(status), false))


func _sync(status: Label) -> void:
    status.text = fx(Loc.t("working"))
    var err: String = await Svc.sync_progress()
    if is_instance_valid(status):
        status.text = fx(Loc.t("ok")) if err == "" else err


func _sign_out() -> void:
    Svc.sign_out()
    account_screen()


func _delete_account(status: Label) -> void:
    if not _confirm_delete:
        _confirm_delete = true
        status.text = fx(Loc.t("confirmDel"))
        return
    _confirm_delete = false
    status.text = fx(Loc.t("working"))
    var err: String = await Svc.delete_account()
    if err == "":
        account_screen()
    elif is_instance_valid(status):
        status.text = err


func _auth(status: Label, mail: String, pw: String, create: bool) -> void:
    status.text = fx(Loc.t("working"))
    var err: String = await Svc.sign_in(mail, pw, create)
    if err == "":
        account_screen()
    elif is_instance_valid(status):
        status.text = err


func about_screen() -> void:
    var p := _new_panel(Loc.t("about"), show_home)
    p.add_child(label("TimeGate v%s  (%s)" % [ProjectSettings.get_setting("application/config/version", "0.1.0"), "com.timegate.timetravel"], 26, Pal.ENERGY))
    p.add_child(label("Arabic mode: %s" % ["MANUAL", "AUTO", "ENGINE"][clampi(int(SaveStore.data.get("arabicMode", 0)), 0, 2)], 22, Pal.ENERGY))
    var ts := TextServerManager.get_primary_interface()
    var shaping := ts.has_feature(TextServer.FEATURE_SHAPING)
    var bidi := ts.has_feature(TextServer.FEATURE_BIDI_LAYOUT)
    p.add_child(label("Text server: %s | shaping: %s | bidi: %s | manual Arabic: %s" % [ts.get_name(), str(shaping), str(bidi), str(_manual())], 22, Pal.ENERGY))
    p.add_child(label("اختبار الحروف: سلام عليكم ورحمة الله", 34, Pal.GOLD))
    if Svc.supabase_enabled():
        var info := label("", 24, Pal.ENERGY)
        p.add_child(btn(Loc.t("updates"), _check_updates.bind(info), false))
        p.add_child(info)
    p.add_child(label("3D geometry: procedural (no third-party models yet).\nFont: DejaVu Sans (free license; assets/fonts/LICENSE-DejaVu.txt).\nWind audio: generated in code.\nEngine: Godot (MIT license).\nSee docs/ASSETS.md for the asset register.", 26))


func _check_updates(info: Label) -> void:
    info.text = fx(Loc.t("working"))
    var r: Dictionary = await Svc.supabase_published_packs()
    if is_instance_valid(info):
        info.text = str(r["text"])


# ---------------------------------------------------------------- HUD + popups
func hide_hud() -> void:
    if hud != null and is_instance_valid(hud):
        hud.release_all()
        hud.queue_free()
    hud = null
    if popup_open():
        popup.queue_free()
    popup = null
    TouchState.reset()


func show_hud() -> void:
    _clear_menu()
    hide_hud()
    hud = Hud.new()
    root.add_child(hud)
    hud.setup(self)
    root.move_child(fade, -1)


func set_interact(name_text: String) -> void:
    if hud != null and is_instance_valid(hud):
        hud.set_interact(name_text)


func set_quest(s: String) -> void:
    if hud != null and is_instance_valid(hud):
        hud.set_quest(s)


func set_toast(s: String) -> void:
    if hud != null and is_instance_valid(hud):
        hud.set_toast(s)


func _make_popup(width: float, dim: float) -> VBoxContainer:
    if popup_open():
        popup.queue_free()
    _wrap_w = width - 90.0
    popup = ColorRect.new()
    popup.color = Color(0, 0, 0, dim)
    popup.set_anchors_preset(Control.PRESET_FULL_RECT)
    root.add_child(popup)
    var cc := CenterContainer.new()
    cc.set_anchors_preset(Control.PRESET_FULL_RECT)
    popup.add_child(cc)
    var pc := PanelContainer.new()
    pc.custom_minimum_size = Vector2(width, 0)
    var psb := StyleBoxFlat.new()
    psb.bg_color = Pal.PANEL
    psb.border_color = Pal.GOLD
    psb.set_border_width_all(2)
    psb.set_content_margin_all(32)
    pc.add_theme_stylebox_override("panel", psb)
    cc.add_child(pc)
    var vb := VBoxContainer.new()
    vb.add_theme_constant_override("separation", 10)
    pc.add_child(vb)
    root.move_child(fade, -1)
    return vb


func show_poi(poi: Dictionary, completed, on_close: Callable) -> void:
    var vb := _make_popup(1100.0, 0.6)
    vb.add_child(label(Loc.pick(poi.get("name", {})), 52, Pal.GOLD))
    vb.add_child(label("● " + _conf(str(poi.get("confidence", ""))), 26, Pal.ENERGY))
    vb.add_child(label(Loc.pick(poi.get("summary", {})), 32))
    if completed != null:
        vb.add_child(label("★ " + Loc.t("questDone") + ": " + Loc.pick(completed.get("title", {})), 34, Pal.GOLD))
    vb.add_child(btn(Loc.t("close"), _close_popup.bind(on_close)))


func _close_popup(on_close: Callable) -> void:
    if popup_open():
        popup.queue_free()
    popup = null
    on_close.call()


func show_chat(character: Dictionary, on_close: Callable) -> void:
    var vb := _make_popup(1200.0, 0.6)
    var cname := Loc.pick(character.get("name", {}))
    vb.add_child(label(cname, 44, Pal.GOLD))
    vb.add_child(label(Loc.pick(character.get("role", {})) + " — " + Loc.t("fictional"), 24, Pal.ENERGY))
    vb.add_child(label(Loc.t("chatNote"), 20, Color(1, 1, 0.4)))
    var sc := ScrollContainer.new()
    sc.custom_minimum_size = Vector2(0, 360)
    sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    vb.add_child(sc)
    var lines_box := VBoxContainer.new()
    lines_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    lines_box.add_theme_constant_override("separation", 8)
    sc.add_child(lines_box)
    var add_line := func(who: String, text: String, col: Color) -> Label:
        var l := label(who + ": " + text, 28, col)
        lines_box.add_child(l)
        sc.call_deferred("set_v_scroll", 100000)
        return l
    add_line.call(cname, Loc.pick(character.get("greeting", {})), Pal.GOLD)
    var ask := func(q: String) -> void:
        if q.strip_edges() == "":
            return
        add_line.call(Loc.t("you"), q, Pal.TEXT)
        var a: Dictionary = Dialogue.answer(character, q)
        if a["topic"] != null:
            add_line.call(cname, str(a["text"]) + "  [" + _conf(str(a["topic"].get("confidence", ""))) + "]", Pal.GOLD)
            return
        if not Svc.ai_enabled():
            add_line.call(cname, str(a["text"]), Pal.GOLD)
            return
        var wait: Label = add_line.call(cname, Loc.t("thinking"), Pal.GOLD)
        var r: Dictionary = await Svc.ai_ask(str(character.get("id", "")), q)
        if is_instance_valid(wait):
            wait.queue_free()
        add_line.call(cname, (str(r["text"]) + "  [" + Loc.t("aiTag") + "]") if r["ok"] else Loc.t("offlineAi"), Pal.GOLD)
    var chips := HFlowContainer.new()
    vb.add_child(chips)
    for tp in character.get("topics", []):
        var tq := Loc.pick(tp.get("question", {}))
        var chip := small_btn(tq, func(): ask.call(tq))
        chips.add_child(chip)
    var row := HBoxContainer.new()
    vb.add_child(row)
    var le := _field(false)
    le.placeholder_text = Loc.t("typeHere")
    row.add_child(le)
    var send_cb := func():
        var q := le.text
        le.text = ""
        ask.call(q)
    row.add_child(small_btn(Loc.t("send"), send_cb))
    vb.add_child(btn(Loc.t("close"), _close_popup.bind(on_close)))


func show_consent(result: Callable) -> void:
    var vb := _make_popup(1000.0, 0.7)
    vb.add_child(label(Loc.t("consentTitle"), 48, Pal.GOLD))
    vb.add_child(label(Loc.t("consentBody"), 30))
    vb.add_child(btn(Loc.t("accept"), _close_popup.bind(result.bind(true))))
    vb.add_child(btn(Loc.t("decline"), _close_popup.bind(result.bind(false)), false))


func set_fade(a: float, c: Color) -> void:
    fade.color = Color(c.r, c.g, c.b, a)
    fade.mouse_filter = Control.MOUSE_FILTER_STOP if a > 0.01 else Control.MOUSE_FILTER_IGNORE
