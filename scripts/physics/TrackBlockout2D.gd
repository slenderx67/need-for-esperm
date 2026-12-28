class_name TrackBlockout2D
extends Node2D

## Builds real 2D physics collision geometry for the expanded biological track:
## airtight walls, static island barriers, moving organic bumper obstacles,
## popping hazard bubbles, boost pads, and the Útero finish line.

signal racer_entered_boost(racer: Node2D, pad_angle: float)
signal racer_hit_bubble(racer: Node2D, bubble_pos: Vector2)
signal racer_finished(racer: Node2D)

var track_data: TrackData2D
var show_debug_overlay: bool = false

var _walls_body: StaticBody2D
var _moving_bodies: Array[Dictionary] = []
var _bubbles: Array[Dictionary] = []
var _sim_time: float = 0.0


func setup(data: TrackData2D) -> void:
	track_data = data
	_build_walls()
	_build_obstacles()
	_build_moving_obstacles()
	_build_hazard_bubbles()
	_build_boost_pads()
	_build_finish_gate()
	queue_redraw()


func _process(delta: float) -> void:
	_sim_time += delta
	for b in _bubbles:
		if not bool(b["active"]):
			b["respawn"] = float(b["respawn"]) - delta
			if float(b["respawn"]) <= 0.0:
				b["active"] = true
				var area: Area2D = b["area"]
				area.monitoring = true
				if b["visual"] != null:
					(b["visual"] as Node3D).visible = true
		elif b["visual"] != null:
			var vis := b["visual"] as Node3D
			var t: float = _sim_time * 2.2 + float(b["phase"])
			vis.position.y = float(b["elev"]) + 0.85 + sin(t) * 0.25
			var s: float = 1.0 + sin(t * 1.6) * 0.06
			vis.scale = Vector3.ONE * s


func attach_dynamic_visuals(visual_parent: Node3D) -> void:
	# Create 3D glossy pulsating coral bumpers for moving obstacles
	var mov_mat := StandardMaterial3D.new()
	mov_mat.albedo_color = Color(0.95, 0.28, 0.42)
	mov_mat.roughness = 0.16
	mov_mat.clearcoat_enabled = true
	mov_mat.clearcoat = 1.0
	mov_mat.emission_enabled = true
	mov_mat.emission = Color(1.0, 0.36, 0.24)
	mov_mat.emission_energy_multiplier = 0.7

	for m in _moving_bodies:
		var body: StaticBody2D = m["body"]
		var r3: float = float(m["radius"]) * TrackData2D.WORLD_SCALE
		var mi := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = r3
		sph.height = r3 * 2.1
		sph.radial_segments = 24
		sph.rings = 14
		mi.mesh = sph
		mi.material_override = mov_mat
		mi.position = TrackData2D.to_3d(body.global_position, float(m["elev"]) + r3 * 0.85)
		visual_parent.add_child(mi)
		m["visual"] = mi

	# Create translucent iridescent obstacle bubbles
	var bub_mat := StandardMaterial3D.new()
	bub_mat.albedo_color = Color(1.0, 0.82, 0.94, 0.42)
	bub_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bub_mat.roughness = 0.04
	bub_mat.metallic = 0.12
	bub_mat.clearcoat_enabled = true
	bub_mat.clearcoat = 1.0
	bub_mat.emission_enabled = true
	bub_mat.emission = Color(1.0, 0.56, 0.82)
	bub_mat.emission_energy_multiplier = 0.65

	for b in _bubbles:
		var r3: float = float(b["radius"]) * TrackData2D.WORLD_SCALE
		var mi := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = r3
		sph.height = r3 * 2.0
		sph.radial_segments = 22
		sph.rings = 12
		mi.mesh = sph
		mi.material_override = bub_mat
		mi.position = TrackData2D.to_3d(b["pos"], float(b["elev"]) + 0.85)
		visual_parent.add_child(mi)
		b["visual"] = mi


func _physics_process(_delta: float) -> void:
	for m in _moving_bodies:
		var body: StaticBody2D = m["body"]
		var center: Vector2 = m["center"]
		var normal: Vector2 = m["normal"]
		var amp: float = float(m["amplitude"])
		var spd: float = float(m["speed"])
		var phase: float = float(m["phase"])
		body.global_position = center + normal * (sin(_sim_time * spd + phase) * amp)
		if m["visual"] != null:
			var vis: Node3D = m["visual"]
			var r3: float = float(m["radius"]) * TrackData2D.WORLD_SCALE
			vis.global_position = TrackData2D.to_3d(body.global_position, float(m["elev"]) + r3 * 0.85)


func _build_walls() -> void:
	_walls_body = StaticBody2D.new()
	_walls_body.name = "TrackWalls2D"
	_walls_body.collision_layer = 1
	_walls_body.collision_mask = 0
	var phys_mat := PhysicsMaterial.new()
	phys_mat.bounce = 0.25
	phys_mat.friction = 0.06
	_walls_body.physics_material_override = phys_mat
	add_child(_walls_body)

	var n: int = track_data.centerline.size()
	for i in range(n - 1):
		var l_poly := PackedVector2Array([
			track_data.left_edge[i],
			track_data.left_edge[i + 1],
			track_data.left_outer[i + 1],
			track_data.left_outer[i],
		])
		_add_wall_poly(l_poly, "LeftWall_%d" % i)

		var r_poly := PackedVector2Array([
			track_data.right_edge[i],
			track_data.right_outer[i],
			track_data.right_outer[i + 1],
			track_data.right_edge[i + 1],
		])
		_add_wall_poly(r_poly, "RightWall_%d" % i)

	var start_cap := PackedVector2Array([
		track_data.left_outer[0],
		track_data.right_outer[0],
		track_data.right_outer[0] - track_data.tangents[0] * 160.0,
		track_data.left_outer[0] - track_data.tangents[0] * 160.0,
	])
	_add_wall_poly(start_cap, "StartCap")

	var last: int = n - 1
	var end_cap := PackedVector2Array([
		track_data.left_outer[last],
		track_data.left_outer[last] + track_data.tangents[last] * 160.0,
		track_data.right_outer[last] + track_data.tangents[last] * 160.0,
		track_data.right_outer[last],
	])
	_add_wall_poly(end_cap, "FinishCap")


func _add_wall_poly(poly: PackedVector2Array, node_name: String) -> void:
	var col := CollisionPolygon2D.new()
	col.name = node_name
	col.polygon = poly
	_walls_body.add_child(col)


func _build_obstacles() -> void:
	var obs_root := StaticBody2D.new()
	obs_root.name = "Obstacles2D"
	obs_root.collision_layer = 1
	obs_root.collision_mask = 0
	var phys_mat := PhysicsMaterial.new()
	phys_mat.bounce = 0.58
	phys_mat.friction = 0.04
	obs_root.physics_material_override = phys_mat
	add_child(obs_root)

	for i in range(track_data.obstacles.size()):
		var o: Dictionary = track_data.obstacles[i]
		var cs := CollisionShape2D.new()
		cs.name = "Barrier_%d" % i
		var circle := CircleShape2D.new()
		circle.radius = float(o["radius"])
		cs.shape = circle
		cs.position = o["pos"]
		obs_root.add_child(cs)


func _build_moving_obstacles() -> void:
	for i in range(track_data.moving_obstacles.size()):
		var m: Dictionary = track_data.moving_obstacles[i]
		var body := StaticBody2D.new()
		body.name = "MovingObstacle_%d" % i
		body.collision_layer = 1
		body.collision_mask = 0
		body.global_position = m["center"]
		var cs := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = float(m["radius"])
		cs.shape = circle
		body.add_child(cs)
		add_child(body)

		_moving_bodies.append({
			"body": body,
			"visual": null,
			"center": m["center"],
			"normal": m["normal"],
			"amplitude": m["amplitude"],
			"speed": m["speed"],
			"radius": m["radius"],
			"phase": m["phase"],
			"elev": m["elev"],
		})


func _build_hazard_bubbles() -> void:
	for i in range(track_data.hazard_bubbles.size()):
		var b: Dictionary = track_data.hazard_bubbles[i]
		var area := Area2D.new()
		area.name = "HazardBubble_%d" % i
		area.collision_layer = 8
		area.collision_mask = 2
		area.position = b["pos"]

		var cs := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = float(b["radius"])
		cs.shape = circle
		area.add_child(cs)

		var entry := {
			"area": area,
			"visual": null,
			"pos": b["pos"],
			"radius": b["radius"],
			"elev": b["elev"],
			"phase": float(i) * 0.9,
			"active": true,
			"respawn": 0.0,
		}
		area.body_entered.connect(func(body: Node2D) -> void:
			if not bool(entry["active"]) or not (body is Racer2D):
				return
			entry["active"] = false
			entry["respawn"] = 4.5
			area.set_deferred("monitoring", false)
			if entry["visual"] != null:
				(entry["visual"] as Node3D).visible = false
			racer_hit_bubble.emit(body, entry["pos"])
		)
		add_child(area)
		_bubbles.append(entry)


func _build_boost_pads() -> void:
	var root := Node2D.new()
	root.name = "BoostPads2D"
	add_child(root)

	for i in range(track_data.boost_pads.size()):
		var pad: Dictionary = track_data.boost_pads[i]
		var area := Area2D.new()
		area.name = "BoostPad_%d" % i
		area.collision_layer = 16
		area.collision_mask = 2
		area.position = pad["pos"]
		area.rotation = float(pad["angle"])

		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = pad["size"]
		cs.shape = rect
		area.add_child(cs)

		var pad_angle: float = float(pad["angle"])
		area.body_entered.connect(func(body: Node2D) -> void:
			racer_entered_boost.emit(body, pad_angle)
		)
		root.add_child(area)


func _build_finish_gate() -> void:
	var finish_area := Area2D.new()
	finish_area.name = "UterusFinishLine2D"
	finish_area.collision_layer = 16
	finish_area.collision_mask = 2
	finish_area.position = track_data.get_finish_position_2d()
	finish_area.rotation = track_data.get_finish_angle()

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(72.0, track_data.get_finish_half_width() * 2.2)
	cs.shape = rect
	finish_area.add_child(cs)

	finish_area.body_entered.connect(func(body: Node2D) -> void:
		racer_finished.emit(body)
	)
	add_child(finish_area)


func set_debug_visible(enabled: bool) -> void:
	show_debug_overlay = enabled
	queue_redraw()


func _draw() -> void:
	if not show_debug_overlay or track_data == null:
		return
	draw_polyline(track_data.left_edge, Color(1.0, 0.35, 0.65, 0.9), 4.0)
	draw_polyline(track_data.right_edge, Color(1.0, 0.35, 0.65, 0.9), 4.0)
	draw_polyline(track_data.centerline, Color(1.0, 0.85, 0.2, 0.55), 2.0)
	for o in track_data.obstacles:
		draw_circle(o["pos"], float(o["radius"]), Color(0.95, 0.3, 0.45, 0.55))
	for m in _moving_bodies:
		draw_circle((m["body"] as StaticBody2D).global_position, float(m["radius"]), Color(1.0, 0.5, 0.2, 0.65))
	draw_circle(track_data.get_finish_position_2d(), 70.0, Color(1.0, 0.82, 0.2, 0.5))
