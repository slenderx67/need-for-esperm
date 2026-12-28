class_name TrackData2D
extends RefCounted

## Single source of truth for the 2D physics blockout track.
## Route: Testículos (Start) -> Canal (Vas Deferens / Pênis) -> Canal Vaginal -> Útero (Finish).

const WORLD_SCALE: float = 0.028 # 1 px in 2D physics -> 0.028 meters in 3D isometric space
const WALL_THICKNESS_2D: float = 135.0
const WALL_HEIGHT_3D: float = 2.8

var centerline: PackedVector2Array = PackedVector2Array()
var half_widths: PackedFloat32Array = PackedFloat32Array()
var tangents: PackedVector2Array = PackedVector2Array()
var normals: PackedVector2Array = PackedVector2Array()
var cumulative_dist: PackedFloat32Array = PackedFloat32Array()
var total_length: float = 0.0

var left_edge: PackedVector2Array = PackedVector2Array()
var right_edge: PackedVector2Array = PackedVector2Array()
var left_outer: PackedVector2Array = PackedVector2Array()
var right_outer: PackedVector2Array = PackedVector2Array()

var start_line_index: int = 3
var finish_line_index: int = 0
var start_positions: Array[Vector2] = []
var start_heading: float = -PI * 0.5

## Blockout props placed in 2D coordinates along the track
var boost_pads: Array[Dictionary] = []
var item_spawns: Array[Dictionary] = []
var obstacles: Array[Dictionary] = []


func _init() -> void:
	_build_centerline()
	_compute_edges()
	_place_features()


func _build_centerline() -> void:
	# Control points: x, y, half_width
	# Designed with smooth curvature radii larger than half_width to avoid wall pinches.
	var ctrl: Array[Vector3] = [
		# --- TESTÍCULOS (Câmara Inicial / Largada) ---
		Vector3(0.0, 220.0, 210.0),
		Vector3(0.0, -80.0, 245.0),
		Vector3(0.0, -480.0, 235.0),
		Vector3(0.0, -820.0, 175.0),

		# --- CANAL (Canal Deferente / Pênis — estreito e veloz) ---
		Vector3(140.0, -1250.0, 145.0),
		Vector3(460.0, -1720.0, 145.0),
		Vector3(420.0, -2250.0, 145.0),
		Vector3(-120.0, -2680.0, 150.0),
		Vector3(-480.0, -3150.0, 150.0),
		Vector3(-220.0, -3650.0, 175.0),

		# --- CANAL VAGINAL (Pista principal larga com combate e obstáculos) ---
		Vector3(240.0, -4150.0, 255.0),
		Vector3(520.0, -4720.0, 275.0),
		Vector3(260.0, -5320.0, 285.0),
		Vector3(-260.0, -5820.0, 270.0),
		Vector3(-340.0, -6400.0, 255.0),
		Vector3(-60.0, -6920.0, 265.0),

		# --- ÚTERO (Linha de Chegada / Óvulo) ---
		Vector3(0.0, -7360.0, 315.0),
		Vector3(0.0, -7820.0, 330.0),
		Vector3(0.0, -8180.0, 265.0),
	]

	var samples_per_seg: int = 8
	for i in range(ctrl.size() - 1):
		var p0: Vector3 = ctrl[maxi(0, i - 1)]
		var p1: Vector3 = ctrl[i]
		var p2: Vector3 = ctrl[i + 1]
		var p3: Vector3 = ctrl[mini(ctrl.size() - 1, i + 2)]

		var steps: int = samples_per_seg
		for s in range(steps):
			var t: float = float(s) / float(steps)
			var pt: Vector3 = _catmull_rom(p0, p1, p2, p3, t)
			centerline.append(Vector2(pt.x, pt.y))
			half_widths.append(pt.z)

	var last: Vector3 = ctrl[ctrl.size() - 1]
	centerline.append(Vector2(last.x, last.y))
	half_widths.append(last.z)

	finish_line_index = centerline.size() - 10


func _catmull_rom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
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
		var norm_v: Vector2 = Vector2(-tan_v.y, tan_v.x) # points right when facing -Y
		tangents[i] = tan_v
		normals[i] = norm_v

		var hw: float = half_widths[i]
		left_edge[i] = centerline[i] - norm_v * hw
		right_edge[i] = centerline[i] + norm_v * hw
		left_outer[i] = centerline[i] - norm_v * (hw + WALL_THICKNESS_2D)
		right_outer[i] = centerline[i] + norm_v * (hw + WALL_THICKNESS_2D)

	total_length = cumulative_dist[finish_line_index]

	# Starting grid inside the Testículos chamber
	var grid_offsets: Array[Vector2] = [
		Vector2(-96.0, 20.0),
		Vector2(-32.0, -34.0),
		Vector2(32.0, 20.0),
		Vector2(96.0, -34.0),
	]
	start_heading = tangents[start_line_index].angle()
	for offset in grid_offsets:
		start_positions.append(centerline[start_line_index] + offset)


func _place_features() -> void:
	# Boost pads placed along straights & exits of curves
	var boost_specs: Array[Array] = [
		[16, 0.0],
		[34, -0.25],
		[52, 0.25],
		[72, -0.2],
		[90, 0.3],
		[108, -0.15],
		[126, 0.0],
	]
	for spec in boost_specs:
		var idx: int = clampi(int(spec[0]), 0, centerline.size() - 1)
		var lat: float = float(spec[1]) * half_widths[idx]
		boost_pads.append({
			"pos": centerline[idx] + normals[idx] * lat,
			"angle": tangents[idx].angle(),
			"size": Vector2(120.0, 74.0),
		})

	# Contraceptive item box rows (Mario Kart style)
	var item_rows: Array[Array] = [
		[22, [-0.52, 0.0, 0.52]],
		[46, [-0.45, 0.45]],
		[68, [-0.55, 0.0, 0.55]],
		[88, [-0.58, -0.2, 0.2, 0.58]],
		[112, [-0.5, 0.0, 0.5]],
	]
	for row in item_rows:
		var idx: int = clampi(int(row[0]), 0, centerline.size() - 1)
		for f in row[1]:
			var lat: float = float(f) * half_widths[idx]
			item_spawns.append({
				"pos": centerline[idx] + normals[idx] * lat,
				"radius": 28.0,
			})

	# Simple 2D blockout bumper obstacles inside the wide Canal Vaginal
	var obs_specs: Array[Array] = [
		[80, 0.0, 44.0],
		[98, -0.34, 40.0],
		[98, 0.34, 40.0],
		[118, 0.16, 46.0],
	]
	for o in obs_specs:
		var idx: int = clampi(int(o[0]), 0, centerline.size() - 1)
		obstacles.append({
			"pos": centerline[idx] + normals[idx] * (float(o[1]) * half_widths[idx]),
			"radius": float(o[2]),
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
	# Refine along tangent for smooth real-time race ranking
	var rel: Vector2 = world_pos_2d - centerline[best_idx]
	progress_dist += rel.dot(tangents[best_idx])
	var normalized: float = clampf(progress_dist / maxf(total_length, 1.0), 0.0, 1.0)

	return {
		"index": best_idx,
		"distance": progress_dist,
		"progress": normalized,
		"zone": get_zone_name(normalized),
		"lateral": rel.dot(normals[best_idx]),
		"tangent": tangents[best_idx],
		"center": centerline[best_idx],
	}


func get_zone_name(progress: float) -> String:
	if progress < 0.14:
		return "TESTÍCULOS"
	elif progress < 0.48:
		return "CANAL"
	elif progress < 0.88:
		return "CANAL VAGINAL"
	else:
		return "ÚTERO"


func get_finish_position_2d() -> Vector2:
	return centerline[finish_line_index]


func get_finish_angle() -> float:
	return tangents[finish_line_index].angle()


func get_finish_half_width() -> float:
	return half_widths[finish_line_index]


static func to_3d(pos_2d: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(pos_2d.x * WORLD_SCALE, height, pos_2d.y * WORLD_SCALE)


static func heading_2d_to_yaw_3d(angle_2d: float) -> float:
	# In 2D: angle=0 is +X, angle=-PI/2 is -Y (forward).
	# In 3D (x = x2d, z = y2d): local forward is -Z (0, 0, -1).
	# Rotating (0,0,-1) by yaw around +Y gives (-sin(yaw), 0, -cos(yaw)).
	# Matching (cos(a), sin(a)) => yaw = -a - PI/2
	return -angle_2d - PI * 0.5
