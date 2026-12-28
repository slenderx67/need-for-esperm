class_name TrackBlockout3D
extends Node3D

## Builds the harmonious, soft-palette cartoon 3D organic biological race course (v0.2):
## - Seamless antique-rose / rosy-beige mucosal floor with gentle wet sheen
## - Sculpted rounded ribbed walls (antique rose, muted coral, gentle wine)
## - Open-top cutaway tunnel ribs so the orthogonal isometric camera NEVER loses sight of racers!
## - Textured static barriers, animated golden chevron boost pads, fluid current ribbons
## - Non-clipping half-arches on start & finish gates
## - Ambient bubbles distributed across the ENTIRE winding 5-minute track
## - Welcoming velvety ÚTERO dome & radiant golden Óvulo!

var track_data: TrackData2D
var _egg_mesh: MeshInstance3D
var _egg_ring: MeshInstance3D
var _boost_mats: Array[StandardMaterial3D] = []
var _current_mats: Array[StandardMaterial3D] = []
var _floor_tex: Texture2D
var _floor_nrm: Texture2D
var _wall_tex: Texture2D
var _wall_nrm: Texture2D
var _ut_tex: Texture2D
var _ut_nrm: Texture2D
var _obs_tex: Texture2D
var _obs_nrm: Texture2D
var _boost_tex: Texture2D


func setup(data: TrackData2D) -> void:
	track_data = data
	_load_textures()
	_build_floor_mesh()
	_build_organic_walls()
	_build_cutaway_tunnels()
	_build_side_decor()
	_build_obstacle_meshes()
	_build_boost_pad_meshes()
	_build_fluid_current_meshes()
	_build_shortcut_guides()
	_build_start_gate()
	_build_uterus_finish_chamber()
	_build_zone_lights()
	_build_ambient_bubbles()


func _load_textures() -> void:
	_floor_tex = load("res://assets/textures/bio_floor_albedo.png")
	_floor_nrm = load("res://assets/textures/bio_floor_normal.png")
	_wall_tex = load("res://assets/textures/bio_wall_albedo.png")
	_wall_nrm = load("res://assets/textures/bio_wall_normal.png")
	_ut_tex = load("res://assets/textures/uterus_wall_albedo.png")
	_ut_nrm = load("res://assets/textures/uterus_wall_normal.png")
	if ResourceLoader.exists("res://assets/textures/obstacle_barrier_albedo.png"):
		_obs_tex = load("res://assets/textures/obstacle_barrier_albedo.png")
	if ResourceLoader.exists("res://assets/textures/obstacle_barrier_normal.png"):
		_obs_nrm = load("res://assets/textures/obstacle_barrier_normal.png")
	if ResourceLoader.exists("res://assets/textures/boost_pad_chevrons.png"):
		_boost_tex = load("res://assets/textures/boost_pad_chevrons.png")


func _build_floor_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var n: int = track_data.centerline.size()
	for i in range(n - 1):
		var e0: float = track_data.elevations[i]
		var e1: float = track_data.elevations[i + 1]
		var l0: Vector3 = TrackData2D.to_3d(track_data.left_edge[i], e0)
		var r0: Vector3 = TrackData2D.to_3d(track_data.right_edge[i], e0)
		var l1: Vector3 = TrackData2D.to_3d(track_data.left_edge[i + 1], e1)
		var r1: Vector3 = TrackData2D.to_3d(track_data.right_edge[i + 1], e1)

		var v0: float = float(i) * 0.14
		var v1: float = float(i + 1) * 0.14

		st.set_uv(Vector2(0.0, v0)); st.add_vertex(l0)
		st.set_uv(Vector2(1.0, v0)); st.add_vertex(r0)
		st.set_uv(Vector2(1.0, v1)); st.add_vertex(r1)

		st.set_uv(Vector2(0.0, v0)); st.add_vertex(l0)
		st.set_uv(Vector2(1.0, v1)); st.add_vertex(r1)
		st.set_uv(Vector2(0.0, v1)); st.add_vertex(l1)

	st.generate_normals()
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "BioFloorMesh"
	floor_mesh.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/track_bio_floor.gdshader")
	mat.set_shader_parameter("albedo_tex", _floor_tex)
	mat.set_shader_parameter("normal_tex", _floor_nrm)
	floor_mesh.material_override = mat
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_mesh)


func _build_organic_walls() -> void:
	var wall_mat := ShaderMaterial.new()
	wall_mat.shader = load("res://shaders/wall_blockout.gdshader")
	wall_mat.set_shader_parameter("albedo_tex", _wall_tex)
	wall_mat.set_shader_parameter("normal_tex", _wall_nrm)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Rounded fleshy wall profile with gentle ribs
	var prof: Array[Vector2] = [
		Vector2(0.0, -0.35),
		Vector2(-0.07, 0.85),
		Vector2(0.08, 2.0),
		Vector2(0.32, 2.9),
		Vector2(0.68, 3.1),
		Vector2(1.0, 2.4),
		Vector2(1.08, -0.35),
	]

	var n: int = track_data.centerline.size()
	for i in range(n - 1):
		var rib0: float = 1.0 + 0.12 * sin(float(i) * 0.72)
		var rib1: float = 1.0 + 0.12 * sin(float(i + 1) * 0.72)
		var e0: float = track_data.elevations[i]
		var e1: float = track_data.elevations[i + 1]
		var v0: float = float(i) * 0.16
		var v1: float = float(i + 1) * 0.16

		for side in [-1.0, 1.0]:
			var inner0: Vector2 = track_data.left_edge[i] if side < 0.0 else track_data.right_edge[i]
			var outer0: Vector2 = track_data.left_outer[i] if side < 0.0 else track_data.right_outer[i]
			var inner1: Vector2 = track_data.left_edge[i + 1] if side < 0.0 else track_data.right_edge[i + 1]
			var outer1: Vector2 = track_data.left_outer[i + 1] if side < 0.0 else track_data.right_outer[i + 1]
			var dir0: Vector2 = outer0 - inner0
			var dir1: Vector2 = outer1 - inner1

			for k in range(prof.size() - 1):
				var p0a := inner0 + dir0 * prof[k].x
				var p0b := inner0 + dir0 * prof[k + 1].x
				var p1a := inner1 + dir1 * prof[k].x
				var p1b := inner1 + dir1 * prof[k + 1].x

				var a0 := TrackData2D.to_3d(p0a, e0 + prof[k].y * rib0)
				var b0 := TrackData2D.to_3d(p0b, e0 + prof[k + 1].y * rib0)
				var a1 := TrackData2D.to_3d(p1a, e1 + prof[k].y * rib1)
				var b1 := TrackData2D.to_3d(p1b, e1 + prof[k + 1].y * rib1)

				var u0: float = float(k) / float(prof.size() - 1)
				var u1: float = float(k + 1) / float(prof.size() - 1)

				if side < 0.0:
					st.set_uv(Vector2(u0, v0)); st.add_vertex(a0)
					st.set_uv(Vector2(u1, v0)); st.add_vertex(b0)
					st.set_uv(Vector2(u1, v1)); st.add_vertex(b1)
					st.set_uv(Vector2(u0, v0)); st.add_vertex(a0)
					st.set_uv(Vector2(u1, v1)); st.add_vertex(b1)
					st.set_uv(Vector2(u0, v1)); st.add_vertex(a1)
				else:
					st.set_uv(Vector2(u0, v0)); st.add_vertex(a0)
					st.set_uv(Vector2(u1, v1)); st.add_vertex(b1)
					st.set_uv(Vector2(u1, v0)); st.add_vertex(b0)
					st.set_uv(Vector2(u0, v0)); st.add_vertex(a0)
					st.set_uv(Vector2(u0, v1)); st.add_vertex(a1)
					st.set_uv(Vector2(u1, v1)); st.add_vertex(b1)

	st.generate_normals()
	var walls := MeshInstance3D.new()
	walls.name = "OrganicRibWalls"
	walls.mesh = st.commit()
	walls.material_override = wall_mat
	walls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(walls)


func _build_cutaway_tunnels() -> void:
	# Open-top side ribs that curve inward without covering the middle -> full isometric readability!
	var rib_mat := StandardMaterial3D.new()
	rib_mat.albedo_color = Color(0.82, 0.50, 0.58)
	rib_mat.albedo_texture = _wall_tex
	rib_mat.normal_enabled = true
	rib_mat.normal_texture = _wall_nrm
	rib_mat.roughness = 0.42
	rib_mat.clearcoat_enabled = true
	rib_mat.clearcoat = 0.30

	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = Color(0.90, 0.72, 0.54)
	accent_mat.roughness = 0.30
	accent_mat.emission_enabled = true
	accent_mat.emission = Color(0.90, 0.68, 0.44)
	accent_mat.emission_energy_multiplier = 0.42

	var pillar_mesh := CapsuleMesh.new()
	pillar_mesh.radius = 0.72
	pillar_mesh.height = 6.2
	pillar_mesh.radial_segments = 14
	pillar_mesh.rings = 6

	for r in track_data.tunnel_ranges:
		for i in range(r.x, r.y, 5):
			var yaw: float = TrackData2D.heading_2d_to_yaw_3d(track_data.tangents[i].angle())
			var use_accent: bool = (i % 10 == 0)
			for side in [-1.0, 1.0]:
				var edge_2d: Vector2 = track_data.left_edge[i] if side < 0.0 else track_data.right_edge[i]
				var out_dir: Vector2 = track_data.normals[i] * side
				var pos_2d: Vector2 = edge_2d + out_dir * 42.0
				var holder := Node3D.new()
				holder.position = TrackData2D.to_3d(pos_2d, track_data.elevations[i] + 3.2)
				holder.rotation.y = yaw
				var mi := MeshInstance3D.new()
				mi.mesh = pillar_mesh
				# Tilt gently inward over the track shoulder to evoke a grand open tunnel
				mi.rotation.z = side * 0.44
				mi.material_override = accent_mat if use_accent else rib_mat
				holder.add_child(mi)
				add_child(holder)


func _build_side_decor() -> void:
	# Soft antique-rose & muted-lilac stylized anatomical polyps and gentle warm beads
	var polyp_mat := StandardMaterial3D.new()
	polyp_mat.albedo_color = Color(0.78, 0.46, 0.56)
	polyp_mat.roughness = 0.42
	polyp_mat.clearcoat_enabled = true
	polyp_mat.clearcoat = 0.30

	var lilac_mat := StandardMaterial3D.new()
	lilac_mat.albedo_color = Color(0.72, 0.58, 0.72)
	lilac_mat.roughness = 0.45

	var orb_mat := StandardMaterial3D.new()
	orb_mat.albedo_color = Color(0.92, 0.78, 0.56)
	orb_mat.roughness = 0.25
	orb_mat.emission_enabled = true
	orb_mat.emission = Color(0.90, 0.72, 0.46)
	orb_mat.emission_energy_multiplier = 0.55

	var rng := RandomNumberGenerator.new()
	rng.seed = 202602

	var sph := SphereMesh.new()
	sph.radius = 1.0
	sph.height = 1.9
	sph.radial_segments = 12
	sph.rings = 8

	for i in range(6, track_data.centerline.size() - 10, 8):
		for side in [-1.0, 1.0]:
			var edge: Vector2 = track_data.left_edge[i] if side < 0.0 else track_data.right_edge[i]
			var out_dir: Vector2 = track_data.normals[i] * side
			var pos_2d: Vector2 = edge + out_dir * rng.randf_range(58.0, 145.0)
			var elev: float = track_data.elevations[i] + rng.randf_range(2.2, 3.8)
			var sc: float = rng.randf_range(0.9, 1.85)

			var mi := MeshInstance3D.new()
			mi.mesh = sph
			mi.scale = Vector3.ONE * sc
			mi.position = TrackData2D.to_3d(pos_2d, elev)
			var pick: float = rng.randf()
			mi.material_override = orb_mat if pick < 0.20 else (lilac_mat if pick < 0.45 else polyp_mat)
			add_child(mi)


func _build_obstacle_meshes() -> void:
	var obs_mat := StandardMaterial3D.new()
	obs_mat.albedo_color = Color(0.90, 0.68, 0.70)
	if _obs_tex != null:
		obs_mat.albedo_texture = _obs_tex
	if _obs_nrm != null:
		obs_mat.normal_enabled = true
		obs_mat.normal_texture = _obs_nrm
		obs_mat.normal_scale = 1.15
	obs_mat.roughness = 0.40
	obs_mat.clearcoat_enabled = true
	obs_mat.clearcoat = 0.35

	for i in range(track_data.obstacles.size()):
		var o: Dictionary = track_data.obstacles[i]
		var r3: float = float(o["radius"]) * TrackData2D.WORLD_SCALE
		var cap := CapsuleMesh.new()
		cap.radius = r3 * 0.94
		cap.height = r3 * 2.4
		cap.radial_segments = 20
		var mi := MeshInstance3D.new()
		mi.name = "BioBarrier_%d" % i
		mi.mesh = cap
		mi.position = TrackData2D.to_3d(o["pos"], float(o["elev"]) + r3 * 0.92)
		mi.material_override = obs_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)


func _build_boost_pad_meshes() -> void:
	for i in range(track_data.boost_pads.size()):
		var pad: Dictionary = track_data.boost_pads[i]
		var sz: Vector2 = pad["size"]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.96, 0.88, 0.68)
		if _boost_tex != null:
			mat.albedo_texture = _boost_tex
			mat.emission_texture = _boost_tex
		mat.emission_enabled = true
		mat.emission = Color(0.92, 0.72, 0.38)
		mat.emission_energy_multiplier = 0.72
		mat.roughness = 0.25
		_boost_mats.append(mat)

		var box := BoxMesh.new()
		box.size = Vector3(sz.y * TrackData2D.WORLD_SCALE, 0.08, sz.x * TrackData2D.WORLD_SCALE)
		var mi := MeshInstance3D.new()
		mi.name = "BoostPadVisual_%d" % i
		mi.mesh = box
		mi.position = TrackData2D.to_3d(pad["pos"], float(pad["elev"]) + 0.05)
		mi.rotation.y = TrackData2D.heading_2d_to_yaw_3d(float(pad["angle"]))
		mi.material_override = mat
		add_child(mi)


func _build_fluid_current_meshes() -> void:
	for i in range(track_data.fluid_currents.size()):
		var fc: Dictionary = track_data.fluid_currents[i]
		var sz: Vector2 = fc["size"]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.76, 0.86, 0.90, 0.34)
		if _boost_tex != null:
			mat.albedo_texture = _boost_tex
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.16
		mat.emission_enabled = true
		mat.emission = Color(0.68, 0.82, 0.88)
		mat.emission_energy_multiplier = 0.24
		_current_mats.append(mat)

		var plane := BoxMesh.new()
		plane.size = Vector3(sz.y * TrackData2D.WORLD_SCALE, 0.04, sz.x * TrackData2D.WORLD_SCALE)
		var mi := MeshInstance3D.new()
		mi.name = "FluidCurrentVisual_%d" % i
		mi.mesh = plane
		mi.position = TrackData2D.to_3d(fc["pos"], float(fc["elev"]) + 0.03)
		mi.rotation.y = TrackData2D.heading_2d_to_yaw_3d(float(fc["angle"]))
		mi.material_override = mat
		add_child(mi)


func _build_shortcut_guides() -> void:
	var arrow_mat := StandardMaterial3D.new()
	arrow_mat.albedo_color = Color(0.92, 0.78, 0.42)
	arrow_mat.emission_enabled = true
	arrow_mat.emission = Color(0.90, 0.74, 0.34)
	arrow_mat.emission_energy_multiplier = 0.55

	for idx in track_data.shortcut_marker_indices:
		var pos_2d: Vector2 = track_data.centerline[idx] + track_data.normals[idx] * (0.56 * track_data.half_widths[idx])
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.78
		cone.height = 1.9
		var mi := MeshInstance3D.new()
		mi.mesh = cone
		mi.position = TrackData2D.to_3d(pos_2d, track_data.elevations[idx] + 3.0)
		mi.rotation.x = -PI * 0.5
		mi.rotation.y = TrackData2D.heading_2d_to_yaw_3d(track_data.tangents[idx].angle())
		mi.material_override = arrow_mat
		add_child(mi)


func _build_upper_arch(radius: float, tube_r: float, mat: Material, pos: Vector3, yaw: float, node_name: String) -> void:
	# Clean upper semicircular arch sitting flush on the track floor (no bottom clipping!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 24
	var ring_segs: int = 12
	for s in range(segs):
		var a0: float = float(s) / float(segs) * PI
		var a1: float = float(s + 1) / float(segs) * PI
		for k in range(ring_segs):
			var b0: float = float(k) / float(ring_segs) * TAU
			var b1: float = float(k + 1) / float(ring_segs) * TAU
			var p00 := _arch_pt(radius, tube_r, a0, b0)
			var p10 := _arch_pt(radius, tube_r, a1, b0)
			var p11 := _arch_pt(radius, tube_r, a1, b1)
			var p01 := _arch_pt(radius, tube_r, a0, b1)
			st.add_vertex(p00); st.add_vertex(p10); st.add_vertex(p11)
			st.add_vertex(p00); st.add_vertex(p11); st.add_vertex(p01)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = st.commit()
	mi.position = pos
	mi.rotation.y = yaw
	mi.material_override = mat
	add_child(mi)


func _arch_pt(R: float, r: float, a: float, b: float) -> Vector3:
	var rad: float = R + r * cos(b)
	return Vector3(cos(a) * rad, sin(a) * rad * 0.72, sin(b) * r)


func _build_start_gate() -> void:
	var idx: int = track_data.start_line_index
	var hw3: float = track_data.half_widths[idx] * TrackData2D.WORLD_SCALE

	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.95, 0.90, 0.84)
	line_mat.roughness = 0.30
	line_mat.emission_enabled = true
	line_mat.emission = Color(0.90, 0.72, 0.48)
	line_mat.emission_energy_multiplier = 0.35

	var bar := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(hw3 * 2.0, 0.08, 0.85)
	bar.mesh = bx
	bar.position = TrackData2D.to_3d(track_data.centerline[idx], track_data.elevations[idx] + 0.04)
	bar.rotation.y = TrackData2D.heading_2d_to_yaw_3d(track_data.start_heading)
	bar.material_override = line_mat
	add_child(bar)

	var arch_mat := StandardMaterial3D.new()
	arch_mat.albedo_color = Color(0.88, 0.62, 0.66)
	arch_mat.roughness = 0.38
	arch_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_build_upper_arch(
		hw3 * 1.0,
		0.72,
		arch_mat,
		TrackData2D.to_3d(track_data.centerline[idx], track_data.elevations[idx]),
		TrackData2D.heading_2d_to_yaw_3d(track_data.start_heading),
		"StartArch"
	)


func _build_uterus_finish_chamber() -> void:
	var fin_pos := track_data.get_finish_position_2d()
	var fin_angle := track_data.get_finish_angle()
	var fin_elev := track_data.get_finish_elevation()
	var fin_hw3 := track_data.get_finish_half_width() * TrackData2D.WORLD_SCALE

	var ut_mat := StandardMaterial3D.new()
	ut_mat.albedo_color = Color(0.94, 0.82, 0.84)
	ut_mat.albedo_texture = _ut_tex
	ut_mat.normal_enabled = true
	ut_mat.normal_texture = _ut_nrm
	ut_mat.roughness = 0.38
	ut_mat.clearcoat_enabled = true
	ut_mat.clearcoat = 0.35

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(0.90, 0.76, 0.42)
	gold_mat.metallic = 0.45
	gold_mat.roughness = 0.28
	gold_mat.emission_enabled = true
	gold_mat.emission = Color(0.90, 0.74, 0.38)
	gold_mat.emission_energy_multiplier = 0.55
	gold_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var fin_bar := MeshInstance3D.new()
	var fb := BoxMesh.new()
	fb.size = Vector3(fin_hw3 * 2.0, 0.10, 1.65)
	fin_bar.mesh = fb
	fin_bar.position = TrackData2D.to_3d(fin_pos, fin_elev + 0.05)
	fin_bar.rotation.y = TrackData2D.heading_2d_to_yaw_3d(fin_angle)
	fin_bar.material_override = gold_mat
	add_child(fin_bar)

	_build_upper_arch(
		fin_hw3 * 1.0,
		0.95,
		gold_mat,
		TrackData2D.to_3d(fin_pos, fin_elev),
		TrackData2D.heading_2d_to_yaw_3d(fin_angle),
		"UterusFinishArch"
	)

	var egg_pos_2d := track_data.centerline[track_data.centerline.size() - 6]
	var dome_pos_2d := track_data.centerline[track_data.centerline.size() - 1] + track_data.tangents[track_data.centerline.size() - 1] * 560.0
	var dome := MeshInstance3D.new()
	var d_sph := SphereMesh.new()
	d_sph.radius = fin_hw3 * 1.48
	d_sph.height = fin_hw3 * 2.35
	d_sph.radial_segments = 32
	d_sph.rings = 16
	dome.mesh = d_sph
	dome.position = TrackData2D.to_3d(dome_pos_2d, fin_elev + 3.2)
	dome.material_override = ut_mat
	add_child(dome)

	_egg_mesh = MeshInstance3D.new()
	var egg_sph := SphereMesh.new()
	egg_sph.radius = 4.2
	egg_sph.height = 8.4
	egg_sph.radial_segments = 40
	egg_sph.rings = 22
	_egg_mesh.mesh = egg_sph
	_egg_mesh.position = TrackData2D.to_3d(egg_pos_2d, fin_elev + 4.4)
	var egg_mat := StandardMaterial3D.new()
	egg_mat.albedo_color = Color(0.96, 0.90, 0.78)
	egg_mat.roughness = 0.22
	egg_mat.clearcoat_enabled = true
	egg_mat.clearcoat = 0.55
	egg_mat.emission_enabled = true
	egg_mat.emission = Color(0.95, 0.78, 0.48)
	egg_mat.emission_energy_multiplier = 0.65
	_egg_mesh.material_override = egg_mat
	add_child(_egg_mesh)

	_egg_ring = MeshInstance3D.new()
	var ring_m := TorusMesh.new()
	ring_m.inner_radius = 5.6
	ring_m.outer_radius = 6.2
	_egg_ring.mesh = ring_m
	_egg_ring.position = _egg_mesh.position
	_egg_ring.material_override = gold_mat
	add_child(_egg_ring)


func _build_zone_lights() -> void:
	for z in track_data.zone_lights:
		var l := OmniLight3D.new()
		l.light_color = z["color"]
		l.light_energy = float(z["energy"])
		l.omni_range = float(z["range"])
		l.position = TrackData2D.to_3d(z["pos"], float(z["elev"]))
		add_child(l)


func _build_ambient_bubbles() -> void:
	# Distribute ambient bubble emitters along the entire winding 5-minute track!
	var bmesh := SphereMesh.new()
	bmesh.radius = 0.48
	bmesh.height = 0.96
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.95, 0.86, 0.90, 0.30)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.roughness = 0.14
	bmat.emission_enabled = true
	bmat.emission = Color(0.92, 0.76, 0.84)
	bmat.emission_energy_multiplier = 0.16
	bmesh.material = bmat

	var n: int = track_data.centerline.size()
	for idx in range(20, n - 10, 62):
		var em := GPUParticles3D.new()
		em.name = "AmbientBubbles_%d" % idx
		em.amount = 22
		em.lifetime = 6.0
		em.position = TrackData2D.to_3d(track_data.centerline[idx], track_data.elevations[idx] + 3.2)
		em.visibility_aabb = AABB(Vector3(-42, -10, -42), Vector3(84, 24, 84))

		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(26.0, 3.0, 26.0)
		pm.gravity = Vector3(0.0, 0.65, 0.0)
		pm.initial_velocity_min = 0.15
		pm.initial_velocity_max = 0.55
		pm.scale_min = 0.25
		pm.scale_max = 0.68
		em.process_material = pm
		em.draw_pass_1 = bmesh
		add_child(em)


func _process(delta: float) -> void:
	var t: float = Time.get_ticks_msec() * 0.001
	if _egg_mesh != null:
		_egg_mesh.rotation.y += delta * 0.45
		var s: float = 1.0 + sin(t * 2.2) * 0.04
		_egg_mesh.scale = Vector3.ONE * s
	if _egg_ring != null:
		_egg_ring.rotation = Vector3(t * 0.55, t * 0.85, t * 0.3)
	for i in range(_boost_mats.size()):
		var pulse: float = 0.58 + 0.22 * sin(t * 5.2 + float(i) * 0.7)
		_boost_mats[i].emission_energy_multiplier = pulse
		_boost_mats[i].uv1_offset.y = fmod(-t * 1.15, 1.0)
	for i in range(_current_mats.size()):
		_current_mats[i].uv1_offset.y = fmod(-t * 0.68, 1.0)
