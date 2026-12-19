class_name Hud
extends CanvasLayer
## Touch controls, dialogue, cards, fades, mash prompts and bars.

signal tap_advance

var ctl: Control
var vig: TextureRect
var fader: ColorRect
var flasher: ColorRect
var card_lbl: Label
var toast_lbl: Label
var sub_box: PanelContainer
var sub_name: Label
var sub_txt: Label
var obj_lbl: Label
var show_move := false
var show_combat := false
var show_bars := false
var prompt := ""
var mash_on := false
var mash_val := 0.0
var mash_text := ""
var joy_origin := Vector2.ZERO
var joy_pos := Vector2.ZERO
var joy_active := false
var touches := {}
var buttons := {}
var banner_text := ""

func _ready() -> void:
	layer = 10
	vig = TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 1)])
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	vig.texture = gt
	_full(vig)
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.modulate.a = 0.0
	add_child(vig)

	ctl = Control.new()
	_full(ctl)
	ctl.draw.connect(_draw_ui)
	add_child(ctl)

	flasher = ColorRect.new()
	_full(flasher)
	flasher.color = Color.WHITE
	flasher.modulate.a = 0.0
	add_child(flasher)

	sub_box = PanelContainer.new()
	sub_box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	sub_box.offset_left = 110
	sub_box.offset_right = -110
	sub_box.offset_top = -200
	sub_box.offset_bottom = -24
	sub_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.02, 0.03, 0.78)
	sb.set_corner_radius_all(14)
	sb.border_color = Color(0.85, 0.68, 0.25, 0.8)
	sb.set_border_width_all(2)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	sub_box.add_theme_stylebox_override("panel", sb)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_name = Label.new()
	sub_name.add_theme_font_size_override("font_size", 24)
	sub_txt = Label.new()
	sub_txt.add_theme_font_size_override("font_size", 28)
	sub_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(sub_name)
	vb.add_child(sub_txt)
	sub_box.add_child(vb)
	sub_box.visible = false
	add_child(sub_box)

	card_lbl = _label(54)
	card_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_lbl.offset_left = 120
	card_lbl.offset_right = -120
	card_lbl.modulate.a = 0.0
	add_child(card_lbl)

	toast_lbl = _label(34)
	toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_lbl.offset_left = -400
	toast_lbl.offset_right = 400
	toast_lbl.offset_top = 80
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_lbl.modulate.a = 0.0
	add_child(toast_lbl)

	obj_lbl = _label(22)
	obj_lbl.position = Vector2(24, 86)
	obj_lbl.add_theme_color_override("font_color", Color(1, 0.9, 0.55))
	add_child(obj_lbl)

	fader = ColorRect.new()
	_full(fader)
	fader.color = Color.BLACK
	fader.modulate.a = 0.0
	add_child(fader)

func _full(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _label(sz: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 10)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _speaker_color(n: String) -> Color:
	match n:
		"Seraphine": return Color(1.0, 0.92, 0.6)
		"Kael": return Color(0.55, 0.85, 1.0)
		"Mortuun": return Color(0.8, 0.45, 1.0)
		"Ferryman": return Color(0.5, 1.0, 0.85)
		"Gorrak", "Veyra", "Ossuar", "Brannoch": return Color(1.0, 0.5, 0.35)
	return Color(0.9, 0.9, 0.9)

func _process(_delta: float) -> void:
	vig.modulate.a = clampf(Game.vignette, 0.0, 1.0)
	ctl.queue_redraw()

# ---------- public API ----------
func set_controls(move: bool, combat: bool, bars := true) -> void:
	show_move = move
	show_combat = combat
	show_bars = bars
	if not move:
		joy_active = false
		Game.joy = Vector2.ZERO

func set_objective(t: String) -> void:
	obj_lbl.text = ("» " + t) if t != "" else ""

func _wait_tap(d: float, lock := 0.35) -> void:
	if Game.fast:
		await get_tree().process_frame
		return
	var st := {"done": false, "t": 0.0}
	var cb := func() -> void:
		if st.t > lock:
			st.done = true
	tap_advance.connect(cb)
	while not st.done and st.t < d:
		await get_tree().process_frame
		st.t += get_process_delta_time()
	tap_advance.disconnect(cb)

func say(speaker: String, text: String, dur := -1.0) -> void:
	sub_name.text = speaker
	sub_name.add_theme_color_override("font_color", _speaker_color(speaker))
	sub_txt.text = text
	sub_box.visible = true
	var d: float = dur if dur > 0.0 else 1.8 + text.length() * 0.045
	await _wait_tap(d)
	sub_box.visible = false

func show_card(text: String, dur := 3.0, sz := 54) -> void:
	card_lbl.text = text
	card_lbl.add_theme_font_size_override("font_size", sz)
	var f := 0.0 if Game.fast else 0.7
	var tw := create_tween()
	tw.tween_property(card_lbl, "modulate:a", 1.0, f)
	await tw.finished
	await _wait_tap(dur)
	var tw2 := create_tween()
	tw2.tween_property(card_lbl, "modulate:a", 0.0, f)
	await tw2.finished

func toast(text: String, secs := 3.0) -> void:
	toast_lbl.text = text
	toast_lbl.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(0.02 if Game.fast else secs)
	tw.tween_property(toast_lbl, "modulate:a", 0.0, 0.0 if Game.fast else 0.6)

func fade(a: float, dur := 1.0) -> void:
	if Game.fast or dur <= 0.0:
		fader.modulate.a = a
		await get_tree().process_frame
		return
	var tw := create_tween()
	tw.tween_property(fader, "modulate:a", a, dur)
	await tw.finished

func flash(col := Color.WHITE, dur := 0.5) -> void:
	flasher.color = col
	flasher.modulate.a = 0.9
	var tw := create_tween()
	tw.tween_property(flasher, "modulate:a", 0.0, 0.02 if Game.fast else dur)

func mash(text: String) -> void:
	mash_text = text
	mash_val = 0.0
	mash_on = true
	if Game.fast or Game.bot:
		await get_tree().process_frame
		mash_on = false
		return
	while mash_val < 1.0:
		await get_tree().process_frame
		mash_val = maxf(0.0, mash_val - get_process_delta_time() * 0.28)
	mash_on = false
	Game.sfx("crack")

# ---------- input ----------
func _btn_visible(n: String) -> bool:
	match n:
		"attack", "dodge", "heavy", "block": return show_combat
		"rage": return show_combat and Game.player != null and is_instance_valid(Game.player) and Game.player.rage_unlocked
		"interact": return prompt != ""
	return false

func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		var p: Vector2 = ev.position
		if ev.pressed:
			tap_advance.emit()
			if mash_on:
				mash_val = minf(1.0, mash_val + 0.085)
				Game.sfx("tick", -6.0, 1.0 + mash_val)
			var hit := ""
			for n in buttons:
				if _btn_visible(n) and p.distance_to(buttons[n].p) < buttons[n].r + 14.0:
					hit = n
					break
			if hit != "":
				touches[ev.index] = hit
				Game.just[hit] = true
				Game.held[hit] = true
			elif show_move and p.x < ctl.size.x * 0.45:
				touches[ev.index] = "joy"
				joy_origin = p
				joy_pos = p
				joy_active = true
			else:
				touches[ev.index] = "look"
		else:
			var role: String = touches.get(ev.index, "")
			if role == "joy":
				joy_active = false
				Game.joy = Vector2.ZERO
			elif role != "" and role != "look":
				Game.held[role] = false
			touches.erase(ev.index)
	elif ev is InputEventScreenDrag:
		var role2: String = touches.get(ev.index, "")
		if role2 == "joy":
			joy_pos = ev.position
			Game.joy = ((ev.position - joy_origin) / 90.0).limit_length(1.0)
		elif role2 == "look":
			Game.look_dx += ev.relative.x
	elif ev is InputEventMouseButton and ev.pressed:
		tap_advance.emit()
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.keycode:
			KEY_J: Game.just["attack"] = true
			KEY_K: Game.just["dodge"] = true
			KEY_H: Game.just["heavy"] = true
			KEY_L: Game.just["rage"] = true
			KEY_E: Game.just["interact"] = true
		if ev.keycode in [KEY_SPACE, KEY_ENTER, KEY_E, KEY_J]:
			tap_advance.emit()
			if mash_on:
				mash_val = minf(1.0, mash_val + 0.085)

# ---------- drawing ----------
func _draw_ui() -> void:
	var s := ctl.size
	buttons = {
		"attack": {"p": Vector2(s.x - 150, s.y - 150), "r": 80.0, "t": "LIGHT"},
		"heavy": {"p": Vector2(s.x - 305, s.y - 90), "r": 50.0, "t": "HEAVY"},
		"block": {"p": Vector2(s.x - 305, s.y - 210), "r": 50.0, "t": "BLOCK"},
		"dodge": {"p": Vector2(s.x - 170, s.y - 295), "r": 48.0, "t": "DODGE"},
		"rage": {"p": Vector2(s.x - 60, s.y - 290), "r": 44.0, "t": "RAGE"},
		"interact": {"p": Vector2(s.x - 305, s.y - 330), "r": 54.0, "t": "ACT"},
	}
	var font := ThemeDB.fallback_font
	var pl = Game.player
	var pvalid: bool = pl != null and is_instance_valid(pl)
	if show_bars and pvalid:
		ctl.draw_rect(Rect2(22, 22, 308, 26), Color(0.85, 0.68, 0.25, 0.9))
		ctl.draw_rect(Rect2(24, 24, 304, 22), Color(0.04, 0.02, 0.03, 0.9))
		var hf := clampf(pl.hp / pl.max_hp, 0.0, 1.0)
		ctl.draw_rect(Rect2(26, 26, 300.0 * hf, 18), Color(0.75, 0.1, 0.1))
		ctl.draw_rect(Rect2(26, 26, 300.0 * hf, 7), Color(0.95, 0.35, 0.3))
		if pl.rage_unlocked:
			ctl.draw_rect(Rect2(24, 52, 204, 14), Color(0, 0, 0, 0.6))
			var rc := Color(1.0, 0.55, 0.1) if pl.rage >= 100.0 else Color(0.85, 0.3, 0.1)
			ctl.draw_rect(Rect2(26, 54, 200.0 * clampf(pl.rage / 100.0, 0.0, 1.0), 10), rc)
		if Game.immortal:
			ctl.draw_string(font, Vector2(340, 42), "IMMORTAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.85, 0.4))
	# boss bar
	var b = Game.boss
	if b != null and is_instance_valid(b) and not b.dead:
		var x := 360.0
		var w := maxf(260.0, s.x - 360.0 - 40.0)
		ctl.draw_rect(Rect2(x, 24, w, 24), Color(0, 0, 0, 0.7))
		ctl.draw_rect(Rect2(x + 2, 26, (w - 4.0) * clampf(b.hp / b.max_hp, 0.0, 1.0), 20), Color(0.6, 0.15, 0.75))
		ctl.draw_string(font, Vector2(x, 70), b.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1))
		if b.has_method("phase_marks"):
			for m in b.phase_marks():
				ctl.draw_line(Vector2(x + w * m, 24), Vector2(x + w * m, 48), Color(1, 1, 1, 0.8), 2.0)
	# objective marker
	if show_bars and pvalid and Game.objective_pos != Vector3.INF and Game.cam != null and Game.cam.is_inside_tree():
		var wp: Vector3 = Game.objective_pos + Vector3(0, 2.2, 0)
		var behind := Game.cam.is_position_behind(wp)
		var sp := Game.cam.unproject_position(wp)
		if behind:
			sp = Vector2(s.x - sp.x, s.y - 120)
		sp = sp.clamp(Vector2(60, 110), Vector2(s.x - 60, s.y - 230))
		var pts := PackedVector2Array([sp + Vector2(0, -16), sp + Vector2(12, 0), sp + Vector2(0, 16), sp + Vector2(-12, 0)])
		ctl.draw_colored_polygon(pts, Color(1, 0.85, 0.3, 0.9))
		var dist: float = pl.global_position.distance_to(Game.objective_pos)
		ctl.draw_string(font, sp + Vector2(-30, 38), "%d m" % int(dist), HORIZONTAL_ALIGNMENT_CENTER, 60, 18, Color(1, 0.95, 0.7))
	# joystick
	if show_move:
		var base := joy_origin if joy_active else Vector2(170, s.y - 170)
		ctl.draw_circle(base, 92, Color(1, 1, 1, 0.10))
		ctl.draw_arc(base, 92, 0, TAU, 40, Color(1, 1, 1, 0.35), 3.0)
		var knob := base + Game.joy * 70.0
		ctl.draw_circle(knob, 42, Color(1, 1, 1, 0.35))
	# buttons
	for n in buttons:
		if not _btn_visible(n):
			continue
		var bt = buttons[n]
		var down: bool = Game.held.get(n, false)
		var col := _btn_color(n)
		var c: Vector2 = bt.p
		var r: float = bt.r * (0.94 if down else 1.0)
		ctl.draw_circle(c + Vector2(0, 3), r, Color(0, 0, 0, 0.35))
		ctl.draw_circle(c, r, Color(0.05, 0.05, 0.08, 0.62))
		ctl.draw_circle(c, r * 0.82, Color(col.r, col.g, col.b, 0.5 if down else 0.22))
		ctl.draw_arc(c, r, 0, TAU, 48, Color(col.r, col.g, col.b, 0.95), 4.0, true)
		_icon(n, c, r * 0.55, col)
		ctl.draw_string(font, c + Vector2(-r, r + 18), bt.t, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 15, Color(1, 1, 1, 0.9))
	if prompt != "":
		ctl.draw_string(font, Vector2(s.x * 0.5 - 200, s.y - 230), prompt, HORIZONTAL_ALIGNMENT_CENTER, 400, 30, Color(1, 0.92, 0.5))
	# mash prompt
	if mash_on:
		var c := Vector2(s.x * 0.5, s.y * 0.5 + 40)
		ctl.draw_circle(c, 120, Color(0.9, 0.15, 0.1, 0.25 + 0.2 * mash_val))
		ctl.draw_arc(c, 120, -PI / 2.0, -PI / 2.0 + TAU * mash_val, 60, Color(1, 0.85, 0.3), 10.0)
		ctl.draw_string(font, c + Vector2(-110, 12), "TAP! TAP! TAP!", HORIZONTAL_ALIGNMENT_CENTER, 220, 30, Color.WHITE)
		ctl.draw_string(font, Vector2(s.x * 0.5 - 300, c.y - 160), mash_text, HORIZONTAL_ALIGNMENT_CENTER, 600, 40, Color(1, 0.9, 0.5))

func _btn_color(n: String) -> Color:
	match n:
		"attack": return Color(0.95, 0.25, 0.2)
		"heavy": return Color(1.0, 0.6, 0.2)
		"block": return Color(0.6, 0.75, 1.0)
		"dodge": return Color(0.35, 0.85, 1.0)
		"rage": return Color(1.0, 0.45, 0.1)
		"interact": return Color(1.0, 0.85, 0.3)
	return Color.WHITE

func _icon(n: String, c: Vector2, r: float, col: Color) -> void:
	var w := Color(1, 1, 1, 0.95)
	match n:
		"attack":
			ctl.draw_line(c + Vector2(-r, r), c + Vector2(r, -r), w, 6.0, true)
			ctl.draw_line(c + Vector2(-r * 0.55, r * 0.1), c + Vector2(-r * 0.1, r * 0.55), col, 7.0, true)
		"heavy":
			ctl.draw_line(c + Vector2(-r * 0.7, r), c + Vector2(r * 0.4, -r * 0.5), w, 6.0, true)
			ctl.draw_rect(Rect2(c + Vector2(-r * 0.1, -r * 0.95), Vector2(r * 1.1, r * 0.7)), w)
		"block":
			ctl.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.8, -r * 0.8), c + Vector2(r * 0.8, -r * 0.8), c + Vector2(r * 0.8, 0), c + Vector2(0, r), c + Vector2(-r * 0.8, 0)]), w)
			ctl.draw_line(c + Vector2(0, -r * 0.6), c + Vector2(0, r * 0.6), col, 4.0)
		"dodge":
			for k in 2:
				var o := Vector2(k * r * 0.7 - r * 0.5, 0)
				ctl.draw_polyline(PackedVector2Array([c + o + Vector2(-r * 0.4, -r * 0.8), c + o + Vector2(r * 0.4, 0), c + o + Vector2(-r * 0.4, r * 0.8)]), w, 5.0, true)
		"rage":
			ctl.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.7, 0.1 * r), c + Vector2(r * 0.3, r), c + Vector2(-r * 0.4, r), c + Vector2(-r * 0.7, 0.1 * r), c + Vector2(-r * 0.1, -r * 0.3)]), w)
		"interact":
			ctl.draw_circle(c, r * 0.8, w)
			ctl.draw_circle(c, r * 0.5, Color(col.r, col.g, col.b, 1.0))
