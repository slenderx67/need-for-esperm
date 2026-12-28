class_name TrackBlockout2D
extends Node2D

## Builds pure 2D physics collision geometry (StaticBody2D / Area2D / CollisionPolygon2D)
## for the entire blockout track. Easy to inspect or replace in the Godot 2D editor.
## Also supports an optional debug overlay draw (toggled with F2).

signal racer_entered_boost(racer: Node2D, pad_angle: float)
signal racer_finished(racer: Node2D)

var track_data: TrackData2D
var show_debug_overlay: bool = false

var _boost_areas: Array[Area2D] = []
var _walls_body: StaticBody2D


func setup(data: TrackData2D) -> void:
	track_data = data
	_build_walls()
	_build_obstacles()
	_build_boost_pads()
	_build_finish_gate()
	queue_redraw()


func _build_walls() -> void:
	_walls_body = StaticBody2D.new()
	_walls_body.name = "TrackWalls2D"
	_walls_body.collision_layer = 1
	_walls_body.collision_mask = 0
	var phys_mat := PhysicsMaterial.new()
	phys_mat.bounce = 0.25
	phys_mat.friction = 0.08
	_walls_body.physics_material_override = phys_mat
	add_child(_walls_body)

	# Build left wall as segmented convex quads for reliable Godot 2D collision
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

	# Start cap behind Testículos chamber
	var start_cap := PackedVector2Array([
		track_data.left_outer[0],
		track_data.right_outer[0],
		track_data.right_outer[0] - track_data.tangents[0] * 140.0,
		track_data.left_outer[0] - track_data.tangents[0] * 140.0,
	])
	_add_wall_poly(start_cap, "StartCap")

	# End cap behind Útero chamber
	var last: int = n - 1
	var end_cap := PackedVector2Array([
		track_data.left_outer[last],
		track_data.left_outer[last] + track_data.tangents[last] * 140.0,
		track_data.right_outer[last] + track_data.tangents[last] * 140.0,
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
	obs_root.name = "ObstaclesBlockout2D"
	obs_root.collision_layer = 1
	obs_root.collision_mask = 0
	var phys_mat := PhysicsMaterial.new()
	phys_mat.bounce = 0.65
	phys_mat.friction = 0.05
	obs_root.physics_material_override = phys_mat
	add_child(obs_root)

	for i in range(track_data.obstacles.size()):
		var o: Dictionary = track_data.obstacles[i]
		var cs := CollisionShape2D.new()
		cs.name = "Bumper_%d" % i
		var circle := CircleShape2D.new()
		circle.radius = float(o["radius"])
		cs.shape = circle
		cs.position = o["pos"]
		obs_root.add_child(cs)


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
		_boost_areas.append(area)


func _build_finish_gate() -> void:
	var finish_area := Area2D.new()
	finish_area.name = "UterusFinishLine2D"
	finish_area.collision_layer = 16
	finish_area.collision_mask = 2
	finish_area.position = track_data.get_finish_position_2d()
	finish_area.rotation = track_data.get_finish_angle()

	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(56.0, track_data.get_finish_half_width() * 2.15)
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

	# Clean 2D physics blockout visualization
	draw_polyline(track_data.left_edge, Color(1.0, 0.3, 0.7, 0.9), 4.0)
	draw_polyline(track_data.right_edge, Color(1.0, 0.3, 0.7, 0.9), 4.0)
	draw_polyline(track_data.centerline, Color(0.68, 0.38, 1.0, 0.55), 2.0)

	for o in track_data.obstacles:
		draw_circle(o["pos"], float(o["radius"]), Color(0.68, 0.25, 0.92, 0.55))

	for pad in track_data.boost_pads:
		draw_circle(pad["pos"], 22.0, Color(1.0, 0.35, 0.65, 0.7))

	var finish_p: Vector2 = track_data.get_finish_position_2d()
	draw_circle(finish_p, 60.0, Color(1.0, 0.7, 0.2, 0.45))
