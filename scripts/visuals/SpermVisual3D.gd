class_name SpermVisual3D
extends Node3D

## Ultra-realistic stylized 3D sperm racer driven directly by a 2D physics Racer2D.
## Features articulated sinusoidal tail animation reacting to speed, steering bend,
## head banking on turns, wet subsurface shader, condom shield bubble, and trail glow.

const TAIL_SEGMENTS: int = 16
const TAIL_SEGMENT_LEN: float = 0.22

var racer: Racer2D
var _body_pivot: Node3D
var _head_mesh: MeshInstance3D
var _head_mat: ShaderMaterial
var _tail_nodes: Array[Node3D] = []
var _tail_mat: ShaderMaterial
var _shield_mesh: MeshInstance3D
var _aura_light: OmniLight3D
var _trail_particles: GPUParticles3D
var _wave_phase: float = 0.0
var _smooth_steer: float = 0.0
var _smooth_yaw: float = 0.0


func setup(target_racer: Racer2D) -> void:
	racer = target_racer
	_build_visual()
	global_position = TrackData2D.to_3d(racer.global_position, 0.58)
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
	_head_mat.set_shader_parameter("rim_color", racer.accent_color.lightened(0.18))
	_head_mat.set_shader_parameter("emission_boost", 0.55 if racer.is_player else 0.35)

	_tail_mat = _head_mat.duplicate() as ShaderMaterial
	_tail_mat.set_shader_parameter("emission_boost", 0.85 if racer.is_player else 0.5)

	# Stylized teardrop acrosome head
	_head_mesh = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.42
	sphere.height = 0.84
	sphere.radial_segments = 32
	sphere.rings = 16
	_head_mesh.mesh = sphere
	_head_mesh.scale = Vector3(0.86, 0.62, 1.42)
	_head_mesh.material_override = _head_mat
	_head_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_body_pivot.add_child(_head_mesh)

	# Subtle glossy collar / midpiece behind head
	var midpiece := MeshInstance3D.new()
	var mid_cyl := CapsuleMesh.new()
	mid_cyl.radius = 0.16
	mid_cyl.height = 0.52
	midpiece.mesh = mid_cyl
	midpiece.rotation.x = PI * 0.5
	midpiece.position = Vector3(0.0, 0.0, 0.52)
	midpiece.material_override = _tail_mat
	_body_pivot.add_child(midpiece)

	# Articulated multi-segment tapering flagellum (tail) extending backward (+Z)
	for i in range(TAIL_SEGMENTS):
		var t: float = float(i) / float(TAIL_SEGMENTS - 1)
		var seg_pivot := Node3D.new()
		seg_pivot.name = "TailSeg_%d" % i

		var seg_mesh := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		var radius: float = lerpf(0.115, 0.022, pow(t, 0.78))
		cap.radius = radius
		cap.height = TAIL_SEGMENT_LEN * 1.48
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

	# Condom protective elastic bubble shield (hidden until item activated)
	_shield_mesh = MeshInstance3D.new()
	var sh_sphere := SphereMesh.new()
	sh_sphere.radius = 1.15
	sh_sphere.height = 2.3
	sh_sphere.radial_segments = 28
	sh_sphere.rings = 14
	_shield_mesh.mesh = sh_sphere
	_shield_mesh.scale = Vector3(0.95, 0.78, 1.32)
	var sh_mat := ShaderMaterial.new()
	sh_mat.shader = load("res://shaders/condom_shield.gdshader")
	_shield_mesh.material_override = sh_mat
	_shield_mesh.visible = false
	_body_pivot.add_child(_shield_mesh)

	# Dynamic racer accent light for ultra-realistic wet floor reflections
	_aura_light = OmniLight3D.new()
	_aura_light.light_color = racer.accent_color
	_aura_light.light_energy = 1.9 if racer.is_player else 1.1
	_aura_light.omni_range = 6.2 if racer.is_player else 4.2
	_aura_light.position = Vector3(0.0, 0.5, 0.0)
	add_child(_aura_light)

	# Subtle liquid speed trail particles
	_trail_particles = GPUParticles3D.new()
	_trail_particles.position = Vector3(0.0, -0.05, 0.8)
	_trail_particles.amount = 28
	_trail_particles.lifetime = 0.45
	_trail_particles.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.12, 1.0)
	pm.spread = 24.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.8
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.08
	pm.scale_max = 0.22
	pm.color = racer.accent_color
	_trail_particles.process_material = pm

	var p_mesh := SphereMesh.new()
	p_mesh.radius = 0.35
	p_mesh.height = 0.7
	var p_mat := StandardMaterial3D.new()
	p_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p_mat.albedo_color = racer.accent_color.lightened(0.25)
	p_mat.emission_enabled = true
	p_mat.emission = racer.accent_color
	p_mat.emission_energy_multiplier = 2.0
	p_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p_mesh.material = p_mat
	_trail_particles.draw_pass_1 = p_mesh
	_body_pivot.add_child(_trail_particles)


func _process(delta: float) -> void:
	if racer == null:
		return

	# Sync world position from 2D physics simulation
	var bob: float = sin(_wave_phase * 0.5) * 0.045
	global_position = TrackData2D.to_3d(racer.global_position, 0.58 + bob)

	var target_yaw: float = TrackData2D.heading_2d_to_yaw_3d(racer.heading + racer.spin_angle)
	_smooth_yaw = lerp_angle(_smooth_yaw, target_yaw, clampf(delta * 16.0, 0.0, 1.0))
	rotation.y = _smooth_yaw

	# Head turn banking (lean left/right on corners & drifting)
	_smooth_steer = lerpf(_smooth_steer, racer.steer_input, clampf(delta * 12.0, 0.0, 1.0))
	var speed_ratio: float = racer.get_speed_ratio()
	var bank_angle: float = -_smooth_steer * (0.42 if racer.is_drifting else 0.26) * clampf(speed_ratio + 0.15, 0.0, 1.1)
	_body_pivot.rotation.z = lerpf(_body_pivot.rotation.z, bank_angle, clampf(delta * 11.0, 0.0, 1.0))
	_body_pivot.rotation.x = lerpf(_body_pivot.rotation.x, -0.08 * speed_ratio, clampf(delta * 8.0, 0.0, 1.0))

	# Speed-reactive traveling sine wave for tail wiggle + curve bend on steering
	var boosted: bool = racer.is_boosting or racer.pill_timer > 0.0 or racer.pad_boost_timer > 0.0
	var freq: float = lerpf(4.5, 19.5, clampf(speed_ratio, 0.0, 1.2))
	if boosted:
		freq += 7.0
	_wave_phase += delta * freq

	var base_amp: float = lerpf(0.08, 0.34, clampf(speed_ratio, 0.0, 1.1))
	if boosted:
		base_amp *= 1.32
	if racer.stun_timer > 0.0:
		base_amp *= 1.75

	var prev_pos := Vector3(0.0, 0.0, 0.62)
	var prev_x: float = 0.0
	for i in range(TAIL_SEGMENTS):
		var t: float = float(i + 1) / float(TAIL_SEGMENTS)
		var env: float = pow(t, 1.08)
		var wave_x: float = sin(_wave_phase - t * 5.2) * base_amp * env * 1.45
		# Bend tail realistically in opposite direction of steering turn (whip effect)
		var turn_bend: float = _smooth_steer * t * t * (0.78 if racer.is_drifting else 0.44)
		var cur_x: float = wave_x + turn_bend
		var cur_y: float = cos(_wave_phase * 0.5 - t * 3.0) * base_amp * env * 0.22
		var cur_z: float = 0.62 + float(i) * TAIL_SEGMENT_LEN

		var seg_pos := Vector3(cur_x, cur_y, cur_z)
		var node: Node3D = _tail_nodes[i]
		node.position = prev_pos
		var dx: float = cur_x - prev_x
		node.rotation.y = atan2(dx, TAIL_SEGMENT_LEN)
		node.rotation.x = atan2(-(cur_y - prev_pos.y), TAIL_SEGMENT_LEN) * 0.35

		prev_pos = seg_pos
		prev_x = cur_x

	# Update shader reactivity (boost glow, hit flash, pulse speed)
	var boost_val: float = 1.0 if boosted else 0.0
	_head_mat.set_shader_parameter("boost_amount", boost_val)
	_head_mat.set_shader_parameter("hit_flash", racer.hit_flash)
	_head_mat.set_shader_parameter("tail_pulse_speed", freq * 0.5)
	_tail_mat.set_shader_parameter("boost_amount", boost_val)
	_tail_mat.set_shader_parameter("hit_flash", racer.hit_flash)

	# Condom shield bubble
	_shield_mesh.visible = racer.has_condom_shield
	if _shield_mesh.visible:
		var pulse: float = 1.0 + sin(Time.get_ticks_msec() * 0.008) * 0.05
		_shield_mesh.scale = Vector3(0.95, 0.78, 1.32) * pulse

	# Dynamic boost light
	var target_energy: float = (4.2 if boosted else (1.9 if racer.is_player else 1.1))
	_aura_light.light_energy = lerpf(_aura_light.light_energy, target_energy, delta * 8.0)
	_aura_light.light_color = Color(1.0, 0.22, 0.42) if racer.is_boosting else racer.accent_color

	_trail_particles.emitting = speed_ratio > 0.28 or boosted
