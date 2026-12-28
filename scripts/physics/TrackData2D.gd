class_name TrackData2D
extends RefCounted

## Single source of truth for the expanded NEED FOR SPERM 2.5D track (~2x longer).
## Preserves rock-solid 2D physics collision while adding smooth 3D elevation,
## tunnels, split-lane shortcut islands, moving organic obstacles, hazard bubbles,
## boost pads, and glowing biological capsule item spawns.

const WORLD_SCALE: float = 0.028 # 1 px in 2D -> 0.028 m in 3D
const WALL_THICKNESS_2D: float = 150.0
const WALL_HEIGHT_3D: float = 3.2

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

var start_line_index: int = 4
var finish_line_index: int = 0
var start_positions: Array[Vector2] = []
var start_heading: float = -PI * 0.5

## Track features in 2D coordinates
var boost_pads: Array[Dictionary] = []
var item_spawns: Array[Dictionary] = []
var obstacles: Array[Dictionary] = []
var moving_obstacles: Array[Dictionary] = []
var hazard_bubbles: Array[Dictionary] = []
var tunnel_ranges: Array[Vector2i] = []
var shortcut_marker_indices: Array[int] = []
var zone_lights: Array[Dictionary] = []


func _init() -> void:
	_build_centerline()
	_compute_edges()
	_place_features()


func _build_centerline() -> void:
	# Control points: x, y, half_width, elevation (3D visual height offset)
	# Carefully spaced curve radii > half_width so walls never pinch or fold.
	var ctrl: Array[Array] = [
		# --- 1. LARGADA (Câmara Inicial Quente Coral) ---
		[0.0, 260.0, 240.0, 0.0],
		[0.0, -140.0, 260.0, 0.0],
		[0.0, -680.0, 250.0, 0.2],
		[0.0, -1240.0, 200.0, 0.6],

		# --- 2. RETA VELOZ & TÚNEL DE ACELERAÇÃO ---
		[0.0, -1900.0, 178.0, 1.2],
		[180.0, -2580.0, 175.0, 1.6],
		[620.0, -3200.0, 180.0, 1.2],
		[920.0, -3900.0, 185.0, 0.4],

		# --- 3. CURVAS ROSADAS (S-bends elaborados e abertos) ---
		[640.0, -4620.0, 210.0, -0.3],
		[40.0, -5180.0, 215.0, -0.6],
		[-620.0, -5680.0, 205.0, -0.2],
		[-880.0, -6380.0, 210.0, 0.5],
		[-460.0, -7080.0, 235.0, 1.0],

		# --- 4. GRANDE CANAL VAGINAL (Atalho & Caminhos Alternativos!) ---
		[120.0, -7680.0, 290.0, 1.1],
		[420.0, -8380.0, 345.0, 0.6],
		[460.0, -9180.0, 360.0, 0.2],
		[220.0, -9960.0, 340.0, 0.4],
		[-220.0, -10680.0, 290.0, 0.8],

		# --- 5. CURVA DUPLA DO TURBO & TÚNEL DE PRESSÃO ---
		[-540.0, -11380.0, 220.0, 1.3],
		[-380.0, -12120.0, 205.0, 1.5],
		[180.0, -12760.0, 205.0, 0.9],
		[460.0, -13480.0, 215.0, 0.3],
		[220.0, -14220.0, 235.0, 0.0],

		# --- 6. RETA FINAL & GRANDE CÂMARA DO ÚTERO (Chegada!) ---
		[0.0, -14920.0, 290.0, 0.0],
		[0.0, -15560.0, 365.0, 0.0],
		[0.0, -16220.0, 390.0, 0.0],
		[0.0, -16780.0, 330.0, 0.0],
	]

	var samples_per_seg: int = 10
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

	finish_line_index = centerline.size() - 14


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

	total_length = cumulative_dist[finish_line_index]

	# Starting grid for the 4 mascot racers inside the warm starting chamber
	var grid_offsets: Array[Vector2] = [
		Vector2(-108.0, 26.0),
		Vector2(-36.0, -32.0),
		Vector2(36.0, 26.0),
		Vector2(108.0, -32.0),
	]
	start_heading = tangents[start_line_index].angle()
	for offset in grid_offsets:
		start_positions.append(centerline[start_line_index] + offset)


func _place_features() -> void:
	var n: int = centerline.size()

	# Arched organic tunnels along exciting sections
	tunnel_ranges = [
		Vector2i(32, 66),    # Túnel Coral de Aceleração
		Vector2i(178, 214),  # Túnel de Pressão pré-Útero
	]

	# Speed boost pads (including 2 consecutive pads on the Canal Vaginal ATALHO!)
	var boost_specs: Array[Array] = [
		[18, 0.0],
		[38, 0.0],
		[56, -0.24],
		[78, 0.22],
		[100, -0.20],
		[122, 0.0],
		[144, 0.62], # Shortcut lane entry boost!
		[156, 0.62], # Shortcut lane exit boost!
		[148, -0.35],
		[170, 0.0],
		[190, -0.18],
		[208, 0.16],
		[228, 0.0],
	]
	for spec in boost_specs:
		var idx: int = clampi(int(spec[0]), 0, n - 1)
		var lat: float = float(spec[1]) * half_widths[idx]
		boost_pads.append({
			"pos": centerline[idx] + normals[idx] * lat,
			"angle": tangents[idx].angle(),
			"size": Vector2(130.0, 82.0),
			"elev": elevations[idx],
		})
	shortcut_marker_indices = [142, 150, 158]

	# Floating capsule item pickup rows spread throughout the longer course
	var item_rows: Array[Array] = [
		[26, [-0.52, 0.0, 0.52]],
		[58, [-0.46, 0.0, 0.46]],
		[88, [-0.54, 0.0, 0.54]],
		[118, [-0.58, -0.2, 0.2, 0.58]],
		[146, [-0.48, -0.16, 0.62]], # Includes bonus capsule in shortcut!
		[168, [-0.52, 0.0, 0.52]],
		[196, [-0.48, 0.0, 0.48]],
		[220, [-0.56, -0.18, 0.18, 0.56]],
	]
	for row in item_rows:
		var idx: int = clampi(int(row[0]), 0, n - 1)
		for f in row[1]:
			var lat: float = float(f) * half_widths[idx]
			item_spawns.append({
				"pos": centerline[idx] + normals[idx] * lat,
				"radius": 32.0,
				"elev": elevations[idx],
			})

	# Static organic barriers + split-lane islands defining the Canal Vaginal ATALHO
	var obs_specs: Array[Array] = [
		[74, 0.0, 44.0],
		[108, -0.32, 42.0],
		[108, 0.34, 42.0],
		# Split-lane organic divider wall separating wide road (left) from narrow fast ATALHO (right)
		[138, 0.22, 48.0],
		[143, 0.22, 52.0],
		[148, 0.22, 52.0],
		[153, 0.22, 52.0],
		[158, 0.22, 48.0],
		# Late chicanes
		[186, -0.28, 42.0],
		[202, 0.28, 42.0],
	]
	for o in obs_specs:
		var idx: int = clampi(int(o[0]), 0, n - 1)
		obstacles.append({
			"pos": centerline[idx] + normals[idx] * (float(o[1]) * half_widths[idx]),
			"radius": float(o[2]),
			"elev": elevations[idx],
		})

	# Moving organic obstacles oscillating smoothly across the lane
	var moving_specs: Array[Array] = [
		[48, 0.62, 1.35, 36.0, 0.0],
		[96, 0.64, 1.55, 38.0, 1.4],
		[166, 0.60, 1.45, 40.0, 0.7],
		[194, 0.58, 1.65, 36.0, 2.2],
		[218, 0.62, 1.40, 38.0, 0.4],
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

	# Translucent floating hazard bubbles that pop & momentarily slow racers
	var bubble_specs: Array[Array] = [
		[30, -0.35], [30, 0.35],
		[68, 0.18], [82, -0.28], [112, 0.05],
		[130, -0.4], [130, 0.3],
		[152, -0.35], [162, 0.35],
		[176, -0.1], [210, -0.34], [224, 0.25],
	]
	for b in bubble_specs:
		var idx: int = clampi(int(b[0]), 0, n - 1)
		hazard_bubbles.append({
			"pos": centerline[idx] + normals[idx] * (float(b[1]) * half_widths[idx]),
			"radius": 34.0,
			"elev": elevations[idx],
		})

	# Distinct warm lighting pools (pink, red, orange, golden-cream) along the track
	var light_defs: Array[Array] = [
		[6, Color(1.0, 0.62, 0.44), 5.0, 24.0],
		[38, Color(1.0, 0.36, 0.48), 5.5, 22.0],
		[60, Color(1.0, 0.56, 0.28), 5.5, 22.0],
		[92, Color(1.0, 0.38, 0.66), 5.0, 26.0],
		[126, Color(1.0, 0.58, 0.42), 5.2, 26.0],
		[150, Color(1.0, 0.80, 0.32), 6.2, 28.0], # Golden glow in shortcut area!
		[188, Color(1.0, 0.28, 0.42), 5.8, 24.0],
		[212, Color(1.0, 0.52, 0.28), 5.8, 24.0],
		[finish_line_index, Color(1.0, 0.82, 0.46), 11.0, 38.0],
	]
	for ld in light_defs:
		var idx: int = clampi(int(ld[0]), 0, n - 1)
		zone_lights.append({
			"pos": centerline[idx],
			"elev": elevations[idx] + 5.4,
			"color": ld[1],
			"energy": float(ld[2]),
			"range": float(ld[3]),
		})


func get_closest_track_info(world_pos_2d: Vector2) -> Dictionary:
	var best_idx: int = 0
	var best_dist_sq: float = INF
	for i in range(centerline.size()):
		var d_sq: float = world_pos_2d.distance_squared_to(centerline[i])
		if d_sq < best_dist_sq:
			best_dist_sq = d_sq
			best_idx = i

	var progress_dist: float = cumulative_dist[best_idx]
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


func get_elevation_at_2d(world_pos_2d: Vector2) -> float:
	var best_idx: int = 0
	var best_d_sq: float = INF
	for i in range(centerline.size()):
		var d_sq: float = world_pos_2d.distance_squared_to(centerline[i])
		if d_sq < best_d_sq:
			best_d_sq = d_sq
			best_idx = i
	return elevations[best_idx]


func get_zone_name(progress: float) -> String:
	if progress < 0.12:
		return "LARGADA"
	elif progress < 0.28:
		return "CANAL RÁPIDO"
	elif progress < 0.50:
		return "CURVAS ROSADAS"
	elif progress < 0.72:
		return "CANAL VAGINAL"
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
