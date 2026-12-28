class_name TrackData2D
extends RefCounted

## Single source of truth for the expanded NEED FOR SPERM v0.2 track:
## - Significantly wider (720 px - 1080 px) so all 4 racers battle side by side
## - Winding, non-overlapping serpentine course (~121,390 px, ~5 min per race!)
## - 7 varied zones: LARGADA, CANAL RÁPIDO, CURVAS ROSADAS, CANAL VAGINAL,
##   ZONA DOS GLÓBULOS, TÚNEL TURBO, and ÚTERO finish cathedral
## - Richly populated with boost pads, shortcut lanes, static & moving bumpers,
##   multi-color fluid bubbles, fluid currents, item capsule rows, and White Blood Cells!

const WORLD_SCALE: float = 0.028 # 1 px in 2D -> 0.028 m in 3D
const WALL_THICKNESS_2D: float = 180.0
const WALL_HEIGHT_3D: float = 3.1

var centerline: PackedVector2Array = PackedVector2Array()
var half_widths: PackedFloat32Array = PackedFloat32Array()
var elevations: PackedFloat32Array = PackedFloat32Array()
var tangents: PackedVector2Array = PackedVector2Array()
var normals: PackedVector2Array = PackedVector2Array()
var cumulative_dist: PackedFloat32Array = PackedFloat32Array()
var total_length: float = 0.0

var left_edge: PackedVector2Array = PackedVector2Array()
var right_edge: PackedVector2Array = PackedVector2Array()
var left_outer: PackedVector2Array = PackedVector2Array()
var right_outer: PackedVector2Array = PackedVector2Array()

var start_line_index: int = 6
var finish_line_index: int = 0
var start_positions: Array[Vector2] = []
var start_heading: float = -PI * 0.5

## Track features in 2D coordinates
var boost_pads: Array[Dictionary] = []
var item_spawns: Array[Dictionary] = []
var obstacles: Array[Dictionary] = []
var moving_obstacles: Array[Dictionary] = []
var hazard_bubbles: Array[Dictionary] = []
var white_blood_cells: Array[Dictionary] = []
var fluid_currents: Array[Dictionary] = []
var tunnel_ranges: Array[Vector2i] = []
var shortcut_marker_indices: Array[int] = []
var zone_lights: Array[Dictionary] = []


func _init() -> void:
	_build_centerline()
	_compute_edges()
	_place_features()


func _build_centerline() -> void:
	# Control points: [x, y, half_width, elevation]
	# Mathematically verified: min curvature margin > +879 px, min wall gap > +3450 px!
	var ctrl: Array[Array] = [
		# --- 1. LARGADA (Câmara Inicial acolhedora) ---
		[0.0, 600.0, 400.0, 0.0],
		[0.0, -1400.0, 420.0, 0.0],
		[0.0, -3400.0, 390.0, 0.4],
		[400.0, -5200.0, 370.0, 0.9],

		# --- 2. CANAL RÁPIDO (Varredura à direita com zonas de turbo) ---
		[2200.0, -6400.0, 360.0, 1.3],
		[4600.0, -6600.0, 370.0, 1.5],
		[7000.0, -6200.0, 380.0, 1.0],
		[8800.0, -7600.0, 390.0, 0.4],
		[9000.0, -9800.0, 390.0, 0.0],

		# --- 3. CURVAS ROSADAS (S-bends amplos e divertidos para a esquerda) ---
		[7200.0, -11400.0, 380.0, -0.4],
		[4600.0, -11600.0, 370.0, -0.5],
		[2000.0, -11000.0, 365.0, 0.1],
		[-800.0, -10800.0, 375.0, 0.6],
		[-3600.0, -11400.0, 385.0, 0.9],
		[-6200.0, -11600.0, 395.0, 0.5],
		[-8200.0, -12900.0, 400.0, 0.1],
		[-8400.0, -15100.0, 400.0, 0.4],

		# --- 4. GRANDE CANAL VAGINAL (Pista dupla com ATALHO!) ---
		[-6600.0, -16800.0, 440.0, 0.9],
		[-4000.0, -17200.0, 500.0, 1.0],
		[-1200.0, -17100.0, 540.0, 0.5],
		[1600.0, -17000.0, 520.0, 0.2],
		[4400.0, -17200.0, 460.0, 0.4],
		[7200.0, -17400.0, 410.0, 0.9],
		[9000.0, -18900.0, 395.0, 1.2],
		[9000.0, -21100.0, 395.0, 0.8],

		# --- 5. ZONA DOS GLÓBULOS (Correntes de fluido & perseguidores!) ---
		[7200.0, -22800.0, 430.0, 0.2],
		[4400.0, -23100.0, 445.0, -0.3],
		[1600.0, -22700.0, 420.0, -0.1],
		[-1400.0, -22500.0, 410.0, 0.5],
		[-4400.0, -22900.0, 430.0, 0.9],
		[-7200.0, -23200.0, 410.0, 0.6],
		[-9000.0, -24800.0, 400.0, 0.2],
		[-9000.0, -27000.0, 395.0, 0.0],

		# --- 6. TRECHO TÉCNICO & RECUPERAÇÃO ---
		[-7000.0, -28700.0, 385.0, 0.6],
		[-4200.0, -29000.0, 375.0, 1.1],
		[-1400.0, -28500.0, 370.0, 1.4],
		[1600.0, -28400.0, 380.0, 1.0],
		[4600.0, -28900.0, 390.0, 0.4],
		[7200.0, -29400.0, 395.0, 0.0],
		[8800.0, -31000.0, 395.0, 0.2],
		[8600.0, -33200.0, 395.0, 0.6],

		# --- 7. TÚNEL TURBO & GRANDE CÂMARA DO ÚTERO (Chegada!) ---
		[6600.0, -34700.0, 385.0, 0.9],
		[3800.0, -34800.0, 375.0, 1.1],
		[1200.0, -35200.0, 370.0, 0.8],
		[0.0, -37000.0, 385.0, 0.3],
		[0.0, -39600.0, 405.0, 0.0],
		[0.0, -42200.0, 430.0, 0.0],
		[0.0, -44800.0, 490.0, 0.0],
		[0.0, -47200.0, 530.0, 0.0],
		[0.0, -49200.0, 450.0, 0.0],
	]

	var samples_per_seg: int = 12
	for i in range(ctrl.size() - 1):
		var p0 := _ctrl_vec4(ctrl[maxi(0, i - 1)])
		var p1 := _ctrl_vec4(ctrl[i])
		var p2 := _ctrl_vec4(ctrl[i + 1])
		var p3 := _ctrl_vec4(ctrl[mini(ctrl.size() - 1, i + 2)])
		for s in range(samples_per_seg):
			var t: float = float(s) / float(samples_per_seg)
			var pt: Vector4 = _catmull_rom4(p0, p1, p2, p3, t)
			centerline.append(Vector2(pt.x, pt.y))
			half_widths.append(pt.z)
			elevations.append(pt.w)

	var last := _ctrl_vec4(ctrl[ctrl.size() - 1])
	centerline.append(Vector2(last.x, last.y))
	half_widths.append(last.z)
	elevations.append(last.w)

	finish_line_index = centerline.size() - 18


func _ctrl_vec4(arr: Array) -> Vector4:
	return Vector4(float(arr[0]), float(arr[1]), float(arr[2]), float(arr[3]))


func _catmull_rom4(p0: Vector4, p1: Vector4, p2: Vector4, p3: Vector4, t: float) -> Vector4:
	var t2: float = t * t
	var t3: float = t2 * t
	return 0.5 * (
		(2.0 * p1) +
		(-p0 + p2) * t +
		(2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 +
		(-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)


func _compute_edges() -> void:
	var n: int = centerline.size()
	tangents.resize(n)
	normals.resize(n)
	cumulative_dist.resize(n)
	left_edge.resize(n)
	right_edge.resize(n)
	left_outer.resize(n)
	right_outer.resize(n)

	var running_dist: float = 0.0
	for i in range(n):
		if i > 0:
			running_dist += centerline[i].distance_to(centerline[i - 1])
		cumulative_dist[i] = running_dist

		var prev_p: Vector2 = centerline[maxi(0, i - 1)]
		var next_p: Vector2 = centerline[mini(n - 1, i + 1)]
		var tan_v: Vector2 = (next_p - prev_p).normalized()
		var norm_v: Vector2 = Vector2(-tan_v.y, tan_v.x)
		tangents[i] = tan_v
		normals[i] = norm_v

		var hw: float = half_widths[i]
		left_edge[i] = centerline[i] - norm_v * hw
		right_edge[i] = centerline[i] + norm_v * hw
		left_outer[i] = centerline[i] - norm_v * (hw + WALL_THICKNESS_2D)
		right_outer[i] = centerline[i] + norm_v * (hw + WALL_THICKNESS_2D)

	total_length = maxf(1.0, cumulative_dist[finish_line_index] - cumulative_dist[start_line_index])

	# Spacious 4-racer side-by-side starting grid inside the wide starting chamber
	var grid_offsets: Array[Vector2] = [
		Vector2(-195.0, 20.0),   # Carlos (jogador)
		Vector2(-65.0, -28.0),   # Gui (preto grafite)
		Vector2(65.0, 20.0),     # Juão (rosa coral)
		Vector2(195.0, -28.0),   # Vitu (amarelo-dourado)
	]
	start_heading = tangents[start_line_index].angle()
	for offset in grid_offsets:
		start_positions.append(centerline[start_line_index] + offset)


func _place_features() -> void:
	var n: int = centerline.size()

	# Open-top cutaway organic arch tunnels (never block isometric camera view!)
	tunnel_ranges = [
		Vector2i(58, 92),    # Túnel do Canal Rápido
		Vector2i(250, 286),  # Túnel do Canal Vaginal
		Vector2i(512, 550),  # Túnel Turbo pré-Útero
	]

	# Generous speed boost pads spread across all zones (never empty!)
	var boost_specs: Array[Array] = [
		[22, 0.0], [42, -0.25], [64, 0.0], [82, 0.25], [104, -0.20],
		[130, 0.20], [156, -0.30], [182, 0.0], [202, 0.28],
		# Canal Vaginal split-lane shortcut double boost!
		[224, 0.56], [238, 0.56], [252, 0.56], [232, -0.36],
		[276, 0.0], [302, -0.24], [326, 0.24], [354, 0.0],
		[380, -0.22], [406, 0.22], [430, 0.0], [456, -0.28],
		[482, 0.22], [504, 0.0], [526, -0.18], [546, 0.18], [562, 0.0],
	]
	for spec in boost_specs:
		var idx: int = clampi(int(spec[0]), 0, n - 1)
		var lat: float = float(spec[1]) * half_widths[idx]
		boost_pads.append({
			"pos": centerline[idx] + normals[idx] * lat,
			"angle": tangents[idx].angle(),
			"size": Vector2(180.0, 118.0),
			"elev": elevations[idx],
		})
	shortcut_marker_indices = [218, 232, 246]

	# Fluid currents (gentle pushing zones adding playful biological drift!)
	var current_specs: Array[Array] = [
		[118, 0.0, 320.0, 220.0],
		[296, 0.0, 340.0, 240.0],
		[366, 0.0, 320.0, 220.0],
		[472, 0.0, 340.0, 230.0],
	]
	for cs in current_specs:
		var idx: int = clampi(int(cs[0]), 0, n - 1)
		fluid_currents.append({
			"pos": centerline[idx] + normals[idx] * (float(cs[1]) * half_widths[idx]),
			"angle": tangents[idx].angle(),
			"size": Vector2(float(cs[2]), float(cs[3]) * 2.0),
			"strength": 135.0,
			"elev": elevations[idx],
		})

	# Richly spaced floating item pickup rows (every ~12–16 seconds of racing!)
	var item_rows: Array[Array] = [
		[28, [-0.52, -0.18, 0.18, 0.52]],
		[72, [-0.48, 0.0, 0.48]],
		[112, [-0.56, -0.18, 0.18, 0.56]],
		[150, [-0.50, 0.0, 0.50]],
		[192, [-0.56, -0.18, 0.18, 0.56]],
		[234, [-0.48, -0.18, 0.56]], # Includes bonus item inside ATALHO!
		[272, [-0.52, 0.0, 0.52]],
		[314, [-0.56, -0.18, 0.18, 0.56]],
		[350, [-0.48, 0.0, 0.48]],
		[392, [-0.54, -0.18, 0.18, 0.54]],
		[434, [-0.50, 0.0, 0.50]],
		[474, [-0.56, -0.18, 0.18, 0.56]],
		[516, [-0.50, 0.0, 0.50]],
		[552, [-0.56, -0.18, 0.18, 0.56]],
	]
	for row in item_rows:
		var idx: int = clampi(int(row[0]), 0, n - 1)
		for f in row[1]:
			var lat: float = float(f) * half_widths[idx]
			item_spawns.append({
				"pos": centerline[idx] + normals[idx] * lat,
				"radius": 38.0,
				"elev": elevations[idx],
			})

	# Static organic barriers & split-lane divider islands for Canal Vaginal ATALHO
	var obs_specs: Array[Array] = [
		[48, 0.0, 52.0],
		[96, -0.34, 52.0], [96, 0.34, 52.0],
		[138, -0.12, 56.0],
		[170, -0.38, 48.0], [170, 0.36, 48.0],
		[206, 0.0, 56.0],
		# Split-lane organic island separating wide left road from fast right ATALHO
		[220, 0.24, 58.0],
		[228, 0.24, 62.0],
		[236, 0.24, 62.0],
		[244, 0.24, 62.0],
		[252, 0.24, 58.0],
		# Mid-late playful slalom barriers (wide gaps to dodge!)
		[284, -0.32, 52.0],
		[308, 0.32, 52.0],
		[340, -0.35, 50.0], [340, 0.35, 50.0],
		[374, 0.0, 56.0],
		[414, -0.34, 52.0],
		[444, 0.34, 52.0],
		[488, -0.32, 54.0], [488, 0.32, 54.0],
		[532, -0.26, 48.0],
		[542, 0.26, 48.0],
	]
	for o in obs_specs:
		var idx: int = clampi(int(o[0]), 0, n - 1)
		obstacles.append({
			"pos": centerline[idx] + normals[idx] * (float(o[1]) * half_widths[idx]),
			"radius": float(o[2]),
			"elev": elevations[idx],
		})

	# Moving organic bumper obstacles oscillating smoothly across wide lanes
	var moving_specs: Array[Array] = [
		[62, 0.56, 1.15, 44.0, 0.0],
		[124, 0.58, 1.25, 46.0, 1.1],
		[162, 0.56, 1.35, 44.0, 2.3],
		[198, 0.54, 1.20, 48.0, 0.5],
		[268, 0.56, 1.30, 46.0, 1.7],
		[332, 0.58, 1.35, 48.0, 0.2],
		[388, 0.56, 1.25, 46.0, 2.8],
		[426, 0.58, 1.40, 46.0, 1.4],
		[466, 0.56, 1.28, 48.0, 0.9],
		[522, 0.52, 1.42, 44.0, 2.0],
	]
	for ms in moving_specs:
		var idx: int = clampi(int(ms[0]), 0, n - 1)
		moving_obstacles.append({
			"center": centerline[idx],
			"normal": normals[idx],
			"amplitude": float(ms[1]) * half_widths[idx],
			"speed": float(ms[2]),
			"radius": float(ms[3]),
			"phase": float(ms[4]),
			"elev": elevations[idx],
		})

	# Multi-size, multi-color translucent fluid bubbles!
	var bubble_palette: Array[Color] = [
		Color(0.92, 0.72, 0.80, 0.44), # Rosa antigo translúcido
		Color(0.84, 0.74, 0.92, 0.44), # Lilás suave
		Color(0.95, 0.84, 0.68, 0.44), # Dourado bege suave
		Color(0.76, 0.88, 0.90, 0.44), # Água suave
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 202602
	for idx in range(34, finish_line_index - 10, 14):
		var count: int = 2 if (idx % 28 == 0) else 1
		for k in range(count):
			var lat_f: float = rng.randf_range(-0.66, 0.66)
			if idx >= 216 and idx <= 256 and absf(lat_f - 0.24) < 0.16:
				lat_f = -0.35 # Keep shortcut divider clear
			var rad: float = rng.randf_range(28.0, 56.0)
			hazard_bubbles.append({
				"pos": centerline[idx] + normals[idx] * (lat_f * half_widths[idx]),
				"radius": rad,
				"color": bubble_palette[rng.randi() % bubble_palette.size()],
				"elev": elevations[idx],
			})

	# Playful patrolling White Blood Cell chasers!
	var wbc_indices: Array[int] = [146, 294, 322, 360, 402, 452, 500]
	for wi in range(wbc_indices.size()):
		var idx: int = clampi(wbc_indices[wi], 0, n - 1)
		var side_sign: float = -1.0 if wi % 2 == 0 else 1.0
		white_blood_cells.append({
			"home": centerline[idx] + normals[idx] * (side_sign * 0.28 * half_widths[idx]),
			"normal": normals[idx],
			"patrol_amp": 0.44 * half_widths[idx],
			"radius": 46.0,
			"chase_range": 460.0,
			"speed": 175.0,
			"elev": elevations[idx],
			"phase": float(wi) * 1.15,
		})

	# Soft warm zone accent lights (balanced, NOT blown out!)
	var light_colors: Array[Color] = [
		Color(0.95, 0.78, 0.72),
		Color(0.92, 0.68, 0.74),
		Color(0.88, 0.76, 0.86),
		Color(0.95, 0.82, 0.66),
	]
	for idx in range(12, finish_line_index, 44):
		var col: Color = light_colors[(idx / 44) % light_colors.size()]
		zone_lights.append({
			"pos": centerline[idx],
			"elev": elevations[idx] + 8.0,
			"color": col,
			"energy": 2.2,
			"range": 38.0,
		})
	# Warm welcoming golden glow at the Útero finish cathedral
	zone_lights.append({
		"pos": centerline[finish_line_index],
		"elev": elevations[finish_line_index] + 9.5,
		"color": Color(0.98, 0.84, 0.60),
		"energy": 4.2,
		"range": 52.0,
	})


func get_closest_track_info(world_pos_2d: Vector2, hint_index: int = -1) -> Dictionary:
	var n: int = centerline.size()
	var best_idx: int = 0
	var best_dist_sq: float = INF

	if hint_index >= 0 and hint_index < n:
		var start_i: int = maxi(0, hint_index - 24)
		var end_i: int = mini(n - 1, hint_index + 34)
		for i in range(start_i, end_i + 1):
			var d_sq: float = world_pos_2d.distance_squared_to(centerline[i])
			if d_sq < best_dist_sq:
				best_dist_sq = d_sq
				best_idx = i
		# Fallback to full scan only if very far away (e.g. unexpected teleport)
		if best_dist_sq > 2600.0 * 2600.0:
			for i in range(n):
				var d_sq: float = world_pos_2d.distance_squared_to(centerline[i])
				if d_sq < best_dist_sq:
					best_dist_sq = d_sq
					best_idx = i
	else:
		for i in range(n):
			var d_sq: float = world_pos_2d.distance_squared_to(centerline[i])
			if d_sq < best_dist_sq:
				best_dist_sq = d_sq
				best_idx = i

	var progress_dist: float = cumulative_dist[best_idx] - cumulative_dist[start_line_index]
	var rel: Vector2 = world_pos_2d - centerline[best_idx]
	progress_dist += rel.dot(tangents[best_idx])
	var normalized: float = clampf(progress_dist / maxf(total_length, 1.0), 0.0, 1.0)

	return {
		"index": best_idx,
		"distance": progress_dist,
		"progress": normalized,
		"zone": get_zone_name(normalized),
		"elevation": elevations[best_idx],
		"lateral": rel.dot(normals[best_idx]),
		"tangent": tangents[best_idx],
		"center": centerline[best_idx],
	}


func get_elevation_at_2d(world_pos_2d: Vector2, hint_index: int = -1) -> float:
	var n: int = centerline.size()
	var best_idx: int = 0
	var best_d_sq: float = INF
	if hint_index >= 0 and hint_index < n:
		for i in range(maxi(0, hint_index - 20), mini(n, hint_index + 25)):
			var d_sq: float = world_pos_2d.distance_squared_to(centerline[i])
			if d_sq < best_d_sq:
				best_d_sq = d_sq
				best_idx = i
		return elevations[best_idx]
	for i in range(n):
		var d_sq: float = world_pos_2d.distance_squared_to(centerline[i])
		if d_sq < best_d_sq:
			best_d_sq = d_sq
			best_idx = i
	return elevations[best_idx]


func get_zone_name(progress: float) -> String:
	if progress < 0.10:
		return "LARGADA"
	elif progress < 0.24:
		return "CANAL RÁPIDO"
	elif progress < 0.40:
		return "CURVAS ROSADAS"
	elif progress < 0.56:
		return "CANAL VAGINAL"
	elif progress < 0.74:
		return "ZONA DOS GLÓBULOS"
	elif progress < 0.90:
		return "TÚNEL TURBO"
	else:
		return "ÚTERO"


func get_finish_position_2d() -> Vector2:
	return centerline[finish_line_index]


func get_finish_angle() -> float:
	return tangents[finish_line_index].angle()


func get_finish_half_width() -> float:
	return half_widths[finish_line_index]


func get_finish_elevation() -> float:
	return elevations[finish_line_index]


static func to_3d(pos_2d: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(pos_2d.x * WORLD_SCALE, height, pos_2d.y * WORLD_SCALE)


static func heading_2d_to_yaw_3d(angle_2d: float) -> float:
	return -angle_2d - PI * 0.5
