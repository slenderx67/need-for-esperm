class_name SpermVisual3D
extends Node3D

## Expressive cartoon 3D mascot sperm racer (v0.2):
## - Calibrated non-blown-out materials so Carlos (pearl white), Gui (GRAPHITE BLACK),
##   Juão (coral pink), and Vitu (golden yellow) are unmistakably distinct!
## - Big, crisp, isometric-readable eyes (with dark outline rim, iris, pupil, catchlight)
## - Personality-tailored eyebrows & expressive smiles/smirks angled toward the camera!
## - Speed-reactive 16-segment swimming tail, boost/hit/victory/defeat animations,
##   green CAMISINHA NEON bubble shield, and subtle ground marker under the player!

const TAIL_SEGMENTS: int = 16
const TAIL_SEGMENT_LEN: float = 0.24
const VISUAL_SCALE: float = 1.22

var racer: Racer2D
var _body_pivot: Node3D
var _head_mesh: MeshInstance3D
var _head_mat: ShaderMaterial
var _tail_nodes: Array[Node3D] = []
var _tail_mat: ShaderMaterial
var _mouth_mesh: MeshInstance3D
var _mouth_smile_left: MeshInstance3D
var _mouth_smile_right: MeshInstance3D
var _left_brow: MeshInstance3D
var _right_brow: MeshInstance3D
var _shield_mesh: MeshInstance3D
var _player_ring: MeshInstance3D
var _aura_light: OmniLight3D
var _trail_particles: GPUParticles3D
var _wave_phase: float = 0.0
var _smooth_steer: float = 0.0
var _smooth_yaw: float = 0.0
var _win_time: float = 0.0


func setup(target_racer: Racer2D) -> void:
	racer = target_racer
	_build_visual()
	global_position = TrackData2D.to_3d(racer.global_position, racer.current_elevation + 0.72)
	_smooth_yaw = TrackData2D.heading_2d_to_yaw_3d(racer.heading)
	rotation.y = _smooth_yaw


func _build_visual() -> void:
	_body_pivot = Node3D.new()
	_body_pivot.name = "BodyPivot"
	_body_pivot.scale = Vector3.ONE * VISUAL_SCALE
	add_child(_body_pivot)

	var is_dark_body: bool = racer.body_tint.get_luminance() < 0.22

	var sperm_shader: Shader = load("res://shaders/sperm_organic.gdshader")
	_head_mat = ShaderMaterial.new()
	_head_mat.shader = sperm_shader
	_head_mat.set_shader_parameter("base_color", racer.body_tint)
	_head_mat.set_shader_parameter("subsurface_color", racer.accent_color)
	_head_mat.set_shader_parameter("rim_color", Color(0.56, 0.64, 0.72) if is_dark_body else racer.body_tint.lightened(0.18))
	_head_mat.set_shader_parameter("roughness_val", 0.30 if is_dark_body else 0.38)
	_head_mat.set_shader_parameter("clearcoat_val", 0.48 if is_dark_body else 0.32)
	_head_mat.set_shader_parameter("rim_strength", 0.52 if is_dark_body else 0.22)
	_head_mat.set_shader_parameter("emission_boost", 0.02 if is_dark_body else 0.04)

	_tail_mat = _head_mat.duplicate() as ShaderMaterial
	_tail_mat.set_shader_parameter("emission_boost", 0.03 if is_dark_body else 0.05)

	# Rounded plump cartoon mascot head
	_head_mesh = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.58
	sphere.height = 1.08
	sphere.radial_segments = 32
	sphere.rings = 18
	_head_mesh.mesh = sphere
	_head_mesh.scale = Vector3(0.98, 0.84, 1.30)
	_head_mesh.material_override = _head_mat
	_head_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_body_pivot.add_child(_head_mesh)

	# Isometric-friendly face placed clearly on upper-front slope!
	_build_eyes_and_brows(is_dark_body)
	_build_mouth(is_dark_body)

	# Subtle rosy cheek dots (muted for graphite Gui so it looks cute & sharp)
	var cheek_mat := StandardMaterial3D.new()
	cheek_mat.albedo_color = Color(0.86, 0.44, 0.54, 0.65) if not is_dark_body else Color(0.42, 0.48, 0.52, 0.48)
	cheek_mat.roughness = 0.45
	for side in [-1.0, 1.0]:
		var ck := MeshInstance3D.new()
		var cm := SphereMesh.new()
		cm.radius = 0.085
		cm.height = 0.09
		ck.mesh = cm
		ck.scale = Vector3(1.25, 0.6, 0.5)
		ck.position = Vector3(side * 0.34, 0.25, -0.45)
		ck.material_override = cheek_mat
		_body_pivot.add_child(ck)

	# Soft neck / collar
	var midpiece := MeshInstance3D.new()
	var mid_cyl := CapsuleMesh.new()
	mid_cyl.radius = 0.22
	mid_cyl.height = 0.56
	midpiece.mesh = mid_cyl
	midpiece.rotation.x = PI * 0.5
	midpiece.position = Vector3(0.0, 0.0, 0.64)
	midpiece.material_override = _tail_mat
	_body_pivot.add_child(midpiece)

	# Articulated 16-segment tapering swimming tail
	for i in range(TAIL_SEGMENTS):
		var t: float = float(i) / float(TAIL_SEGMENTS - 1)
		var seg_pivot := Node3D.new()
		seg_pivot.name = "TailSeg_%d" % i

		var seg_mesh := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = lerpf(0.15, 0.032, pow(t, 0.78))
		cap.height = TAIL_SEGMENT_LEN * 1.56
		cap.radial_segments = 10
		cap.rings = 4
		seg_mesh.mesh = cap
		seg_mesh.rotation.x = PI * 0.5
		seg_mesh.position = Vector3(0.0, 0.0, TAIL_SEGMENT_LEN * 0.5)
		seg_mesh.material_override = _tail_mat
		seg_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		seg_pivot.add_child(seg_mesh)

		_body_pivot.add_child(seg_pivot)
		_tail_nodes.append(seg_pivot)

	# Green CAMISINHA NEON protective bubble shield
	_shield_mesh = MeshInstance3D.new()
	var sh_sphere := SphereMesh.new()
	sh_sphere.radius = 1.28
	sh_sphere.height = 2.5
	sh_sphere.radial_segments = 28
	sh_sphere.rings = 14
	_shield_mesh.mesh = sh_sphere
	_shield_mesh.scale = Vector3(1.0, 0.88, 1.30)
	var sh_mat := ShaderMaterial.new()
	sh_mat.shader = load("res://shaders/condom_shield.gdshader")
	_shield_mesh.material_override = sh_mat
	_shield_mesh.visible = false
	_body_pivot.add_child(_shield_mesh)

	# Subtle ground marker ring under the player (Carlos) for instant readability in wide ortho view
	if racer.is_player:
		_player_ring = MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 1.18
		ring.outer_radius = 1.36
		ring.rings = 28
		ring.ring_segments = 8
		_player_ring.mesh = ring
		_player_ring.position = Vector3(0.0, -0.58, 0.0)
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(0.36, 0.72, 0.94, 0.65)
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_player_ring.material_override = rmat
		add_child(_player_ring)

	# Gentle mascot accent light (subtle, never washes out faces!)
	_aura_light = OmniLight3D.new()
	_aura_light.light_color = Color(0.75, 0.84, 0.94) if is_dark_body else racer.accent_color
	_aura_light.light_energy = 0.55 if racer.is_player else 0.25
	_aura_light.omni_range = 4.6
	_aura_light.position = Vector3(0.0, 1.2, 0.0)
	add_child(_aura_light)

	# Fluid splash trail behind the tail
	_trail_particles = GPUParticles3D.new()
	_trail_particles.position = Vector3(0.0, 0.0, 0.95)
	_trail_particles.amount = 34
	_trail_particles.lifetime = 0.52
	_trail_particles.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.14, 1.0)
	pm.spread = 26.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 2.6
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.11
	pm.scale_max = 0.28
	pm.color = Color(0.72, 0.76, 0.80, 0.65) if is_dark_body else Color(racer.body_tint.r, racer.body_tint.g, racer.body_tint.b, 0.68)
	_trail_particles.process_material = pm

	var p_mesh := SphereMesh.new()
	p_mesh.radius = 0.34
	p_mesh.height = 0.68
	var p_mat := StandardMaterial3D.new()
	p_mat.albedo_color = Color(0.84, 0.86, 0.90, 0.52) if is_dark_body else Color(0.95, 0.90, 0.92, 0.52)
	p_mat.roughness = 0.25
	p_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p_mesh.material = p_mat
	_trail_particles.draw_pass_1 = p_mesh
	_body_pivot.add_child(_trail_particles)


func _build_eyes_and_brows(is_dark_body: bool) -> void:
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(0.18, 0.18, 0.22) if not is_dark_body else Color(0.56, 0.62, 0.66)
	rim_mat.roughness = 0.4

	var sclera_mat := StandardMaterial3D.new()
	sclera_mat.albedo_color = Color(0.96, 0.96, 0.98)
	sclera_mat.roughness = 0.16

	var iris_mat := StandardMaterial3D.new()
	iris_mat.albedo_color = racer.eye_color
	iris_mat.roughness = 0.14
	iris_mat.emission_enabled = true
	iris_mat.emission = racer.eye_color
	iris_mat.emission_energy_multiplier = 0.18 if is_dark_body else 0.08

	var pupil_mat := StandardMaterial3D.new()
	pupil_mat.albedo_color = Color(0.05, 0.04, 0.08)
	pupil_mat.roughness = 0.08

	var catch_mat := StandardMaterial3D.new()
	catch_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	catch_mat.albedo_color = Color(0.98, 0.98, 1.0)

	var brow_mat := StandardMaterial3D.new()
	brow_mat.albedo_color = Color(0.16, 0.16, 0.20) if not is_dark_body else Color(0.68, 0.72, 0.76)
	brow_mat.roughness = 0.35

	var eye_scale: float = 1.18 if racer.personality_id == 2 else 1.06
	for side in [-1.0, 1.0]:
		var eye_root := Node3D.new()
		# Raised higher on the dome & slightly pitched up so isometric camera sees eyes crisply!
		eye_root.position = Vector3(side * 0.23, 0.37, -0.37)
		eye_root.rotation.x = 0.48
		eye_root.scale = Vector3.ONE * eye_scale

		# Subtle outline rim behind sclera for instant readability on white/yellow heads
		var rim := MeshInstance3D.new()
		var rm_m := SphereMesh.new()
		rm_m.radius = 0.168
		rm_m.height = 0.336
		rim.mesh = rm_m
		rim.position = Vector3(0.0, -0.01, 0.02)
		rim.material_override = rim_mat
		eye_root.add_child(rim)

		var sclera := MeshInstance3D.new()
		var sc_m := SphereMesh.new()
		sc_m.radius = 0.152
		sc_m.height = 0.304
		sclera.mesh = sc_m
		sclera.material_override = sclera_mat
		eye_root.add_child(sclera)

		var iris := MeshInstance3D.new()
		var ir_m := SphereMesh.new()
		ir_m.radius = 0.104
		ir_m.height = 0.208
		iris.mesh = ir_m
		iris.position = Vector3(0.0, 0.035, -0.095)
		iris.material_override = iris_mat
		eye_root.add_child(iris)

		var pupil := MeshInstance3D.new()
		var pu_m := SphereMesh.new()
		pu_m.radius = 0.062
		pu_m.height = 0.124
		pupil.mesh = pu_m
		pupil.position = Vector3(0.0, 0.045, -0.135)
		pupil.material_override = pupil_mat
		eye_root.add_child(pupil)

		var catch := MeshInstance3D.new()
		var ca_m := SphereMesh.new()
		ca_m.radius = 0.032
		ca_m.height = 0.064
		catch.mesh = ca_m
		catch.position = Vector3(side * -0.036, 0.088, -0.155)
		catch.material_override = catch_mat
		eye_root.add_child(catch)

		_body_pivot.add_child(eye_root)

		# Expressive eyebrows tailored per official character
		var brow := MeshInstance3D.new()
		var br_m := BoxMesh.new()
		br_m.size = Vector3(0.25, 0.056, 0.07)
		brow.mesh = br_m
		brow.material_override = brow_mat
		brow.position = Vector3(side * 0.23, 0.56, -0.32)
		brow.rotation.x = 0.38
		var base_tilt: float = 0.0
		match racer.personality_id:
			0: base_tilt = -side * 0.16 # Carlos: friendly confident
			1: base_tilt = -side * 0.34 # Gui: provocative competitive
			2: base_tilt = side * 0.18  # Juão: funny goofy raised
			3: base_tilt = -side * 0.44 # Vitu: mischievous rival V-brow
		brow.rotation.z = base_tilt
		_body_pivot.add_child(brow)
		if side < 0.0:
			_left_brow = brow
		else:
			_right_brow = brow


func _build_mouth(is_dark_body: bool) -> void:
	# High-contrast mouth raised on the front-upper slope so it reads clearly in isometric!
	var m_mat := StandardMaterial3D.new()
	m_mat.albedo_color = Color(0.52, 0.12, 0.20) if not is_dark_body else Color(0.86, 0.88, 0.90)
	m_mat.roughness = 0.28

	_mouth_mesh = MeshInstance3D.new()
	var m_cap := CapsuleMesh.new()
	m_cap.radius = 0.058
	m_cap.height = 0.28
	_mouth_mesh.mesh = m_cap
	_mouth_mesh.rotation.z = PI * 0.5
	_mouth_mesh.position = Vector3(0.0, 0.26, -0.60)
	_mouth_mesh.material_override = m_mat
	_body_pivot.add_child(_mouth_mesh)

	# Smile corner caps for unmistakable personality expressions
	var c_cap := CapsuleMesh.new()
	c_cap.radius = 0.044
	c_cap.height = 0.15

	_mouth_smile_left = MeshInstance3D.new()
	_mouth_smile_left.mesh = c_cap
	_mouth_smile_left.position = Vector3(-0.14, 0.30, -0.57)
	_mouth_smile_left.rotation.z = 0.72 if racer.personality_id != 1 else 0.18
	_mouth_smile_left.material_override = m_mat
	_body_pivot.add_child(_mouth_smile_left)

	_mouth_smile_right = MeshInstance3D.new()
	_mouth_smile_right.mesh = c_cap
	_mouth_smile_right.position = Vector3(0.14, 0.30, -0.57)
	_mouth_smile_right.rotation.z = -0.78 if racer.personality_id == 1 else -0.66
	_mouth_smile_right.material_override = m_mat
	_body_pivot.add_child(_mouth_smile_right)


func _process(delta: float) -> void:
	if racer == null:
		return

	var bob: float = sin(_wave_phase * 0.5) * 0.06
	if racer.is_winner:
		_win_time += delta
		bob += absf(sin(_win_time * 7.2)) * 0.95
	elif racer.is_defeated:
		_win_time += delta
		bob -= 0.14

	global_position = TrackData2D.to_3d(racer.global_position, racer.current_elevation + 0.72 + bob)

	var target_yaw: float = TrackData2D.heading_2d_to_yaw_3d(racer.heading + racer.spin_angle)
	if racer.is_winner:
		target_yaw += sin(_win_time * 4.2) * 0.42
	elif racer.is_defeated:
		target_yaw += sin(_win_time * 1.4) * 0.18
	_smooth_yaw = lerp_angle(_smooth_yaw, target_yaw, clampf(delta * 16.0, 0.0, 1.0))
	rotation.y = _smooth_yaw

	# Squash & stretch + lean on turns (and sad droop on defeat!)
	_smooth_steer = lerpf(_smooth_steer, racer.steer_input, clampf(delta * 12.0, 0.0, 1.0))
	var speed_ratio: float = racer.get_speed_ratio()
	var boosted: bool = racer.is_boosting or racer.pad_boost_timer > 0.0
	var bank_angle: float = -_smooth_steer * (0.38 if racer.is_drifting else 0.24) * clampf(speed_ratio + 0.18, 0.0, 1.1)
	if racer.is_defeated:
		bank_angle = 0.22
	_body_pivot.rotation.z = lerpf(_body_pivot.rotation.z, bank_angle, clampf(delta * 10.0, 0.0, 1.0))
	var target_pitch: float = -0.10 * speed_ratio
	if racer.is_defeated:
		target_pitch = 0.24 # Head droops down gently
	_body_pivot.rotation.x = lerpf(_body_pivot.rotation.x, target_pitch, clampf(delta * 7.0, 0.0, 1.0))

	var stretch_z: float = 1.0 + (0.14 if boosted else 0.0) - (0.09 if racer.hit_flash > 0.3 else 0.0)
	var squash_xy: float = 1.0 / sqrt(maxf(0.5, stretch_z))
	_body_pivot.scale = _body_pivot.scale.lerp(Vector3(squash_xy, squash_xy, stretch_z) * VISUAL_SCALE, clampf(delta * 12.0, 0.0, 1.0))

	_update_expression(boosted)

	# Speed-reactive swimming tail wave
	var freq: float = lerpf(4.0, 22.0, clampf(speed_ratio, 0.0, 1.2))
	if boosted or racer.is_winner:
		freq += 7.0
	elif racer.is_defeated or racer.slow_timer > 0.0:
		freq *= 0.52
	_wave_phase += delta * freq

	var base_amp: float = lerpf(0.08, 0.38, clampf(speed_ratio, 0.0, 1.15))
	if boosted or racer.is_winner:
		base_amp *= 1.32
	elif racer.is_defeated:
		base_amp *= 0.55
	if racer.stun_timer > 0.0:
		base_amp *= 1.75

	var prev_pos := Vector3(0.0, 0.0, 0.72)
	var prev_x: float = 0.0
	for i in range(TAIL_SEGMENTS):
		var t: float = float(i + 1) / float(TAIL_SEGMENTS)
		var env: float = pow(t, 1.08)
		var wave_x: float = sin(_wave_phase - t * 5.2) * base_amp * env * 1.48
		var turn_bend: float = _smooth_steer * t * t * (0.78 if racer.is_drifting else 0.44)
		var cur_x: float = wave_x + turn_bend
		var cur_y: float = cos(_wave_phase * 0.5 - t * 3.0) * base_amp * env * 0.22
		var cur_z: float = 0.72 + float(i) * TAIL_SEGMENT_LEN

		var node: Node3D = _tail_nodes[i]
		node.position = prev_pos
		node.rotation.y = atan2(cur_x - prev_x, TAIL_SEGMENT_LEN)
		node.rotation.x = atan2(-(cur_y - prev_pos.y), TAIL_SEGMENT_LEN) * 0.35
		prev_pos = Vector3(cur_x, cur_y, cur_z)
		prev_x = cur_x

	# Shader states
	var boost_val: float = 1.0 if boosted else 0.0
	var slow_val: float = 1.0 if racer.slow_timer > 0.0 else 0.0
	_head_mat.set_shader_parameter("boost_amount", boost_val)
	_head_mat.set_shader_parameter("slow_amount", slow_val)
	_head_mat.set_shader_parameter("hit_flash", racer.hit_flash)
	_head_mat.set_shader_parameter("tail_pulse_speed", freq * 0.5)
	_tail_mat.set_shader_parameter("boost_amount", boost_val)
	_tail_mat.set_shader_parameter("slow_amount", slow_val)
	_tail_mat.set_shader_parameter("hit_flash", racer.hit_flash)

	# Green CAMISINHA NEON protective shield
	_shield_mesh.visible = racer.has_condom_shield
	if _shield_mesh.visible:
		var pulse: float = 1.0 + sin(Time.get_ticks_msec() * 0.008) * 0.05
		_shield_mesh.scale = Vector3(1.0, 0.88, 1.30) * pulse

	_aura_light.light_energy = lerpf(_aura_light.light_energy, 1.65 if boosted else (0.55 if racer.is_player else 0.25), delta * 8.0)
	_trail_particles.emitting = (speed_ratio > 0.22 or boosted) and not racer.is_defeated


func _update_expression(boosted: bool) -> void:
	if _mouth_mesh == null or _left_brow == null or _right_brow == null:
		return
	if racer.stun_timer > 0.0 or racer.hit_flash > 0.5:
		# Shocked "O" mouth on impact!
		_mouth_mesh.scale = Vector3(1.7, 0.72, 1.45)
		_mouth_smile_left.visible = false
		_mouth_smile_right.visible = false
	elif racer.is_defeated:
		# Sad frown!
		_mouth_mesh.scale = Vector3(0.78, 0.85, 0.95)
		_mouth_smile_left.visible = true
		_mouth_smile_right.visible = true
		_mouth_smile_left.position = Vector3(-0.13, 0.22, -0.57)
		_mouth_smile_right.position = Vector3(0.13, 0.22, -0.57)
		_mouth_smile_left.rotation.z = -0.68
		_mouth_smile_right.rotation.z = 0.68
	elif racer.is_winner:
		# Big cheering grin!
		_mouth_mesh.scale = Vector3(1.42, 1.32, 1.18)
		_mouth_smile_left.visible = true
		_mouth_smile_right.visible = true
		_mouth_smile_left.position = Vector3(-0.16, 0.31, -0.56)
		_mouth_smile_right.position = Vector3(0.16, 0.31, -0.56)
	elif boosted:
		# Excited turbo grin!
		_mouth_mesh.scale = Vector3(1.28, 1.20, 1.14)
		_mouth_smile_left.visible = true
		_mouth_smile_right.visible = true
	elif racer.personality_id == 2:
		# Juão goofy wide smile
		_mouth_mesh.scale = Vector3(1.18, 1.16, 1.05)
		_mouth_smile_left.visible = true
		_mouth_smile_right.visible = true
	else:
		_mouth_mesh.scale = Vector3(0.95, 0.96, 1.0)
		_mouth_smile_left.visible = true
		_mouth_smile_right.visible = true
