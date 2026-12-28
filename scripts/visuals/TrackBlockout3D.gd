class_name TrackBlockout3D
extends Node3D

## Builds the vibrant, cartoonish 3D organic biological race course directly from TrackData2D:
## - Textured pink/coral wet mucosal floor with normal maps & flowing sheen
## - Sculpted rounded ribbed pinkish-reddish walls (NOT flat slabs!)
## - Organic arched tunnels with warm glowing orange/pink skylight rings
## - Side anatomical cartoon details (polyps, glowing clusters, floating ambient bubbles)
## - Animated golden-orange boost chevrons & shortcut guidance markers
## - Grand rounded, welcoming golden-pink ÚTERO finish cathedral & glowing Óvulo!

var track_data: TrackData2D
var _egg_mesh: MeshInstance3D
var _egg_ring: MeshInstance3D
var _ambient_bubbles: GPUParticles3D
var _boost_mats: Array[StandardMaterial3D] = []
var _floor_tex: Texture2D
var _floor_nrm: Texture2D
var _wall_tex: Texture2D
var _wall_nrm: Texture2D
var _ut_tex: Texture2D
var _ut_nrm: Texture2D


func setup(data: TrackData2D) -> void:
	track_data = data
	_load_textures()
	_build_floor_mesh()
	_build_organic_walls()
	_build_organic_tunnels()
	_build_side_decor()
	_build_obstacle_meshes()
	_build_boost_pad_meshes()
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

		var v0: float = float(i) * 0.22
		var v1: float = float(i + 1) * 0.22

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
	# Rounded multi-profile organic fleshy walls with subtle pulsing rib bulges
	var wall_mat := ShaderMaterial.new()
	wall_mat.shader = load("res://shaders/wall_blockout.gdshader")
	wall_mat.set_shader_parameter("albedo_tex", _wall_tex)
	wall_mat.set_shader_parameter("normal_tex", _wall_nrm)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Rounded cross-section profile (outward offset fraction, height)
	var prof: Array[Vector2] = [
		Vector2(0.0, -0.35),
		Vector2(-0.08, 0.85),
		Vector2(0.06, 2.05),
		Vector2(0.32, 3.05),
		Vector2(0.68, 3.25),
		Vector2(1.0, 2.55),
		Vector2(1.08, -0.35),
	]

	var n: int = track_data.centerline.size()
	for i in range(n - 1):
		var rib0: float = 1.0 + 0.14 * sin(float(i) * 0.85)
		var rib1: float = 1.0 + 0.14 * sin(float(i + 1) * 0.85)
		var e0: float = track_data.elevations[i]
		var e1: float = track_data.elevations[i + 1]
		var v0: float = float(i) * 0.18
		var v1: float = float(i + 1) * 0.18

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


func _build_organic_tunnels() -> void:
	var arch_mat := StandardMaterial3D.new()
	arch_mat.albedo_color = Color(0.95, 0.42, 0.56)
	arch_mat.albedo_texture = _wall_tex
	arch_mat.normal_enabled = true
	arch_mat.normal_texture = _wall_nrm
	arch_mat.roughness = 0.22
	arch_mat.clearcoat_enabled = true
	arch_mat.clearcoat = 0.9

	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = Color(1.0, 0.72, 0.44)
	glow_mat.emission_enabled = true
	glow_mat.emission = Color(1.0, 0.56, 0.28)
	glow_mat.emission_energy_multiplier = 2.6

	for r in track_data.tunnel_ranges:
		for i in range(r.x, r.y, 4):
			var hw3: float = track_data.half_widths[i] * TrackData2D.WORLD_SCALE * 1.04
			var torus := TorusMesh.new()
			torus.inner_radius = hw3 * 0.92
			torus.outer_radius = hw3 * 1.18
			torus.rings = 24
			torus.ring_segments = 14

			var mi := MeshInstance3D.new()
			mi.mesh = torus
			mi.position = TrackData2D.to_3d(track_data.centerline[i], track_data.elevations[i] + 0.3)
			mi.rotation.y = TrackData2D.heading_2d_to_yaw_3d(track_data.tangents[i].angle())
			mi.rotation.x = PI * 0.5
			mi.scale = Vector3(1.0, 0.85, 0.92)
			mi.material_override = glow_mat if (i % 8 == 0) else arch_mat
			add_child(mi)


func _build_side_decor() -> void:
	# Stylized cartoon anatomical side polyps, glowing orbs & coral clusters
	var polyp_mat := StandardMaterial3D.new()
	polyp_mat.albedo_color = Color(1.0, 0.50, 0.62)
	polyp_mat.roughness = 0.20
	polyp_mat.clearcoat_enabled = true
	polyp_mat.clearcoat = 1.0

	var glow_orb_mat := StandardMaterial3D.new()
	glow_orb_mat.albedo_color = Color(1.0, 0.84, 0.42)
	glow_orb_mat.emission_enabled = true
	glow_orb_mat.emission = Color(1.0, 0.64, 0.32)
	glow_orb_mat.emission_energy_multiplier = 2.0

	var rng := RandomNumberGenerator.new()
	rng.seed = 2026

	for i in range(6, track_data.centerline.size() - 8, 5):
		for side in [-1.0, 1.0]:
			var edge: Vector2 = track_data.left_edge[i] if side < 0.0 else track_data.right_edge[i]
			var out_dir: Vector2 = track_data.normals[i] * side
			var pos_2d: Vector2 = edge + out_dir * rng.randf_range(38.0, 96.0)
			var elev: float = track_data.elevations[i] + rng.randf_range(2.6, 4.1)

			var mi := MeshInstance3D.new()
			var sph := SphereMesh.new()
			var rad: float = rng.randf_range(0.75, 1.65)
			sph.radius = rad
			sph.height = rad * 1.9
			sph.radial_segments = 14
			sph.rings = 8
			mi.mesh = sph
			mi.position = TrackData2D.to_3d(pos_2d, elev)
			mi.material_override = glow_orb_mat if rng.randf() < 0.26 else polyp_mat
			add_child(mi)


func _build_obstacle_meshes() -> void:
	var obs_mat := StandardMaterial3D.new()
	obs_mat.albedo_color = Color(0.92, 0.26, 0.44)
	obs_mat.albedo_texture = _wall_tex
	obs_mat.normal_enabled = true
	obs_mat.normal_texture = _wall_nrm
	obs_mat.roughness = 0.20
	obs_mat.clearcoat_enabled = true
	obs_mat.clearcoat = 1.0
	obs_mat.emission_enabled = true
	obs_mat.emission = Color(0.95, 0.28, 0.38)
	obs_mat.emission_energy_multiplier = 0.35

	for i in range(track_data.obstacles.size()):
		var o: Dictionary = track_data.obstacles[i]
		var r3: float = float(o["radius"]) * TrackData2D.WORLD_SCALE
		var cap := CapsuleMesh.new()
		cap.radius = r3 * 0.94
		cap.height = r3 * 2.5
		cap.radial_segments = 20
		var mi := MeshInstance3D.new()
		mi.name = "BioBarrier_%d" % i
		mi.mesh = cap
		mi.position = TrackData2D.to_3d(o["pos"], float(o["elev"]) + 1.05)
		mi.material_override = obs_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)


func _build_boost_pad_meshes() -> void:
	for i in range(track_data.boost_pads.size()):
		var pad: Dictionary = track_data.boost_pads[i]
		var sz: Vector2 = pad["size"]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.78, 0.16)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.52, 0.12)
		mat.emission_energy_multiplier = 3.2
		mat.roughness = 0.12
		_boost_mats.append(mat)

		var box := BoxMesh.new()
		box.size = Vector3(sz.y * TrackData2D.WORLD_SCALE, 0.10, sz.x * TrackData2D.WORLD_SCALE)
		var mi := MeshInstance3D.new()
		mi.name = "BoostPadVisual_%d" % i
		mi.mesh = box
		mi.position = TrackData2D.to_3d(pad["pos"], float(pad["elev"]) + 0.05)
		mi.rotation.y = TrackData2D.heading_2d_to_yaw_3d(float(pad["angle"]))
		mi.material_override = mat
		add_child(mi)


func _build_shortcut_guides() -> void:
	var arrow_mat := StandardMaterial3D.new()
	arrow_mat.albedo_color = Color(1.0, 0.90, 0.25)
	arrow_mat.emission_enabled = true
	arrow_mat.emission = Color(1.0, 0.78, 0.18)
	arrow_mat.emission_energy_multiplier = 2.8

	for idx in track_data.shortcut_marker_indices:
		var pos_2d: Vector2 = track_data.centerline[idx] + track_data.normals[idx] * (0.62 * track_data.half_widths[idx])
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.65
		cone.height = 1.6
		var mi := MeshInstance3D.new()
		mi.mesh = cone
		mi.position = TrackData2D.to_3d(pos_2d, track_data.elevations[idx] + 2.8)
		mi.rotation.x = -PI * 0.5
		mi.rotation.y = TrackData2D.heading_2d_to_yaw_3d(track_data.tangents[idx].angle())
		mi.material_override = arrow_mat
		add_child(mi)


func _build_start_gate() -> void:
	var idx: int = track_data.start_line_index
	var hw3: float = track_data.half_widths[idx] * TrackData2D.WORLD_SCALE

	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(1.0, 0.95, 0.85)
	line_mat.emission_enabled = true
	line_mat.emission = Color(1.0, 0.72, 0.28)
	line_mat.emission_energy_multiplier = 1.4

	var bar := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(hw3 * 2.0, 0.08, 0.68)
	bar.mesh = bx
	bar.position = TrackData2D.to_3d(track_data.centerline[idx], track_data.elevations[idx] + 0.04)
	bar.rotation.y = TrackData2D.heading_2d_to_yaw_3d(track_data.start_heading)
	bar.material_override = line_mat
	add_child(bar)

	# Warm coral starting arch
	var arch := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = hw3 * 0.95
	torus.outer_radius = hw3 * 1.12
	arch.mesh = torus
	arch.position = TrackData2D.to_3d(track_data.centerline[idx], track_data.elevations[idx] + 0.2)
	arch.rotation.y = TrackData2D.heading_2d_to_yaw_3d(track_data.start_heading)
	arch.rotation.x = PI * 0.5
	arch.scale = Vector3(1.0, 0.75, 0.9)
	arch.material_override = line_mat
	add_child(arch)


func _build_uterus_finish_chamber() -> void:
	# Grand rounded, welcoming pink-red-gold cartoon ÚTERO cathedral!
	var fin_pos := track_data.get_finish_position_2d()
	var fin_angle := track_data.get_finish_angle()
	var fin_elev := track_data.get_finish_elevation()
	var fin_hw3 := track_data.get_finish_half_width() * TrackData2D.WORLD_SCALE

	var ut_mat := StandardMaterial3D.new()
	ut_mat.albedo_color = Color(1.0, 0.78, 0.84)
	ut_mat.albedo_texture = _ut_tex
	ut_mat.normal_enabled = true
	ut_mat.normal_texture = _ut_nrm
	ut_mat.roughness = 0.20
	ut_mat.clearcoat_enabled = true
	ut_mat.clearcoat = 0.95
	ut_mat.emission_enabled = true
	ut_mat.emission = Color(1.0, 0.42, 0.58)
	ut_mat.emission_energy_multiplier = 0.25

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(1.0, 0.86, 0.30)
	gold_mat.metallic = 0.65
	gold_mat.roughness = 0.16
	gold_mat.emission_enabled = true
	gold_mat.emission = Color(1.0, 0.72, 0.22)
	gold_mat.emission_energy_multiplier = 2.8

	# Golden checkered finish bar
	var fin_bar := MeshInstance3D.new()
	var fb := BoxMesh.new()
	fb.size = Vector3(fin_hw3 * 2.0, 0.12, 1.35)
	fin_bar.mesh = fb
	fin_bar.position = TrackData2D.to_3d(fin_pos, fin_elev + 0.06)
	fin_bar.rotation.y = TrackData2D.heading_2d_to_yaw_3d(fin_angle)
	fin_bar.material_override = gold_mat
	add_child(fin_bar)

	# Grand golden-pink entrance arch
	var arch := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = fin_hw3 * 0.95
	torus.outer_radius = fin_hw3 * 1.18
	arch.mesh = torus
	arch.position = TrackData2D.to_3d(fin_pos, fin_elev + 0.2)
	arch.rotation.y = TrackData2D.heading_2d_to_yaw_3d(fin_angle)
	arch.rotation.x = PI * 0.5
	arch.scale = Vector3(1.0, 0.78, 0.95)
	arch.material_override = gold_mat
	add_child(arch)

	# Rounded welcoming alcove dome behind the goal (cartoon Uterus backdrop)
	var egg_pos_2d := track_data.centerline[track_data.centerline.size() - 5]
	var dome_pos_2d := track_data.centerline[track_data.centerline.size() - 1] + track_data.tangents[track_data.centerline.size() - 1] * 420.0
	var dome := MeshInstance3D.new()
	var d_sph := SphereMesh.new()
	d_sph.radius = fin_hw3 * 1.45
	d_sph.height = fin_hw3 * 2.4
	d_sph.radial_segments = 36
	d_sph.rings = 18
	dome.mesh = d_sph
	dome.position = TrackData2D.to_3d(dome_pos_2d, fin_elev + 2.8)
	dome.material_override = ut_mat
	add_child(dome)

	# Giant shimmering radiant Óvulo target framed in front of the dome!
	_egg_mesh = MeshInstance3D.new()
	var egg_sph := SphereMesh.new()
	egg_sph.radius = 3.4
	egg_sph.height = 6.8
	egg_sph.radial_segments = 48
	egg_sph.rings = 24
	_egg_mesh.mesh = egg_sph
	_egg_mesh.position = TrackData2D.to_3d(egg_pos_2d, fin_elev + 3.6)
	var egg_mat := StandardMaterial3D.new()
	egg_mat.albedo_color = Color(1.0, 0.94, 0.84)
	egg_mat.roughness = 0.08
	egg_mat.clearcoat_enabled = true
	egg_mat.clearcoat = 1.0
	egg_mat.emission_enabled = true
	egg_mat.emission = Color(1.0, 0.72, 0.36)
	egg_mat.emission_energy_multiplier = 2.6
	_egg_mesh.material_override = egg_mat
	add_child(_egg_mesh)

	_egg_ring = MeshInstance3D.new()
	var ring_m := TorusMesh.new()
	ring_m.inner_radius = 4.6
	ring_m.outer_radius = 5.15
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
	_ambient_bubbles = GPUParticles3D.new()
	_ambient_bubbles.name = "FloatingAmbientBubbles"
	_ambient_bubbles.amount = 110
	_ambient_bubbles.lifetime = 6.5
	_ambient_bubbles.position = Vector3(0.0, 4.0, -220.0)
	_ambient_bubbles.visibility_aabb = AABB(Vector3(-60, -10, -280), Vector3(120, 30, 560))

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(44.0, 5.0, 240.0)
	pm.gravity = Vector3(0.0, 0.9, 0.0)
	pm.initial_velocity_min = 0.2
	pm.initial_velocity_max = 0.9
	pm.scale_min = 0.16
	pm.scale_max = 0.58
	pm.color = Color(1.0, 0.85, 0.92, 0.5)
	_ambient_bubbles.process_material = pm

	var bmesh := SphereMesh.new()
	bmesh.radius = 0.5
	bmesh.height = 1.0
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.88, 0.95, 0.36)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.roughness = 0.05
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.65, 0.78)
	bmat.emission_energy_multiplier = 0.9
	bmesh.material = bmat
	_ambient_bubbles.draw_pass_1 = bmesh
	add_child(_ambient_bubbles)


func _process(delta: float) -> void:
	var t: float = Time.get_ticks_msec() * 0.001
	if _egg_mesh != null:
		_egg_mesh.rotation.y += delta * 0.55
		var s: float = 1.0 + sin(t * 2.6) * 0.05
		_egg_mesh.scale = Vector3.ONE * s
	if _egg_ring != null:
		_egg_ring.rotation = Vector3(t * 0.7, t * 1.1, t * 0.4)
	for i in range(_boost_mats.size()):
		var pulse: float = 2.4 + 1.35 * sin(t * 6.5 + float(i) * 0.8)
		_boost_mats[i].emission_energy_multiplier = pulse
