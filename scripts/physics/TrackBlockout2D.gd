class_name TrackBlockout2D
extends Node2D

## Builds real 2D physics collision geometry for the expanded wide NEED FOR SPERM v0.2 track:
## airtight walls, textured static & moving organic bumpers, multi-color fluid bubbles
## with pop FX, fluid currents, boost pads, and the Útero finish line.

signal racer_entered_boost(racer: Node2D, pad_angle: float)
signal racer_hit_bubble(racer: Node2D, bubble_pos: Vector2)
signal racer_finished(racer: Node2D)

var track_data: TrackData2D
var show_debug_overlay: bool = false

var _walls_body: StaticBody2D
var _moving_bodies: Array[Dictionary] = []
var _bubbles: Array[Dictionary] = []
var _currents: Array[Dictionary] = []
var _visual_parent: Node3D
var _sim_time: float = 0.0


func setup(data: TrackData2D) -> void:
	track_data = data
	_build_walls()
	_build_obstacles()
	_build_moving_obstacles()
	_build_hazard_bubbles()
	_build_fluid_currents()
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
			var t: float = _sim_time * 2.0 + float(b["phase"])
			var r3: float = float(b["radius"]) * TrackData2D.WORLD_SCALE
			vis.position.y = float(b["elev"]) + r3 * 0.82 + sin(t) * 0.24
			var s: float = 1.0 + sin(t * 1.5) * 0.055
			vis.scale = Vector3.ONE * s


func attach_dynamic_visuals(visual_parent: Node3D) -> void:
	_visual_parent = visual_parent

	# Textured cartoon organic coral-plum moving bumpers
	var mov_mat := StandardMaterial3D.new()
	mov_mat.albedo_color = Color(0.92, 0.72, 0.74)
	if ResourceLoader.exists("res://assets/textures/obstacle_barrier_albedo.png"):
		mov_mat.albedo_texture = load("res://assets/textures/obstacle_barrier_albedo.png")
	if ResourceLoader.exists("res://assets/textures/obstacle_barrier_normal.png"):
		mov_mat.normal_enabled = true
		mov_mat.normal_texture = load("res://assets/textures/obstacle_barrier_normal.png")
		mov_mat.normal_scale = 1.1
	mov_mat.roughness = 0.36
	mov_mat.clearcoat_enabled = true
	mov_mat.clearcoat = 0.42

	for m in _moving_bodies:
		var body: StaticBody2D = m["body"]
		var r3: float = float(m["radius"]) * TrackData2D.WORLD_SCALE
		var mi := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = r3
		sph.height = r3 * 2.05
		sph.radial_segments = 24
		sph.rings = 14
		mi.mesh = sph
		mi.material_override = mov_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.position = TrackData2D.to_3d(body.global_position, float(m["elev"]) + r3 * 0.85)
		visual_parent.add_child(mi)
		m["visual"] = mi

	# Multi-color, multi-size translucent fluid bubbles
	for b in _bubbles:
		var r3: float = float(b["radius"]) * TrackData2D.WORLD_SCALE
		var bub_col: Color = b["color"]
		var bub_mat := StandardMaterial3D.new()
		bub_mat.albedo_color = bub_col
		bub_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bub_mat.roughness = 0.10
		bub_mat.metallic = 0.08
		bub_mat.clearcoat_enabled = true
		bub_mat.clearcoat = 0.72
		bub_mat.emission_enabled = true
		bub_mat.emission = Color(bub_col.r, bub_col.g, bub_col.b)
		bub_mat.emission_energy_multiplier = 0.18

		var mi := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = r3
		sph.height = r3 * 2.0
		sph.radial_segments = 20
		sph.rings = 12
		mi.mesh = sph
		mi.material_override = bub_mat
		mi.position = TrackData2D.to_3d(b["pos"], float(b["elev"]) + r3 * 0.82)
		visual_parent.add_child(mi)
		b["visual"] = mi


func _physics_process(delta: float) -> void:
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
			vis.rotation.y += delta * 1.4

	# Gentle fluid current push for any racer overlapping a fluid current zone
	for c in _currents:
		var area: Area2D = c["area"]
		var dir: Vector2 = c["dir"]
		var strength: float = float(c["strength"])
		for body in area.get_overlapping_bodies():
			if body is Racer2D:
				(body as Racer2D).apply_current_push(dir * strength * delta)


func get_moving_obstacle_positions() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for m in _moving_bodies:
		out.append((m["body"] as StaticBody2D).global_position)
	return out


func _spawn_bubble_pop_fx(pos_2d: Vector2, elev: float, color: Color) -> void:
	if _visual_parent == null:
		return
	var p := GPUParticles3D.new()
	p.position = TrackData2D.to_3d(pos_2d, elev + 1.0)
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 14
	p.lifetime = 0.45
	p.emitting = true

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 110.0
	pm.initial_velocity_min = 2.0
	pm.initial_velocity_max = 5.2
	pm.gravity = Vector3(0.0, -6.5, 0.0)
	pm.scale_min = 0.14
	pm.scale_max = 0.30
	pm.color = Color(color.r, color.g, color.b, 0.85)
	p.process_material = pm

	var sm := SphereMesh.new()
	sm.radius = 0.26
	sm.height = 0.52
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.12
	sm.material = mat
	p.draw_pass_1 = sm
	_visual_parent.add_child(p)
	get_tree().create_timer(0.8).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free()
	)


func _build_walls() -> void:
	_walls_body = StaticBody2D.new()
	_walls_body.name = "TrackWalls2D"
	_walls_body.collision_layer = 1
	_walls_body.collision_mask = 0
	var phys_mat := PhysicsMaterial.new()
	phys_mat.bounce = 0.24
	phys_mat.friction = 0.05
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
		track_data.right_outer[0] - track_data.tangents[0] * 180.0,
		track_data.left_outer[0] - track_data.tangents[0] * 180.0,
	])
	_add_wall_poly(start_cap, "StartCap")

	var last: int = n - 1
	var end_cap := PackedVector2Array([
		track_data.left_outer[last],
		track_data.left_outer[last] + track_data.tangents[last] * 180.0,
		track_data.right_outer[last] + track_data.tangents[last] * 180.0,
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
	phys_mat.bounce = 0.52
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
			"color": b.get("color", Color(0.92, 0.72, 0.80, 0.44)),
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
			_spawn_bubble_pop_fx(entry["pos"], float(entry["elev"]), entry["color"])
			racer_hit_bubble.emit(body, entry["pos"])
		)
		add_child(area)
		_bubbles.append(entry)


func _build_fluid_currents() -> void:
	var root := Node2D.new()
	root.name = "FluidCurrents2D"
	add_child(root)

	for i in range(track_data.fluid_currents.size()):
		var fc: Dictionary = track_data.fluid_currents[i]
		var area := Area2D.new()
		area.name = "FluidCurrent_%d" % i
		area.collision_layer = 16
		area.collision_mask = 2
		area.position = fc["pos"]
		area.rotation = float(fc["angle"])

		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = fc["size"]
		cs.shape = rect
		area.add_child(cs)
		root.add_child(area)
		_currents.append({
			"area": area,
			"dir": Vector2.from_angle(float(fc["angle"])),
			"strength": float(fc["strength"]),
		})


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
	rect.size = Vector2(96.0, track_data.get_finish_half_width() * 2.2)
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
	draw_polyline(track_data.left_edge, Color(0.95, 0.55, 0.72, 0.9), 6.0)
	draw_polyline(track_data.right_edge, Color(0.95, 0.55, 0.72, 0.9), 6.0)
	draw_polyline(track_data.centerline, Color(0.95, 0.85, 0.35, 0.55), 3.0)
	for o in track_data.obstacles:
		draw_circle(o["pos"], float(o["radius"]), Color(0.88, 0.42, 0.50, 0.55))
	for m in _moving_bodies:
		draw_circle((m["body"] as StaticBody2D).global_position, float(m["radius"]), Color(0.95, 0.62, 0.32, 0.65))
	draw_circle(track_data.get_finish_position_2d(), 90.0, Color(0.98, 0.84, 0.36, 0.5))
