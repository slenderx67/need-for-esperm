class_name TrackBlockout3D
extends Node3D

## Generates clean 2.5D extruded blockout geometry directly from TrackData2D.
## Keeps physics 100% in 2D while showcasing Godot 4 Forward+ ultra-realistic
## lighting, wet organic PBR shaders, boost pads, and the glowing Útero finish gate.

var track_data: TrackData2D
var _egg_mesh: MeshInstance3D
var _boost_meshes: Array[MeshInstance3D] = []


func setup(data: TrackData2D) -> void:
	track_data = data
	_build_floor_mesh()
	_build_wall_meshes()
	_build_obstacle_meshes()
	_build_boost_pad_meshes()
	_build_start_and_finish_markers()


func _build_floor_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var n: int = track_data.centerline.size()
	for i in range(n - 1):
		var l0: Vector3 = TrackData2D.to_3d(track_data.left_edge[i], 0.0)
		var r0: Vector3 = TrackData2D.to_3d(track_data.right_edge[i], 0.0)
		var l1: Vector3 = TrackData2D.to_3d(track_data.left_edge[i + 1], 0.0)
		var r1: Vector3 = TrackData2D.to_3d(track_data.right_edge[i + 1], 0.0)

		var v0: float = float(i) * 0.25
		var v1: float = float(i + 1) * 0.25

		st.set_uv(Vector2(0.0, v0))
		st.add_vertex(l0)
		st.set_uv(Vector2(1.0, v0))
		st.add_vertex(r0)
		st.set_uv(Vector2(1.0, v1))
		st.add_vertex(r1)

		st.set_uv(Vector2(0.0, v0))
		st.add_vertex(l0)
		st.set_uv(Vector2(1.0, v1))
		st.add_vertex(r1)
		st.set_uv(Vector2(0.0, v1))
		st.add_vertex(l1)

	st.generate_normals()
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "TrackFloorBlockout"
	floor_mesh.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/track_bio_floor.gdshader")
	floor_mesh.material_override = mat
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_mesh)


func _build_wall_meshes() -> void:
	var wall_mat := ShaderMaterial.new()
	wall_mat.shader = load("res://shaders/wall_blockout.gdshader")
	wall_mat.set_shader_parameter("wall_height", TrackData2D.WALL_HEIGHT_3D)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var h: float = TrackData2D.WALL_HEIGHT_3D
	var n: int = track_data.centerline.size()
	for i in range(n - 1):
		_append_extruded_quad(st, track_data.left_edge[i], track_data.left_edge[i + 1], track_data.left_outer[i + 1], track_data.left_outer[i], h)
		_append_extruded_quad(st, track_data.right_edge[i], track_data.right_outer[i], track_data.right_outer[i + 1], track_data.right_edge[i + 1], h)

	# Caps at start & finish
	_append_extruded_quad(
		st,
		track_data.left_outer[0],
		track_data.right_outer[0],
		track_data.right_outer[0] - track_data.tangents[0] * 140.0,
		track_data.left_outer[0] - track_data.tangents[0] * 140.0,
		h
	)
	var last: int = n - 1
	_append_extruded_quad(
		st,
		track_data.left_outer[last],
		track_data.left_outer[last] + track_data.tangents[last] * 140.0,
		track_data.right_outer[last] + track_data.tangents[last] * 140.0,
		track_data.right_outer[last],
		h
	)

	st.generate_normals()
	var walls_mesh := MeshInstance3D.new()
	walls_mesh.name = "TrackWallsBlockout"
	walls_mesh.mesh = st.commit()
	walls_mesh.material_override = wall_mat
	walls_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(walls_mesh)


func _append_extruded_quad(st: SurfaceTool, p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, h: float) -> void:
	var b0 := TrackData2D.to_3d(p0, 0.0)
	var b1 := TrackData2D.to_3d(p1, 0.0)
	var b2 := TrackData2D.to_3d(p2, 0.0)
	var b3 := TrackData2D.to_3d(p3, 0.0)

	var t0 := TrackData2D.to_3d(p0, h)
	var t1 := TrackData2D.to_3d(p1, h)
	var t2 := TrackData2D.to_3d(p2, h)
	var t3 := TrackData2D.to_3d(p3, h)

	# Top cap
	st.add_vertex(t0); st.add_vertex(t1); st.add_vertex(t2)
	st.add_vertex(t0); st.add_vertex(t2); st.add_vertex(t3)

	# Side faces
	var sides: Array[Array] = [[b0, b1, t1, t0], [b1, b2, t2, t1], [b2, b3, t3, t2], [b3, b0, t0, t3]]
	for s in sides:
		st.add_vertex(s[0]); st.add_vertex(s[1]); st.add_vertex(s[2])
		st.add_vertex(s[0]); st.add_vertex(s[2]); st.add_vertex(s[3])


func _build_obstacle_meshes() -> void:
	var obs_mat := StandardMaterial3D.new()
	obs_mat.albedo_color = Color(0.55, 0.16, 0.68)
	obs_mat.roughness = 0.18
	obs_mat.clearcoat_enabled = true
	obs_mat.clearcoat = 1.0
	obs_mat.emission_enabled = true
	obs_mat.emission = Color(0.95, 0.25, 0.65)
	obs_mat.emission_energy_multiplier = 0.85

	for i in range(track_data.obstacles.size()):
		var o: Dictionary = track_data.obstacles[i]
		var r3: float = float(o["radius"]) * TrackData2D.WORLD_SCALE
		var cyl := CylinderMesh.new()
		cyl.top_radius = r3 * 0.86
		cyl.bottom_radius = r3
		cyl.height = 1.8
		cyl.radial_segments = 24
		var mi := MeshInstance3D.new()
		mi.name = "ObstacleVisual_%d" % i
		mi.mesh = cyl
		mi.position = TrackData2D.to_3d(o["pos"], 0.9)
		mi.material_override = obs_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)


func _build_boost_pad_meshes() -> void:
	var pad_mat := StandardMaterial3D.new()
	pad_mat.albedo_color = Color(1.0, 0.22, 0.62)
	pad_mat.emission_enabled = true
	pad_mat.emission = Color(1.0, 0.18, 0.58)
	pad_mat.emission_energy_multiplier = 3.2
	pad_mat.roughness = 0.12

	for i in range(track_data.boost_pads.size()):
		var pad: Dictionary = track_data.boost_pads[i]
		var sz: Vector2 = pad["size"]
		var box := BoxMesh.new()
		box.size = Vector3(sz.y * TrackData2D.WORLD_SCALE, 0.08, sz.x * TrackData2D.WORLD_SCALE)
		var mi := MeshInstance3D.new()
		mi.name = "BoostPadVisual_%d" % i
		mi.mesh = box
		mi.position = TrackData2D.to_3d(pad["pos"], 0.04)
		mi.rotation.y = TrackData2D.heading_2d_to_yaw_3d(float(pad["angle"]))
		mi.material_override = pad_mat
		add_child(mi)
		_boost_meshes.append(mi)


func _build_start_and_finish_markers() -> void:
	# Starting line bar (Testículos)
	var start_mat := StandardMaterial3D.new()
	start_mat.albedo_color = Color(0.75, 0.35, 1.0)
	start_mat.emission_enabled = true
	start_mat.emission = Color(0.72, 0.28, 1.0)
	start_mat.emission_energy_multiplier = 1.6

	var start_idx: int = track_data.start_line_index
	var start_box := BoxMesh.new()
	start_box.size = Vector3(track_data.half_widths[start_idx] * 2.0 * TrackData2D.WORLD_SCALE, 0.06, 0.55)
	var start_mi := MeshInstance3D.new()
	start_mi.mesh = start_box
	start_mi.position = TrackData2D.to_3d(track_data.centerline[start_idx], 0.03)
	start_mi.rotation.y = TrackData2D.heading_2d_to_yaw_3d(track_data.start_heading)
	start_mi.material_override = start_mat
	add_child(start_mi)

	# Finish line bar (Útero)
	var fin_pos := track_data.get_finish_position_2d()
	var fin_angle := track_data.get_finish_angle()
	var fin_mat := StandardMaterial3D.new()
	fin_mat.albedo_color = Color(1.0, 0.35, 0.78)
	fin_mat.emission_enabled = true
	fin_mat.emission = Color(1.0, 0.32, 0.76)
	fin_mat.emission_energy_multiplier = 3.0

	var fin_box := BoxMesh.new()
	fin_box.size = Vector3(track_data.get_finish_half_width() * 2.0 * TrackData2D.WORLD_SCALE, 0.09, 0.85)
	var fin_mi := MeshInstance3D.new()
	fin_mi.mesh = fin_box
	fin_mi.position = TrackData2D.to_3d(fin_pos, 0.045)
	fin_mi.rotation.y = TrackData2D.heading_2d_to_yaw_3d(fin_angle)
	fin_mi.material_override = fin_mat
	add_child(fin_mi)

	# Glowing giant Óvulo goal sphere inside the Útero chamber!
	var egg_pos_2d := track_data.centerline[track_data.centerline.size() - 3]
	_egg_mesh = MeshInstance3D.new()
	var egg_sphere := SphereMesh.new()
	egg_sphere.radius = 2.8
	egg_sphere.height = 5.6
	egg_sphere.radial_segments = 48
	egg_sphere.rings = 24
	_egg_mesh.mesh = egg_sphere
	_egg_mesh.position = TrackData2D.to_3d(egg_pos_2d, 2.9)
	var egg_mat := StandardMaterial3D.new()
	egg_mat.albedo_color = Color(1.0, 0.84, 0.94)
	egg_mat.roughness = 0.08
	egg_mat.clearcoat_enabled = true
	egg_mat.clearcoat = 1.0
	egg_mat.emission_enabled = true
	egg_mat.emission = Color(1.0, 0.42, 0.78)
	egg_mat.emission_energy_multiplier = 2.2
	_egg_mesh.material_override = egg_mat
	add_child(_egg_mesh)

	var egg_light := OmniLight3D.new()
	egg_light.light_color = Color(1.0, 0.48, 0.84)
	egg_light.light_energy = 10.0
	egg_light.omni_range = 28.0
	egg_light.position = TrackData2D.to_3d(egg_pos_2d, 5.2)
	add_child(egg_light)


func _process(delta: float) -> void:
	if _egg_mesh != null:
		_egg_mesh.rotation.y += delta * 0.45
		var s: float = 1.0 + sin(Time.get_ticks_msec() * 0.0025) * 0.045
		_egg_mesh.scale = Vector3.ONE * s
