class_name ProceduralHUD
extends Control

## 100% procedural flat minimalist isometric HUD.
## Zero outlines anywhere — slanted dark parallelogram panels with purple/pink
## accents, red "TSÃO" boost stamina bar, 3 semi-transparent purple item slots
## with solid filled purple icons (no thin lines), and white Google Fonts.

signal restart_requested()

# Palette (flat, zero outlines)
const PANEL_DARK: Color = Color(0.055, 0.028, 0.105, 0.88)
const PANEL_SHADE: Color = Color(0.028, 0.012, 0.058, 0.94)
const ACCENT_PURPLE: Color = Color(0.68, 0.28, 1.0, 1.0)
const ACCENT_PINK: Color = Color(1.0, 0.24, 0.62, 1.0)
const SLOT_PURPLE: Color = Color(0.56, 0.20, 0.88, 0.34)
const SLOT_PURPLE_ACTIVE: Color = Color(0.74, 0.28, 1.0, 0.56)
const ICON_PURPLE_LIGHT: Color = Color(0.86, 0.52, 1.0, 1.0)
const ICON_PURPLE_DARK: Color = Color(0.56, 0.18, 0.92, 1.0)
const TSAO_RED: Color = Color(0.98, 0.14, 0.26, 1.0)
const TSAO_RED_HOT: Color = Color(1.0, 0.32, 0.38, 1.0)
const TSAO_BG: Color = Color(0.24, 0.04, 0.10, 0.72)
const TEXT_WHITE: Color = Color(1.0, 1.0, 1.0, 1.0)
const TEXT_MUTED: Color = Color(0.92, 0.84, 1.0, 0.74)

var _font_bold: Font
var _font_semi: Font

# Telemetry state
var _speed_value: int = 0
var _speed_ratio: float = 0.0
var _tsao_ratio: float = 1.0
var _rank: int = 1
var _total_racers: int = 4
var _progress: float = 0.0
var _zone_name: String = "TESTÍCULOS"
var _race_time: float = 0.0
var _is_boosting: bool = false
var _has_shield: bool = false

var _item_slots: Array[int] = [0, 0, 0]
var _selected_slot: int = 0

var _countdown_text: String = ""
var _toast_text: String = ""
var _toast_color: Color = ACCENT_PINK
var _toast_timer: float = 0.0

var _finished: bool = false
var _finish_rank: int = 1
var _finish_total: int = 4
var _finish_time: float = 0.0
var _restart_rect: Rect2 = Rect2()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_font_bold = load("res://assets/fonts/ChakraPetch-Bold.ttf")
	_font_semi = load("res://assets/fonts/ChakraPetch-SemiBold.ttf")
	queue_redraw()


func setup(_player: Racer2D) -> void:
	queue_redraw()


func update_telemetry(
	speed_val: int,
	speed_rat: float,
	tsao_rat: float,
	rank: int,
	total: int,
	progress: float,
	zone: String,
	elapsed: float,
	boosting: bool,
	has_shield: bool
) -> void:
	_speed_value = speed_val
	_speed_ratio = clampf(speed_rat, 0.0, 1.2)
	_tsao_ratio = clampf(tsao_rat, 0.0, 1.0)
	_rank = rank
	_total_racers = total
	_progress = clampf(progress, 0.0, 1.0)
	_zone_name = zone
	_race_time = elapsed
	_is_boosting = boosting
	_has_shield = has_shield
	queue_redraw()


func update_item_slots(slots: Array[int], selected_index: int) -> void:
	_item_slots = slots.duplicate()
	_selected_slot = selected_index
	queue_redraw()


func set_countdown_text(text: String) -> void:
	_countdown_text = text
	queue_redraw()


func show_toast(text: String, color: Color = ACCENT_PINK) -> void:
	_toast_text = text
	_toast_color = color
	_toast_timer = 1.65
	queue_redraw()


func show_finish_panel(rank: int, total: int, elapsed: float) -> void:
	_finished = true
	_finish_rank = rank
	_finish_total = total
	_finish_time = elapsed
	queue_redraw()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if _finished and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if _restart_rect.has_point(mb.position):
				restart_requested.emit()


func _draw() -> void:
	var vp: Vector2 = size
	if vp.x < 100.0 or vp.y < 100.0:
		return

	_draw_speed_and_tsao_panel(vp)
	_draw_item_hotbar(vp)
	_draw_top_race_strip(vp)
	_draw_controls_hint(vp)

	if _toast_timer > 0.0 and _toast_text != "":
		_draw_toast(vp)

	if _countdown_text != "":
		_draw_countdown(vp)

	if _finished:
		_draw_finish_overlay(vp)


# --- Bottom-Left Isometric Speedometer + Red "Tsão" Stamina Bar ---
func _draw_speed_and_tsao_panel(vp: Vector2) -> void:
	var x: float = 34.0
	var y: float = vp.y - 168.0
	var w: float = 286.0
	var h: float = 128.0
	var skew: float = 26.0
	var tilt: float = -12.0

	# Main dark isometric panel (no outlines, subtle flat extruded lower depth)
	_draw_iso_panel(Rect2(x, y, w, h), skew, tilt, 10.0, PANEL_DARK, PANEL_SHADE)

	# Flat purple/pink top accent strip aligned flush with skewed panel top edge
	var accent_col: Color = ACCENT_PINK if _is_boosting else ACCENT_PURPLE
	var strip_pts := _make_iso_quad(x + skew, y - 5.0, w, 6.0, 1.2, tilt)
	draw_colored_polygon(strip_pts, accent_col)

	# Large white speed number (Google Font)
	var speed_str: String = "%03d" % _speed_value
	draw_string(_font_bold, Vector2(x + 24.0, y + 66.0), speed_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 62, TEXT_WHITE)
	draw_string(_font_semi, Vector2(x + 158.0, y + 48.0), "µm/s", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ACCENT_PINK)
	draw_string(_font_semi, Vector2(x + 158.0, y + 66.0), "TURBO" if _is_boosting else _zone_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, TEXT_MUTED)

	# Speed gauge segmented flat bar (purple -> pink)
	var spd_bar_x: float = x + 22.0
	var spd_bar_y: float = y + 76.0
	var spd_bar_w: float = w - 58.0
	var spd_bar_h: float = 7.0
	var segs: int = 12
	var gap: float = 4.0
	var seg_w: float = (spd_bar_w - gap * float(segs - 1)) / float(segs)
	for i in range(segs):
		var frac: float = float(i + 1) / float(segs)
		var sx: float = spd_bar_x + float(i) * (seg_w + gap)
		var sy: float = spd_bar_y + (tilt * (sx - x) / w)
		var filled: bool = _speed_ratio >= frac * 0.92
		var c: Color = Color(0.20, 0.10, 0.32, 0.7)
		if filled:
			c = ACCENT_PURPLE.lerp(ACCENT_PINK, float(i) / float(segs - 1))
		draw_colored_polygon(_make_iso_quad(sx, sy, seg_w, spd_bar_h, 5.0, -1.0), c)

	# Red "TSÃO" stamina bar inside bottom area
	var tx: float = x + 18.0
	var ty: float = y + 96.0
	var tw: float = w - 54.0
	var th: float = 16.0
	draw_string(_font_bold, Vector2(tx + 2.0, ty - 4.0), "TSÃO", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TSAO_RED_HOT if _is_boosting else TEXT_WHITE)
	var pct_str: String = "%d%%" % int(round(_tsao_ratio * 100.0))
	draw_string(_font_semi, Vector2(tx + tw - 38.0, ty - 4.0), pct_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, TEXT_MUTED)

	draw_colored_polygon(_make_iso_quad(tx, ty + 2.0, tw, th, 9.0, -6.0), TSAO_BG)
	if _tsao_ratio > 0.01:
		var fill_w: float = tw * _tsao_ratio
		var fill_col: Color = TSAO_RED_HOT if _is_boosting else TSAO_RED
		draw_colored_polygon(_make_iso_quad(tx, ty + 2.0, fill_w, th, 9.0, -6.0 * _tsao_ratio), fill_col)

	if _has_shield:
		draw_colored_polygon(_make_iso_quad(x + w - 76.0, y + 14.0, 62.0, 20.0, 8.0, -3.0), ACCENT_PURPLE)
		draw_string(_font_bold, Vector2(x + w - 67.0, y + 28.0), "ESCUDO", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, TEXT_WHITE)


# --- 3-Slot Procedural Isometric Contraceptive Item Hotbar ---
func _draw_item_hotbar(vp: Vector2) -> void:
	var slot_w: float = 82.0
	var slot_h: float = 78.0
	var gap: float = 14.0
	var total_w: float = slot_w * 3.0 + gap * 2.0
	var pad_x: float = 22.0
	var pad_y: float = 18.0
	var start_x: float = (vp.x - total_w) * 0.5
	var start_y: float = vp.y - slot_h - 46.0
	var skew: float = 18.0
	var tilt: float = -10.0

	# Dark flat isometric container behind the 3 slots
	_draw_iso_panel(
		Rect2(start_x - pad_x, start_y - pad_y, total_w + pad_x * 2.0, slot_h + pad_y * 2.0),
		24.0,
		tilt,
		10.0,
		PANEL_DARK,
		PANEL_SHADE
	)

	draw_string(_font_semi, Vector2(start_x - 2.0, start_y - 24.0), "ITENS  •  [E] USAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, TEXT_MUTED)

	for i in range(3):
		var sx: float = start_x + float(i) * (slot_w + gap)
		var sy: float = start_y + tilt * (float(i) / 2.0)
		var is_selected: bool = (i == _selected_slot)
		var slot_col: Color = SLOT_PURPLE_ACTIVE if is_selected else SLOT_PURPLE

		# Semi-transparent purple isometric slot (NO outline!)
		draw_colored_polygon(_make_iso_quad(sx, sy, slot_w, slot_h, skew, -5.0), slot_col)

		# Flat pink selection bar under active slot (no outline)
		if is_selected:
			draw_colored_polygon(_make_iso_quad(sx - 2.0, sy + slot_h + 2.0, slot_w - 4.0, 5.0, 4.0, -5.0), ACCENT_PINK)

		# Slot key badge (1 / 2 / 3)
		draw_string(_font_bold, Vector2(sx + 10.0, sy + 20.0), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TEXT_WHITE if is_selected else TEXT_MUTED)

		# Solid filled purple icon (zero thin lines)
		var item_id: int = _item_slots[i] if i < _item_slots.size() else ItemDefinition.ItemType.NONE
		var center := Vector2(sx + slot_w * 0.5 - 4.0, sy + slot_h * 0.52)
		if item_id != ItemDefinition.ItemType.NONE:
			_draw_item_icon_filled(center, item_id)


func _draw_item_icon_filled(center: Vector2, item_id: int) -> void:
	match item_id:
		ItemDefinition.ItemType.PILL:
			# Thick tilted capsule pill split in two solid purple hues (no thin lines)
			var dir := Vector2(0.82, -0.57).normalized()
			var p1: Vector2 = center - dir * 13.0
			var p2: Vector2 = center + dir * 13.0
			draw_line(p1, center, ICON_PURPLE_DARK, 20.0, true)
			draw_circle(p1, 10.0, ICON_PURPLE_DARK)
			draw_line(center, p2, ICON_PURPLE_LIGHT, 20.0, true)
			draw_circle(p2, 10.0, ICON_PURPLE_LIGHT)

		ItemDefinition.ItemType.IUD:
			# Chunky solid filled purple T-shape silhouette (DIU)
			var bar := PackedVector2Array([
				center + Vector2(-21.0, -16.0),
				center + Vector2(21.0, -19.0),
				center + Vector2(20.0, -8.0),
				center + Vector2(-22.0, -5.0),
			])
			var stem := PackedVector2Array([
				center + Vector2(-5.5, -8.0),
				center + Vector2(5.5, -9.0),
				center + Vector2(4.0, 20.0),
				center + Vector2(-7.0, 21.0),
			])
			draw_colored_polygon(stem, ICON_PURPLE_DARK)
			draw_colored_polygon(bar, ICON_PURPLE_LIGHT)
			draw_circle(center + Vector2(-21.0, -11.0), 5.5, ICON_PURPLE_LIGHT)
			draw_circle(center + Vector2(20.5, -13.5), 5.5, ICON_PURPLE_LIGHT)

		ItemDefinition.ItemType.CONDOM:
			# Chunky solid filled purple condom dome + thick flat base ring
			var dome := PackedVector2Array([
				center + Vector2(-15.0, 12.0),
				center + Vector2(-13.0, -8.0),
				center + Vector2(-6.0, -18.0),
				center + Vector2(0.0, -23.0),
				center + Vector2(6.0, -18.0),
				center + Vector2(13.0, -8.0),
				center + Vector2(15.0, 12.0),
			])
			draw_colored_polygon(dome, ICON_PURPLE_LIGHT)
			draw_circle(center + Vector2(0.0, -21.0), 5.2, ICON_PURPLE_LIGHT)
			var rim := PackedVector2Array([
				center + Vector2(-19.0, 9.0),
				center + Vector2(19.0, 7.0),
				center + Vector2(18.0, 18.0),
				center + Vector2(-20.0, 20.0),
			])
			draw_colored_polygon(rim, ICON_PURPLE_DARK)


# --- Top Minimal Isometric Race Progress & Position Strip ---
func _draw_top_race_strip(vp: Vector2) -> void:
	# Left badge: Rank & Timer
	_draw_iso_panel(Rect2(34.0, 28.0, 198.0, 68.0), 18.0, -8.0, 7.0, PANEL_DARK, PANEL_SHADE)
	var rank_str: String = "%dº" % _rank
	draw_string(_font_bold, Vector2(54.0, 74.0), rank_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 42, ACCENT_PINK if _rank == 1 else TEXT_WHITE)
	draw_string(_font_semi, Vector2(106.0, 56.0), "/ %d" % _total_racers, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, TEXT_MUTED)
	draw_string(_font_semi, Vector2(106.0, 76.0), _format_time(_race_time), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, TEXT_WHITE)

	# Right strip: Track progress (Testículos -> Útero)
	var bar_w: float = 340.0
	var px: float = vp.x - bar_w - 42.0
	var py: float = 28.0
	_draw_iso_panel(Rect2(px, py, bar_w, 60.0), 18.0, -8.0, 7.0, PANEL_DARK, PANEL_SHADE)
	draw_string(_font_bold, Vector2(px + 20.0, py + 28.0), _zone_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, TEXT_WHITE)
	draw_string(_font_semi, Vector2(px + bar_w - 76.0, py + 24.0), "ÚTERO", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ACCENT_PINK)

	var tr_x: float = px + 20.0
	var tr_y: float = py + 38.0
	var tr_w: float = bar_w - 48.0
	draw_colored_polygon(_make_iso_quad(tr_x, tr_y, tr_w, 9.0, 6.0, -5.0), Color(0.22, 0.10, 0.34, 0.85))
	if _progress > 0.005:
		draw_colored_polygon(_make_iso_quad(tr_x, tr_y, tr_w * _progress, 9.0, 6.0, -5.0 * _progress), ACCENT_PURPLE.lerp(ACCENT_PINK, _progress))


func _draw_controls_hint(vp: Vector2) -> void:
	var x: float = vp.x - 280.0
	var y: float = vp.y - 38.0
	draw_string(_font_semi, Vector2(x, y), "WASD • SHIFT DRIFT • ESPAÇO TSÃO • E ITEM • R RESET", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 1.0, 1.0, 0.56))


func _draw_toast(vp: Vector2) -> void:
	var alpha: float = clampf(_toast_timer / 0.45, 0.0, 1.0)
	var w: float = 280.0
	var x: float = (vp.x - w) * 0.5
	var y: float = 112.0
	var bg := Color(PANEL_DARK.r, PANEL_DARK.g, PANEL_DARK.b, PANEL_DARK.a * alpha)
	_draw_iso_panel(Rect2(x, y, w, 44.0), 16.0, -6.0, 5.0, bg, Color(PANEL_SHADE.r, PANEL_SHADE.g, PANEL_SHADE.b, PANEL_SHADE.a * alpha))
	draw_string(_font_bold, Vector2(x, y + 29.0), _toast_text, HORIZONTAL_ALIGNMENT_CENTER, w, 19, Color(_toast_color.r, _toast_color.g, _toast_color.b, alpha))


func _draw_countdown(vp: Vector2) -> void:
	var w: float = 220.0
	var x: float = (vp.x - w) * 0.5
	var y: float = vp.y * 0.32
	_draw_iso_panel(Rect2(x, y, w, 116.0), 22.0, -10.0, 10.0, PANEL_DARK, PANEL_SHADE)
	draw_string(_font_bold, Vector2(x, y + 78.0), _countdown_text, HORIZONTAL_ALIGNMENT_CENTER, w, 72, ACCENT_PINK if _countdown_text == "VAI!" else TEXT_WHITE)


func _draw_finish_overlay(vp: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.03, 0.01, 0.06, 0.62))
	var w: float = 440.0
	var h: float = 250.0
	var x: float = (vp.x - w) * 0.5
	var y: float = (vp.y - h) * 0.5
	_draw_iso_panel(Rect2(x, y, w, h), 28.0, -12.0, 14.0, PANEL_DARK, PANEL_SHADE)
	draw_colored_polygon(_make_iso_quad(x + 28.0, y - 5.0, w, 7.0, 1.4, -12.0), ACCENT_PINK)

	draw_string(_font_bold, Vector2(x, y + 54.0), "CHEGADA NO ÚTERO!", HORIZONTAL_ALIGNMENT_CENTER, w, 30, TEXT_WHITE)
	draw_string(_font_bold, Vector2(x, y + 120.0), "%dº LUGAR" % _finish_rank, HORIZONTAL_ALIGNMENT_CENTER, w, 54, ACCENT_PINK)
	draw_string(_font_semi, Vector2(x, y + 154.0), "TEMPO  %s   •   %d/%d" % [_format_time(_finish_time), _finish_rank, _finish_total], HORIZONTAL_ALIGNMENT_CENTER, w, 18, TEXT_MUTED)

	var btn_w: float = 240.0
	var btn_h: float = 48.0
	var bx: float = x + (w - btn_w) * 0.5
	var by: float = y + 178.0
	_restart_rect = Rect2(bx, by, btn_w, btn_h)
	draw_colored_polygon(_make_iso_quad(bx, by, btn_w, btn_h, 14.0, -5.0), ACCENT_PURPLE)
	draw_string(_font_bold, Vector2(bx, by + 31.0), "CORRER DE NOVO", HORIZONTAL_ALIGNMENT_CENTER, btn_w, 20, TEXT_WHITE)


# --- Geometry helpers for flat skewed isometric panels ---
func _make_iso_quad(x: float, y: float, w: float, h: float, skew_x: float, tilt_y: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(x + skew_x, y),
		Vector2(x + w + skew_x, y + tilt_y),
		Vector2(x + w, y + h + tilt_y),
		Vector2(x, y + h),
	])


func _draw_iso_panel(rect: Rect2, skew_x: float, tilt_y: float, depth: float, top_col: Color, shade_col: Color) -> void:
	# Flat isometric bottom depth block (gives 3D-like stylized slant without any outlines)
	var shade_pts := _make_iso_quad(rect.position.x - depth * 0.4, rect.position.y + depth, rect.size.x, rect.size.y, skew_x, tilt_y)
	draw_colored_polygon(shade_pts, shade_col)
	var top_pts := _make_iso_quad(rect.position.x, rect.position.y, rect.size.x, rect.size.y, skew_x, tilt_y)
	draw_colored_polygon(top_pts, top_col)


func _format_time(t: float) -> String:
	var mins: int = int(t) / 60
	var secs: float = fmod(t, 60.0)
	return "%02d:%05.2f" % [mins, secs]
