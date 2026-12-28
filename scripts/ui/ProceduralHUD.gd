class_name ProceduralHUD
extends Control

## Balanced, modern arcade HUD for NEED FOR SPERM v0.2:
## - Harmonized antique-rose / wine / cream / muted-gold palette
## - Crisp KM/H arc speedometer + turbo bar + subtle radial wind lines
## - 3-slot hotbar drawing real textured v0.2 item icons (NEON green condom,
##   white-blue spermicide, pink-white pill, metallic copper DIU!)
## - Impact countdown banner: 3 -> 2 -> 1 -> "EJACULAÇÃO INICIADA!"
## - Real-time minimap with bright halo so graphite Gui is always visible!
## - FECUNDADO! victory slam + cartoon crying baby + leaderboard!

signal restart_requested()
signal victory_baby_started()

const PANEL_DARK: Color = Color(0.20, 0.08, 0.14, 0.86)
const PANEL_SHADE: Color = Color(0.10, 0.04, 0.08, 0.90)
const PINK_ACCENT: Color = Color(0.88, 0.44, 0.58, 1.0)
const PINK_SOFT: Color = Color(0.95, 0.72, 0.78, 1.0)
const CORAL_HOT: Color = Color(0.92, 0.34, 0.40, 1.0)
const GOLD_SOFT: Color = Color(0.94, 0.80, 0.42, 1.0)
const NEON_GREEN: Color = Color(0.46, 0.88, 0.48, 1.0)
const WHITE: Color = Color(0.97, 0.95, 0.96, 1.0)
const MUTED: Color = Color(0.92, 0.84, 0.88, 0.76)
const SLOT_BG: Color = Color(0.56, 0.24, 0.36, 0.42)
const SLOT_BG_ACTIVE: Color = Color(0.82, 0.40, 0.54, 0.68)

var _font_bold: Font
var _font_semi: Font
var _item_icons: Dictionary = {}

# Telemetry state
var _speed_kmh: float = 0.0
var _display_kmh: float = 0.0
var _speed_ratio: float = 0.0
var _tsao_ratio: float = 1.0
var _rank: int = 1
var _total_racers: int = 4
var _player_name: String = "CARLOS"
var _progress: float = 0.0
var _zone_name: String = "LARGADA"
var _race_time: float = 0.0
var _is_accelerating: bool = false
var _is_boosting: bool = false
var _has_shield: bool = false
var _is_slowed: bool = false

# Items + slot animation timers
var _item_slots: Array[int] = [0, 0, 0]
var _selected_slot: int = 0
var _slot_pop: Array[float] = [0.0, 0.0, 0.0]
var _slot_flash: Array[float] = [0.0, 0.0, 0.0]

# Minimap data
var _track_data: TrackData2D
var _minimap_pts: PackedVector2Array = PackedVector2Array()
var _minimap_bounds: Rect2 = Rect2()
var _racer_dots: Array[Dictionary] = []

# Feedback banners
var _countdown_text: String = ""
var _countdown_pop: float = 0.0
var _toast_text: String = ""
var _toast_color: Color = GOLD_SOFT
var _toast_timer: float = 0.0
var _speed_line_phase: float = 0.0

# Victory sequence state
var _victory_active: bool = false
var _victory_timer: float = 0.0
var _baby_sound_played: bool = false
var _winner_name: String = ""
var _standings: Array[Dictionary] = []
var _restart_rect: Rect2 = Rect2()
var _confetti: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_font_bold = load("res://assets/fonts/ChakraPetch-Bold.ttf")
	_font_semi = load("res://assets/fonts/ChakraPetch-SemiBold.ttf")
	_load_item_icons()
	queue_redraw()


func _load_item_icons() -> void:
	var paths: Dictionary = {
		ItemDefinition.ItemType.CONDOM: "res://assets/textures/icon_camisinha_neon.png",
		ItemDefinition.ItemType.SPERMICIDE: "res://assets/textures/icon_espermicida.png",
		ItemDefinition.ItemType.PILL: "res://assets/textures/icon_pilula.png",
		ItemDefinition.ItemType.IUD: "res://assets/textures/icon_diu.png",
	}
	for id in paths:
		var p: String = paths[id]
		if ResourceLoader.exists(p):
			_item_icons[id] = load(p)


func setup(data: TrackData2D, player: Racer2D) -> void:
	_track_data = data
	_player_name = player.racer_name
	_build_minimap_cache()
	queue_redraw()


func _build_minimap_cache() -> void:
	if _track_data == null or _track_data.centerline.is_empty():
		return
	var min_p := _track_data.centerline[0]
	var max_p := min_p
	for p in _track_data.centerline:
		min_p = Vector2(minf(min_p.x, p.x), minf(min_p.y, p.y))
		max_p = Vector2(maxf(max_p.x, p.x), maxf(max_p.y, p.y))
	_minimap_bounds = Rect2(min_p, max_p - min_p)
	_minimap_pts = PackedVector2Array()
	for i in range(0, _track_data.centerline.size(), 5):
		_minimap_pts.append(_track_data.centerline[i])


func update_telemetry(
	kmh: int,
	speed_rat: float,
	tsao_rat: float,
	rank: int,
	total: int,
	progress: float,
	zone: String,
	elapsed: float,
	accelerating: bool,
	boosting: bool,
	has_shield: bool,
	slowed: bool,
	racer_dots: Array[Dictionary]
) -> void:
	_speed_kmh = float(kmh)
	_speed_ratio = clampf(speed_rat, 0.0, 1.25)
	_tsao_ratio = clampf(tsao_rat, 0.0, 1.0)
	_rank = rank
	_total_racers = total
	_progress = clampf(progress, 0.0, 1.0)
	_zone_name = zone
	_race_time = elapsed
	_is_accelerating = accelerating
	_is_boosting = boosting
	_has_shield = has_shield
	_is_slowed = slowed
	_racer_dots = racer_dots
	queue_redraw()


func update_item_slots(slots: Array[int], selected_index: int, action_kind: String = "", slot_index: int = 0) -> void:
	_item_slots = slots.duplicate()
	_selected_slot = selected_index
	if action_kind == "pickup" and slot_index >= 0 and slot_index < 3:
		_slot_pop[slot_index] = 1.0
	elif action_kind == "use" and slot_index >= 0 and slot_index < 3:
		_slot_flash[slot_index] = 1.0
	queue_redraw()


func set_countdown_text(text: String) -> void:
	if text != _countdown_text and text != "":
		_countdown_pop = 1.0
	_countdown_text = text
	queue_redraw()


func show_toast(text: String, color: Color = GOLD_SOFT) -> void:
	_toast_text = text
	_toast_color = color
	_toast_timer = 1.6
	queue_redraw()


func start_victory_sequence(winner_name: String, standings: Array[Dictionary]) -> void:
	_victory_active = true
	_victory_timer = 0.0
	_baby_sound_played = false
	_winner_name = winner_name
	_standings = standings
	_confetti.clear()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var cols: Array[Color] = [PINK_ACCENT, GOLD_SOFT, WHITE, CORAL_HOT, Color(0.56, 0.84, 0.94)]
	for _i in range(60):
		_confetti.append({
			"x": rng.randf(),
			"y": rng.randf_range(-0.4, 0.0),
			"vy": rng.randf_range(0.18, 0.42),
			"vx": rng.randf_range(-0.08, 0.08),
			"sz": rng.randf_range(6.0, 13.0),
			"col": cols[rng.randi() % cols.size()],
			"rot": rng.randf() * TAU,
		})
	queue_redraw()


func _process(delta: float) -> void:
	_display_kmh = lerpf(_display_kmh, _speed_kmh, clampf(delta * 10.5, 0.0, 1.0))
	_speed_line_phase += delta * (4.0 + _speed_ratio * 8.5 + (5.5 if _is_boosting else 0.0))
	_countdown_pop = maxf(0.0, _countdown_pop - delta * 2.8)

	for i in range(3):
		_slot_pop[i] = maxf(0.0, _slot_pop[i] - delta * 3.4)
		_slot_flash[i] = maxf(0.0, _slot_flash[i] - delta * 3.8)

	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)

	if _victory_active:
		var ui_dt: float = delta / maxf(0.15, Engine.time_scale)
		_victory_timer += ui_dt
		if _victory_timer >= 2.35 and not _baby_sound_played:
			_baby_sound_played = true
			victory_baby_started.emit()
		for c in _confetti:
			c["y"] = float(c["y"]) + float(c["vy"]) * ui_dt
			c["x"] = float(c["x"]) + float(c["vx"]) * ui_dt
			if float(c["y"]) > 1.1:
				c["y"] = -0.05
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if _victory_active and _victory_timer >= 5.2 and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if _restart_rect.has_point(mb.position):
				restart_requested.emit()


func _draw() -> void:
	var vp: Vector2 = size
	if vp.x < 100.0 or vp.y < 100.0:
		return

	if not _victory_active:
		_draw_speed_lines_overlay(vp)
		_draw_speedometer_and_turbo(vp)
		_draw_item_hotbar(vp)
		_draw_top_hud(vp)
		_draw_minimap(vp)
		_draw_controls_hint(vp)
		if _toast_timer > 0.0 and _toast_text != "":
			_draw_toast(vp)
		if _countdown_text != "":
			_draw_countdown(vp)
	else:
		_draw_victory_sequence(vp)


func _draw_speed_lines_overlay(vp: Vector2) -> void:
	if _speed_ratio < 0.50 and not _is_boosting:
		return
	var intensity: float = clampf((_speed_ratio - 0.48) * 0.72, 0.0, 0.62)
	if _is_boosting:
		intensity = 0.85
	var center := vp * 0.5
	var max_r: float = vp.length() * 0.52
	var line_col: Color = GOLD_SOFT if _is_boosting else WHITE
	var count: int = 16 if _is_boosting else 9
	for i in range(count):
		var ang: float = float(i) / float(count) * TAU + sin(_speed_line_phase * 0.1 + float(i)) * 0.05
		var cycle: float = fmod(_speed_line_phase * 0.65 + float(i) * 0.37, 1.0)
		var r0: float = lerpf(max_r * 0.58, max_r * 0.98, cycle)
		var r1: float = r0 + (68.0 if _is_boosting else 40.0)
		var p0 := center + Vector2.from_angle(ang) * r0
		var p1 := center + Vector2.from_angle(ang) * r1
		draw_line(p0, p1, Color(line_col.r, line_col.g, line_col.b, intensity * 0.20 * (1.0 - cycle)), 2.2 if _is_boosting else 1.5, true)


func _draw_speedometer_and_turbo(vp: Vector2) -> void:
	var x: float = 28.0
	var y: float = vp.y - 178.0
	var w: float = 288.0
	var h: float = 144.0
	_draw_iso_panel(Rect2(x, y, w, h), 20.0, -9.0, 9.0, PANEL_DARK, PANEL_SHADE)

	var top_accent: Color = GOLD_SOFT if _is_boosting else PINK_ACCENT
	draw_colored_polygon(_make_iso_quad(x + 20.0, y - 4.0, w, 6.0, 1.0, -9.0), top_accent)

	# Smooth KM/H arc gauge (0..215 KM/H)
	var arc_c := Vector2(x + 92.0, y + 74.0)
	var rad: float = 52.0
	var a_start: float = PI * 0.78
	var a_end: float = PI * 2.22
	var kmh_norm: float = clampf(_display_kmh / 215.0, 0.0, 1.0)
	var speed_col: Color = WHITE.lerp(PINK_ACCENT, clampf(kmh_norm * 1.4, 0.0, 1.0))
	if kmh_norm > 0.62:
		speed_col = PINK_ACCENT.lerp(CORAL_HOT, (kmh_norm - 0.62) / 0.38)
	if _is_boosting:
		speed_col = GOLD_SOFT

	draw_arc(arc_c, rad, a_start, a_end, 36, Color(1.0, 1.0, 1.0, 0.14), 10.0, true)
	if kmh_norm > 0.01:
		draw_arc(arc_c, rad, a_start, lerpf(a_start, a_end, kmh_norm), 36, speed_col, 11.0, true)

	var needle_ang: float = lerpf(a_start, a_end, kmh_norm)
	draw_line(arc_c, arc_c + Vector2.from_angle(needle_ang) * (rad - 6.0), GOLD_SOFT if _is_boosting else WHITE, 4.0, true)
	draw_circle(arc_c, 6.5, PINK_ACCENT)

	var kmh_str: String = "%d" % int(round(_display_kmh))
	draw_string(_font_bold, Vector2(x + 152.0, y + 70.0), kmh_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 50, speed_col)
	draw_string(_font_semi, Vector2(x + 154.0, y + 90.0), "KM/H", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, WHITE)

	var state_txt: String = "TURBO!" if _is_boosting else ("ACELERANDO" if _is_accelerating else ("LENTO" if _is_slowed else "PRONTO"))
	var state_col: Color = GOLD_SOFT if _is_boosting else (PINK_SOFT if _is_accelerating else (Color(0.56, 0.84, 0.96) if _is_slowed else MUTED))
	draw_string(_font_bold, Vector2(x + 154.0, y + 36.0), state_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, state_col)

	var bx: float = x + 20.0
	var by: float = y + 114.0
	var bw: float = w - 52.0
	var bh: float = 14.0
	draw_string(_font_bold, Vector2(bx, by - 4.0), "TURBO (TSÃO)", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD_SOFT if _is_boosting else WHITE)
	draw_colored_polygon(_make_iso_quad(bx, by, bw, bh, 7.0, -4.0), Color(0.32, 0.12, 0.20, 0.85))
	if _tsao_ratio > 0.01:
		var bar_col: Color = GOLD_SOFT if _is_boosting else CORAL_HOT
		draw_colored_polygon(_make_iso_quad(bx, by, bw * _tsao_ratio, bh, 7.0, -4.0 * _tsao_ratio), bar_col)

	if _has_shield:
		draw_colored_polygon(_make_iso_quad(x + w - 108.0, y - 24.0, 100.0, 20.0, 6.0, -2.0), NEON_GREEN)
		draw_string(_font_bold, Vector2(x + w - 98.0, y - 10.0), "ESCUDO NEON", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.08, 0.22, 0.12))


func _draw_item_hotbar(vp: Vector2) -> void:
	var slot_w: float = 88.0
	var slot_h: float = 86.0
	var gap: float = 14.0
	var total_w: float = slot_w * 3.0 + gap * 2.0
	var start_x: float = (vp.x - total_w) * 0.5
	var start_y: float = vp.y - slot_h - 38.0
	var tilt: float = -7.0

	_draw_iso_panel(Rect2(start_x - 20.0, start_y - 16.0, total_w + 40.0, slot_h + 32.0), 18.0, tilt, 9.0, PANEL_DARK, PANEL_SHADE)
	draw_string(_font_semi, Vector2(start_x - 4.0, start_y - 22.0), "ITENS  •  [E] USAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD_SOFT)

	for i in range(3):
		var pop: float = _slot_pop[i]
		var fl: float = _slot_flash[i]
		var scale_bump: float = 1.0 + sin(pop * PI) * 0.18
		var sw: float = slot_w * scale_bump
		var sh: float = slot_h * scale_bump
		var sx: float = start_x + float(i) * (slot_w + gap) - (sw - slot_w) * 0.5
		var sy: float = start_y + tilt * (float(i) / 2.0) - (sh - slot_h) * 0.5

		var is_sel: bool = (i == _selected_slot)
		var col: Color = SLOT_BG_ACTIVE if is_sel else SLOT_BG
		if fl > 0.01:
			col = col.lerp(GOLD_SOFT, fl * 0.78)
		draw_colored_polygon(_make_iso_quad(sx, sy, sw, sh, 12.0, -4.0), col)
		if is_sel:
			draw_colored_polygon(_make_iso_quad(sx, sy + sh + 2.0, sw - 4.0, 5.0, 3.0, -4.0), GOLD_SOFT)

		draw_string(_font_bold, Vector2(sx + 10.0, sy + 18.0), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, WHITE if is_sel else MUTED)

		var item_id: int = _item_slots[i] if i < _item_slots.size() else ItemDefinition.ItemType.NONE
		if item_id != ItemDefinition.ItemType.NONE:
			var center := Vector2(sx + sw * 0.5 + 2.0, sy + sh * 0.50)
			_draw_item_icon(center, item_id, scale_bump)
			draw_colored_polygon(_make_iso_quad(sx + sw - 28.0, sy + sh - 22.0, 24.0, 18.0, 3.0, -1.0), CORAL_HOT)
			draw_string(_font_bold, Vector2(sx + sw - 22.0, sy + sh - 8.0), "x1", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, WHITE)


func _draw_item_icon(center: Vector2, item_id: int, sc: float) -> void:
	if _item_icons.has(item_id):
		var tex: Texture2D = _item_icons[item_id]
		var icon_sz: float = 60.0 * sc
		draw_texture_rect(tex, Rect2(center - Vector2(icon_sz * 0.5, icon_sz * 0.5), Vector2(icon_sz, icon_sz)), false)
		return
	# Fallback simple colored dot if texture not yet loaded
	draw_circle(center, 18.0 * sc, GOLD_SOFT)


func _draw_top_hud(vp: Vector2) -> void:
	_draw_iso_panel(Rect2(28.0, 24.0, 268.0, 74.0), 16.0, -7.0, 7.0, PANEL_DARK, PANEL_SHADE)
	draw_string(_font_bold, Vector2(46.0, 70.0), "%dº" % _rank, HORIZONTAL_ALIGNMENT_LEFT, -1, 42, GOLD_SOFT if _rank == 1 else WHITE)
	draw_string(_font_semi, Vector2(102.0, 52.0), "/ %d  •  %s" % [_total_racers, _player_name], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, PINK_SOFT)
	draw_string(_font_bold, Vector2(102.0, 76.0), _format_time(_race_time), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, WHITE)

	var bw: float = 368.0
	var px: float = vp.x - bw - 36.0
	var py: float = 24.0
	_draw_iso_panel(Rect2(px, py, bw, 60.0), 16.0, -6.0, 7.0, PANEL_DARK, PANEL_SHADE)
	draw_string(_font_bold, Vector2(px + 20.0, py + 28.0), _zone_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, WHITE)
	draw_string(_font_bold, Vector2(px + bw - 74.0, py + 25.0), "ÚTERO", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD_SOFT)

	var tx: float = px + 20.0
	var ty: float = py + 38.0
	var tw: float = bw - 48.0
	draw_colored_polygon(_make_iso_quad(tx, ty, tw, 9.0, 5.0, -4.0), Color(0.32, 0.14, 0.22, 0.85))
	if _progress > 0.005:
		draw_colored_polygon(_make_iso_quad(tx, ty, tw * _progress, 9.0, 5.0, -4.0 * _progress), PINK_ACCENT.lerp(GOLD_SOFT, _progress))


func _draw_minimap(vp: Vector2) -> void:
	if _minimap_pts.size() < 2:
		return
	var mw: float = 148.0
	var mh: float = 216.0
	var mx: float = vp.x - mw - 32.0
	var my: float = 112.0
	_draw_iso_panel(Rect2(mx, my, mw, mh), 10.0, -4.0, 6.0, PANEL_DARK, PANEL_SHADE)

	var pad: float = 18.0
	var usable_w: float = mw - pad * 2.0
	var usable_h: float = mh - pad * 2.0
	var scale_f: float = minf(usable_w / maxf(1.0, _minimap_bounds.size.x), usable_h / maxf(1.0, _minimap_bounds.size.y))
	var map_off := Vector2(
		mx + mw * 0.5 - (_minimap_bounds.position.x + _minimap_bounds.size.x * 0.5) * scale_f + 4.0,
		my + mh * 0.5 - (_minimap_bounds.position.y + _minimap_bounds.size.y * 0.5) * scale_f
	)

	var draw_pts := PackedVector2Array()
	for p in _minimap_pts:
		draw_pts.append(p * scale_f + map_off)
	draw_polyline(draw_pts, Color(0.88, 0.62, 0.72, 0.72), 5.0, true)

	if _track_data != null:
		var fin_p := _track_data.get_finish_position_2d() * scale_f + map_off
		draw_circle(fin_p, 6.0, GOLD_SOFT)

	# Live racer dots with light ring so graphite Gui always pops on dark minimap!
	for rd in _racer_dots:
		var rp: Vector2 = rd["pos"]
		var rc: Color = rd["color"]
		var is_p: bool = bool(rd["is_player"])
		var mp := rp * scale_f + map_off
		var ring_col: Color = WHITE if is_p else Color(0.88, 0.86, 0.88, 0.85)
		draw_circle(mp, 6.2 if is_p else 4.8, ring_col)
		draw_circle(mp, 4.0 if is_p else 3.2, rc)


func _draw_controls_hint(vp: Vector2) -> void:
	draw_string(_font_semi, Vector2(vp.x - 328.0, vp.y - 24.0), "WASD • SHIFT DRIFT • ESPAÇO TURBO • E ITEM • R RESET", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 1.0, 1.0, 0.62))


func _draw_toast(vp: Vector2) -> void:
	var alpha: float = clampf(_toast_timer / 0.4, 0.0, 1.0)
	var w: float = 340.0
	var x: float = (vp.x - w) * 0.5
	var y: float = 104.0
	_draw_iso_panel(Rect2(x, y, w, 42.0), 14.0, -5.0, 5.0, Color(PANEL_DARK.r, PANEL_DARK.g, PANEL_DARK.b, 0.86 * alpha), Color(PANEL_SHADE.r, PANEL_SHADE.g, PANEL_SHADE.b, 0.9 * alpha))
	draw_string(_font_bold, Vector2(x, y + 28.0), _toast_text, HORIZONTAL_ALIGNMENT_CENTER, w, 18, Color(_toast_color.r, _toast_color.g, _toast_color.b, alpha))


func _draw_countdown(vp: Vector2) -> void:
	var is_go: bool = _countdown_text.length() > 2
	var pop_scale: float = 1.0 + sin(_countdown_pop * PI) * 0.16
	var base_w: float = 760.0 if is_go else 230.0
	var base_h: float = 122.0 if is_go else 118.0
	var w: float = base_w * pop_scale
	var h: float = base_h * pop_scale
	var x: float = (vp.x - w) * 0.5
	var y: float = vp.y * 0.30 - (h - base_h) * 0.5
	_draw_iso_panel(Rect2(x, y, w, h), 22.0, -9.0, 10.0, PANEL_DARK, PANEL_SHADE)
	var accent_bar_col: Color = GOLD_SOFT if is_go else PINK_ACCENT
	draw_colored_polygon(_make_iso_quad(x + 22.0, y - 5.0, w, 7.0, 1.0, -9.0), accent_bar_col)
	var f_sz: int = int((50.0 if is_go else 72.0) * pop_scale)
	var text_y: float = y + h * 0.66
	if is_go:
		draw_string(_font_bold, Vector2(x + 4.0, text_y + 4.0), _countdown_text, HORIZONTAL_ALIGNMENT_CENTER, w, f_sz, CORAL_HOT)
	draw_string(_font_bold, Vector2(x, text_y), _countdown_text, HORIZONTAL_ALIGNMENT_CENTER, w, f_sz, GOLD_SOFT if is_go else WHITE)


func _draw_victory_sequence(vp: Vector2) -> void:
	if _victory_timer < 0.85:
		var fa: float = (1.0 - _victory_timer / 0.85) * 0.82
		draw_rect(Rect2(Vector2.ZERO, vp), Color(0.98, 0.90, 0.78, fa))

	for c in _confetti:
		var pos := Vector2(float(c["x"]) * vp.x, float(c["y"]) * vp.y)
		var sz: float = float(c["sz"])
		draw_rect(Rect2(pos, Vector2(sz, sz * 0.6)), c["col"])

	if _victory_timer >= 0.2 and _victory_timer < 5.4:
		var t: float = _victory_timer - 0.2
		var bounce: float = 1.0 + maxf(0.0, 1.0 - t * 3.8) * 0.62 + sin(t * 14.0) * 0.03
		var y_base: float = vp.y * (0.22 if _victory_timer >= 2.25 else 0.44)
		var font_sz: int = int(clampf(86.0 * bounce, 64.0, 140.0))
		draw_string(_font_bold, Vector2(6.0, y_base + 8.0), "FECUNDADO!", HORIZONTAL_ALIGNMENT_CENTER, vp.x, font_sz, CORAL_HOT)
		draw_string(_font_bold, Vector2(0.0, y_base), "FECUNDADO!", HORIZONTAL_ALIGNMENT_CENTER, vp.x, font_sz, GOLD_SOFT)
		draw_string(_font_semi, Vector2(0.0, y_base + 38.0), "VENCEDOR: %s" % _winner_name, HORIZONTAL_ALIGNMENT_CENTER, vp.x, 22, WHITE)

	if _victory_timer >= 2.25 and _victory_timer < 5.4:
		_draw_cartoon_crying_baby(vp * Vector2(0.5, 0.58), _victory_timer - 2.25)

	if _victory_timer >= 5.2:
		draw_rect(Rect2(Vector2.ZERO, vp), Color(0.10, 0.04, 0.08, 0.76))
		var w: float = 520.0
		var h: float = 340.0
		var x: float = (vp.x - w) * 0.5
		var y: float = (vp.y - h) * 0.5
		_draw_iso_panel(Rect2(x, y, w, h), 24.0, -10.0, 12.0, PANEL_DARK, PANEL_SHADE)
		draw_colored_polygon(_make_iso_quad(x + 24.0, y - 5.0, w, 7.0, 1.2, -10.0), GOLD_SOFT)
		draw_string(_font_bold, Vector2(x, y + 48.0), "CLASSIFICAÇÃO FINAL", HORIZONTAL_ALIGNMENT_CENTER, w, 30, GOLD_SOFT)

		for i in range(_standings.size()):
			var row: Dictionary = _standings[i]
			var ry: float = y + 92.0 + float(i) * 44.0
			var row_col: Color = GOLD_SOFT if i == 0 else WHITE
			draw_circle(Vector2(x + 56.0, ry - 8.0), 11.5, WHITE)
			draw_circle(Vector2(x + 56.0, ry - 8.0), 9.2, row["color"])
			draw_string(_font_bold, Vector2(x + 78.0, ry), "%dº  %s" % [i + 1, str(row["name"])], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, row_col)
			var time_txt: String = _format_time(float(row["time"])) if bool(row["finished"]) else ("%d%%" % int(round(float(row["progress"]) * 100.0)))
			draw_string(_font_semi, Vector2(x + w - 150.0, ry), time_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PINK_SOFT)

		var btn_w: float = 260.0
		var btn_h: float = 50.0
		var bx: float = x + (w - btn_w) * 0.5
		var by: float = y + h - 72.0
		_restart_rect = Rect2(bx, by, btn_w, btn_h)
		draw_colored_polygon(_make_iso_quad(bx, by, btn_w, btn_h, 14.0, -4.0), PINK_ACCENT)
		draw_string(_font_bold, Vector2(bx, by + 33.0), "CORRER DE NOVO", HORIZONTAL_ALIGNMENT_CENTER, btn_w, 20, WHITE)


func _draw_cartoon_crying_baby(center: Vector2, t: float) -> void:
	var shake: float = sin(t * 28.0) * 6.0
	var bounce: float = absf(sin(t * 8.5)) * 18.0
	var c := center + Vector2(shake, -bounce)

	draw_circle(c + Vector2(0.0, 96.0), 66.0, Color(0.56, 0.80, 0.94))
	draw_circle(c + Vector2(0.0, 62.0), 52.0, Color(0.96, 0.92, 0.94))

	draw_circle(c + Vector2(-78.0, 0.0), 22.0, Color(0.96, 0.80, 0.70))
	draw_circle(c + Vector2(78.0, 0.0), 22.0, Color(0.96, 0.80, 0.70))
	draw_circle(c, 82.0, Color(0.96, 0.84, 0.74))
	draw_arc(c + Vector2(0.0, -84.0), 20.0, PI * 0.2, PI * 1.4, 16, Color(0.48, 0.28, 0.16), 9.0, true)

	draw_circle(c + Vector2(-46.0, 14.0), 18.0, Color(0.92, 0.48, 0.56, 0.62))
	draw_circle(c + Vector2(46.0, 14.0), 18.0, Color(0.92, 0.48, 0.56, 0.62))

	var tear_col := Color(0.44, 0.80, 0.96, 0.90)
	var wave: float = sin(t * 22.0) * 8.0
	for side in [-1.0, 1.0]:
		draw_line(c + Vector2(side * 30.0, -10.0), c + Vector2(side * 128.0, 26.0 + wave), tear_col, 16.0, true)
		draw_circle(c + Vector2(side * (112.0 + fmod(t * 190.0, 56.0)), 44.0 + wave), 10.0, tear_col)
		draw_circle(c + Vector2(side * (88.0 + fmod(t * 160.0 + 25.0, 62.0)), 64.0 - wave * 0.5), 8.0, WHITE)

	var eye_c := Color(0.18, 0.10, 0.14)
	draw_line(c + Vector2(-44.0, -24.0), c + Vector2(-20.0, -12.0), eye_c, 7.0, true)
	draw_line(c + Vector2(-44.0, 0.0), c + Vector2(-20.0, -12.0), eye_c, 7.0, true)
	draw_line(c + Vector2(44.0, -24.0), c + Vector2(20.0, -12.0), eye_c, 7.0, true)
	draw_line(c + Vector2(44.0, 0.0), c + Vector2(20.0, -12.0), eye_c, 7.0, true)

	var mouth_r: float = 32.0 + sin(t * 20.0) * 5.0
	draw_circle(c + Vector2(0.0, 32.0), mouth_r, Color(0.58, 0.14, 0.22))
	draw_circle(c + Vector2(0.0, 44.0), mouth_r * 0.62, Color(0.92, 0.44, 0.54))
	draw_string(_font_bold, Vector2(c.x - 140.0, c.y - 108.0), "WAAAH!!", HORIZONTAL_ALIGNMENT_CENTER, 280.0, 36, WHITE)


func _make_iso_quad(x: float, y: float, w: float, h: float, skew_x: float, tilt_y: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(x + skew_x, y),
		Vector2(x + w + skew_x, y + tilt_y),
		Vector2(x + w, y + h + tilt_y),
		Vector2(x, y + h),
	])


func _draw_iso_panel(rect: Rect2, skew_x: float, tilt_y: float, depth: float, top_col: Color, shade_col: Color) -> void:
	draw_colored_polygon(_make_iso_quad(rect.position.x - depth * 0.4, rect.position.y + depth, rect.size.x, rect.size.y, skew_x, tilt_y), shade_col)
	draw_colored_polygon(_make_iso_quad(rect.position.x, rect.position.y, rect.size.x, rect.size.y, skew_x, tilt_y), top_col)


func _format_time(t: float) -> String:
	var mins: int = int(t) / 60
	var secs: float = fmod(t, 60.0)
	return "%02d:%05.2f" % [mins, secs]
