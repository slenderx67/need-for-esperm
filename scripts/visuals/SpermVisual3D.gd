class_name SpermVisual3D
extends Node3D

## Expressive cartoon 3D mascot sperm racer!
## All 4 racers have rounded plump heads, 2 distinct colored eyes with glossy catchlights,
## animated eyebrows + expressive mouth (confident, goofy, competitive, mischievous),
## dynamic expressions (normal, boost grin, hit shocked O, winner cheer),
## speed-reactive 16-segment swimming tail, squash-and-stretch, shield bubble & trail splash!

const TAIL_SEGMENTS: int = 16
const TAIL_SEGMENT_LEN: float = 0.22

var racer: Racer2D
var _body_pivot: Node3D
var _head_mesh: MeshInstance3D
var _head_mat: ShaderMaterial
var _tail_nodes: Array[Node3D] = []
var _tail_mat: ShaderMaterial
var _mouth_mesh: MeshInstance3D
var _left_brow: MeshInstance3D
var _right_brow: MeshInstance3D
var _shield_mesh: MeshInstance3D
var _aura_light: OmniLight3D
var _trail_particles: GPUParticles3D
var _wave_phase: float = 0.0
var _smooth_steer: float = 0.0
var _smooth_yaw: float = 0.0
var _win_time: float = 0.0


func setup(target_racer: Racer2D) -> void:
	racer = target_racer
	_build_visual()
	global_position = TrackData2D.to_3d(racer.global_position, racer.current_elevation + 0.62)
	_smooth_yaw = TrackData2D.heading_2d_to_yaw_3d(racer.heading)
	rotation.y = _smooth_yaw


func _build_visual() -> void:
	_body_pivot = Node3D.new()
	_body_pivot.name = "BodyPivot"
	add_child(_body_pivot)

	var sperm_shader: Shader = load("res://shaders/sperm_organic.gdshader")
	_head_mat = ShaderMaterial.new()
	_head_mat.shader = sperm_shader
	_head_mat.set_shader_parameter("base_color", racer.body_tint)
	_head_mat.set_shader_parameter("subsurface_color", racer.accent_color)
	_head_mat.set_shader_parameter("rim_color", racer.body_tint.lightened(0.22))
	_head_mat.set_shader_parameter("emission_boost", 0.30 if racer.is_player else 0.18)

	_tail_mat = _head_mat.duplicate() as ShaderMaterial
	_tail_mat.set_shader_parameter("emission_boost", 0.36)

	# Rounded plump cartoon mascot head
	_head_mesh = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.56
	sphere.height = 1.05
	sphere.radial_segments = 32
	sphere.rings = 18
	_head_mesh.mesh = sphere
	_head_mesh.scale = Vector3(0.95, 0.78, 1.32)
	_head_mesh.material_override = _head_mat
	_head_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_body_pivot.add_child(_head_mesh)

	# --- EXPRESSIVE MASCOT FACE (2 big visible eyes + brows + mouth on front-top slope) ---
	_build_eyes_and_brows()
	_build_mouth()

	# Cute rosy cheek dots for extra mascot charm
	var cheek_mat := StandardMaterial3D.new()
	cheek_mat.albedo_color = Color(1.0, 0.45, 0.62, 0.85)
	cheek_mat.roughness = 0.35
	for side in [-1.0, 1.0]:
		var ck := MeshInstance3D.new()
		var cm := SphereMesh.new()
		cm.radius = 0.085
		cm.height = 0.10
		ck.mesh = cm
		ck.scale = Vector3(1.2, 0.65, 0.55)
		ck.position = Vector3(side * 0.33, 0.13, -0.50)
		ck.material_override = cheek_mat
		_body_pivot.add_child(ck)

	# Soft neck / collar
	var midpiece := MeshInstance3D.new()
	var mid_cyl := CapsuleMesh.new()
	mid_cyl.radius = 0.21
	mid_cyl.height = 0.54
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
		cap.radius = lerpf(0.14, 0.028, pow(t, 0.78))
		cap.height = TAIL_SEGMENT_LEN * 1.52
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

	# Condom protective elastic bubble shield
	_shield_mesh = MeshInstance3D.new()
	var sh_sphere := SphereMesh.new()
	sh_sphere.radius = 1.32
	sh_sphere.height = 2.6
	sh_sphere.radial_segments = 28
	sh_sphere.rings = 14
	_shield_mesh.mesh = sh_sphere
	_shield_mesh.scale = Vector3(0.98, 0.85, 1.30)
	var sh_mat := ShaderMaterial.new()
	sh_mat.shader = load("res://shaders/condom_shield.gdshader")
	_shield_mesh.material_override = sh_mat
	_shield_mesh.visible = false
	_body_pivot.add_child(_shield_mesh)

	# Subtle mascot accent light
	_aura_light = OmniLight3D.new()
	_aura_light.light_color = racer.accent_color
	_aura_light.light_energy = 1.45 if racer.is_player else 0.9
	_aura_light.omni_range = 6.0 if racer.is_player else 4.2
	_aura_light.position = Vector3(0.0, 0.9, 0.0)
	add_child(_aura_light)

	# Fluid splash trail behind the tail
	_trail_particles = GPUParticles3D.new()
	_trail_particles.position = Vector3(0.0, 0.0, 0.95)
	_trail_particles.amount = 34
	_trail_particles.lifetime = 0.48
	_trail_particles.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.14, 1.0)
	pm.spread = 28.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 2.4
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.10
	pm.scale_max = 0.28
	pm.color = racer.body_tint.lightened(0.2)
	_trail_particles.process_material = pm

	var p_mesh := SphereMesh.new()
	p_mesh.radius = 0.36
	p_mesh.height = 0.72
	var p_mat := StandardMaterial3D.new()
	p_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p_mat.albedo_color = racer.body_tint.lightened(0.28)
	p_mat.emission_enabled = true
	p_mat.emission = racer.accent_color
	p_mat.emission_energy_multiplier = 1.4
	p_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p_mesh.material = p_mat
	_trail_particles.draw_pass_1 = p_mesh
	_body_pivot.add_child(_trail_particles)


func _build_eyes_and_brows() -> void:
	var sclera_mat := StandardMaterial3D.new()
	sclera_mat.albedo_color = Color(1.0, 1.0, 1.0)
	sclera_mat.roughness = 0.10

	var iris_mat := StandardMaterial3D.new()
	iris_mat.albedo_color = racer.eye_color
	iris_mat.roughness = 0.08
	iris_mat.emission_enabled = true
	iris_mat.emission = racer.eye_color
	iris_mat.emission_energy_multiplier = 0.35

	var pupil_mat := StandardMaterial3D.new()
	pupil_mat.albedo_color = Color(0.08, 0.06, 0.12)
	pupil_mat.roughness = 0.05

	var catch_mat := StandardMaterial3D.new()
	catch_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	catch_mat.albedo_color = Color(1.0, 1.0, 1.0)

	var brow_mat := StandardMaterial3D.new()
	brow_mat.albedo_color = racer.accent_color.darkened(0.35)
	brow_mat.roughness = 0.3

	var eye_scale: float = 1.15 if racer.personality_id == 1 else 1.0
	for side in [-1.0, 1.0]:
		var eye_root := Node3D.new()
		eye_root.position = Vector3(side * 0.21, 0.29, -0.45)
		eye_root.scale = Vector3.ONE * eye_scale

		var sclera := MeshInstance3D.new()
		var sc_m := SphereMesh.new()
		sc_m.radius = 0.145
		sc_m.height = 0.29
		sclera.mesh = sc_m
		sclera.material_override = sclera_mat
		eye_root.add_child(sclera)

		var iris := MeshInstance3D.new()
		var ir_m := SphereMesh.new()
		ir_m.radius = 0.092
		ir_m.height = 0.184
		iris.mesh = ir_m
		iris.position = Vector3(0.0, 0.02, -0.095)
		iris.material_override = iris_mat
		eye_root.add_child(iris)

		var pupil := MeshInstance3D.new()
		var pu_m := SphereMesh.new()
		pu_m.radius = 0.052
		pu_m.height = 0.104
		pupil.mesh = pu_m
		pupil.position = Vector3(0.0, 0.025, -0.135)
		pupil.material_override = pupil_mat
		eye_root.add_child(pupil)

		var catch := MeshInstance3D.new()
		var ca_m := SphereMesh.new()
		ca_m.radius = 0.028
		ca_m.height = 0.056
		catch.mesh = ca_m
		catch.position = Vector3(side * -0.032, 0.062, -0.155)
		catch.material_override = catch_mat
		eye_root.add_child(catch)

		_body_pivot.add_child(eye_root)

		# Expressive mascot eyebrows tailored per personality
		var brow := MeshInstance3D.new()
		var br_m := BoxMesh.new()
		br_m.size = Vector3(0.22, 0.048, 0.06)
		brow.mesh = br_m
		brow.material_override = brow_mat
		brow.position = Vector3(side * 0.21, 0.45, -0.44)
		# Personality brow tilt: 0=confident slight slant, 1=goofy raised, 2=competitive sharp, 3=mischievous V!
		var base_tilt: float = 0.0
		match racer.personality_id:
			0: base_tilt = -side * 0.18
			1: base_tilt = side * 0.14
			2: base_tilt = -side * 0.34
			3: base_tilt = -side * 0.42
		brow.rotation.z = base_tilt
		_body_pivot.add_child(brow)
		if side < 0.0:
			_left_brow = brow
		else:
			_right_brow = brow


func _build_mouth() -> void:
	_mouth_mesh = MeshInstance3D.new()
	var m_mat := StandardMaterial3D.new()
	m_mat.albedo_color = Color(0.55, 0.08, 0.20)
	m_mat.roughness = 0.3
	var m_box := CapsuleMesh.new()
	m_box.radius = 0.055
	m_box.height = 0.26
	_mouth_mesh.mesh = m_box
	_mouth_mesh.rotation.z = PI * 0.5
	_mouth_mesh.position = Vector3(0.0, 0.14, -0.66)
	_mouth_mesh.material_override = m_mat
	_body_pivot.add_child(_mouth_mesh)


func _process(delta: float) -> void:
	if racer == null:
		return

	var bob: float = sin(_wave_phase * 0.5) * 0.055
	if racer.is_winner:
		_win_time += delta
		bob += absf(sin(_win_time * 7.5)) * 0.85

	global_position = TrackData2D.to_3d(racer.global_position, racer.current_elevation + 0.62 + bob)

	var target_yaw: float = TrackData2D.heading_2d_to_yaw_3d(racer.heading + racer.spin_angle)
	if racer.is_winner:
		target_yaw += sin(_win_time * 4.5) * 0.45
	_smooth_yaw = lerp_angle(_smooth_yaw, target_yaw, clampf(delta * 16.0, 0.0, 1.0))
	rotation.y = _smooth_yaw

	# Squash & stretch + lean on turns
	_smooth_steer = lerpf(_smooth_steer, racer.steer_input, clampf(delta * 12.0, 0.0, 1.0))
	var speed_ratio: float = racer.get_speed_ratio()
	var boosted: bool = racer.is_boosting or racer.pad_boost_timer > 0.0
	var bank_angle: float = -_smooth_steer * (0.40 if racer.is_drifting else 0.25) * clampf(speed_ratio + 0.18, 0.0, 1.1)
	_body_pivot.rotation.z = lerpf(_body_pivot.rotation.z, bank_angle, clampf(delta * 11.0, 0.0, 1.0))
	_body_pivot.rotation.x = lerpf(_body_pivot.rotation.x, -0.09 * speed_ratio, clampf(delta * 8.0, 0.0, 1.0))
	var stretch_z: float = 1.0 + (0.14 if boosted else 0.0) - (0.08 if racer.hit_flash > 0.3 else 0.0)
	var squash_xy: float = 1.0 / sqrt(maxf(0.5, stretch_z))
	_body_pivot.scale = _body_pivot.scale.lerp(Vector3(squash_xy, squash_xy, stretch_z), clampf(delta * 12.0, 0.0, 1.0))

	# Dynamic facial expressions!
	_update_expression(boosted)

	# Speed-reactive swimming tail wave
	var freq: float = lerpf(4.2, 21.0, clampf(speed_ratio, 0.0, 1.2))
	if boosted or racer.is_winner:
		freq += 7.5
	elif racer.slow_timer > 0.0:
		freq *= 0.6
	_wave_phase += delta * freq

	var base_amp: float = lerpf(0.08, 0.36, clampf(speed_ratio, 0.0, 1.15))
	if boosted or racer.is_winner:
		base_amp *= 1.32
	if racer.stun_timer > 0.0:
		base_amp *= 1.75

	var prev_pos := Vector3(0.0, 0.0, 0.72)
	var prev_x: float = 0.0
	for i in range(TAIL_SEGMENTS):
		var t: float = float(i + 1) / float(TAIL_SEGMENTS)
		var env: float = pow(t, 1.08)
		var wave_x: float = sin(_wave_phase - t * 5.2) * base_amp * env * 1.48
		var turn_bend: float = _smooth_steer * t * t * (0.80 if racer.is_drifting else 0.45)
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

	# Condom bubble shield
	_shield_mesh.visible = racer.has_condom_shield
	if _shield_mesh.visible:
		var pulse: float = 1.0 + sin(Time.get_ticks_msec() * 0.009) * 0.055
		_shield_mesh.scale = Vector3(0.98, 0.85, 1.30) * pulse

	_aura_light.light_energy = lerpf(_aura_light.light_energy, 3.6 if boosted else (1.45 if racer.is_player else 0.9), delta * 8.0)
	_aura_light.light_color = Color(1.0, 0.80, 0.22) if boosted else racer.accent_color
	_trail_particles.emitting = speed_ratio > 0.24 or boosted


func _update_expression(boosted: bool) -> void:
	if _mouth_mesh == null or _left_brow == null or _right_brow == null:
		return
	if racer.stun_timer > 0.0 or racer.hit_flash > 0.5:
		# Shocked "O" mouth!
		_mouth_mesh.scale = Vector3(1.6, 0.68, 1.45)
	elif racer.is_winner:
		# Big happy cheering grin!
		_mouth_mesh.scale = Vector3(1.45, 1.35, 1.2)
	elif boosted:
		# Excited turbo grin!
		_mouth_mesh.scale = Vector3(1.3, 1.22, 1.15)
	elif racer.personality_id == 1:
		# Goofy wide smile
		_mouth_mesh.scale = Vector3(1.15, 1.18, 1.05)
	else:
		_mouth_mesh.scale = Vector3(0.92, 0.95, 1.0)
