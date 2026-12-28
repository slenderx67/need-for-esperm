class_name WhiteBloodCell2D
extends Area2D

## Cartoon White Blood Cell (Glóbulo Branco) chaser obstacle!
## Patrols across a track segment with cute bumpy membrane & expressive eyes.
## When a racer swims within chase_range, it playfully chases them and bounces/slows on contact!

signal racer_bumped_wbc(racer: Racer2D, wbc_pos: Vector2)

var home_pos: Vector2 = Vector2.ZERO
var patrol_normal: Vector2 = Vector2.RIGHT
var patrol_amp: float = 120.0
var radius: float = 46.0
var chase_range: float = 460.0
var move_speed: float = 175.0
var base_elev: float = 0.0
var phase: float = 0.0
var visual_node: Node3D
var _target_racers: Array[Racer2D] = []
var _cooldown: float = 0.0
var _sim_time: float = 0.0
var _face_angle: float = 0.0


func setup(spec: Dictionary, visual_parent: Node3D, racers: Array[Racer2D]) -> void:
	home_pos = spec["home"]
	patrol_normal = spec["normal"]
	patrol_amp = float(spec["patrol_amp"])
	radius = float(spec["radius"])
	chase_range = float(spec["chase_range"])
	move_speed = float(spec["speed"])
	base_elev = float(spec["elev"])
	phase = float(spec["phase"])
	_target_racers = racers

	global_position = home_pos
	collision_layer = 8
	collision_mask = 2

	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	cs.shape = circle
	add_child(cs)
	body_entered.connect(_on_body_entered)

	_build_visual_3d(visual_parent)


func _build_visual_3d(visual_parent: Node3D) -> void:
	visual_node = Node3D.new()
	visual_node.name = "WhiteBloodCell3D"
	var r3: float = radius * TrackData2D.WORLD_SCALE

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.92, 0.89, 0.94)
	if ResourceLoader.exists("res://assets/textures/wbc_albedo.png"):
		body_mat.albedo_texture = load("res://assets/textures/wbc_albedo.png")
	if ResourceLoader.exists("res://assets/textures/wbc_normal.png"):
		body_mat.normal_enabled = true
		body_mat.normal_texture = load("res://assets/textures/wbc_normal.png")
		body_mat.normal_scale = 0.9
	body_mat.roughness = 0.42
	body_mat.clearcoat_enabled = true
	body_mat.clearcoat = 0.35

	# Plump main amoeba body
	var main_mi := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = r3
	sph.height = r3 * 1.85
	sph.radial_segments = 24
	sph.rings = 14
	main_mi.mesh = sph
	main_mi.material_override = body_mat
	main_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	visual_node.add_child(main_mi)

	# Bumpy cartoon lobes around the cell perimeter
	var lobe_mesh := SphereMesh.new()
	lobe_mesh.radius = r3 * 0.42
	lobe_mesh.height = r3 * 0.84
	for i in range(6):
		var a: float = float(i) * (TAU / 6.0)
		var lmi := MeshInstance3D.new()
		lmi.mesh = lobe_mesh
		lmi.position = Vector3(cos(a) * r3 * 0.72, sin(a * 2.0) * 0.14, sin(a) * r3 * 0.72)
		lmi.material_override = body_mat
		visual_node.add_child(lmi)

	# Expressive cartoon eyes + cheeky grumpy eyebrows facing -Z
	var sclera_mat := StandardMaterial3D.new()
	sclera_mat.albedo_color = Color(0.98, 0.98, 0.98)
	sclera_mat.roughness = 0.2
	var pupil_mat := StandardMaterial3D.new()
	pupil_mat.albedo_color = Color(0.14, 0.10, 0.18)
	pupil_mat.roughness = 0.12
	var brow_mat := StandardMaterial3D.new()
	brow_mat.albedo_color = Color(0.42, 0.28, 0.48)
	brow_mat.roughness = 0.45

	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = r3 * 0.24
		em.height = r3 * 0.48
		eye.mesh = em
		eye.position = Vector3(side * r3 * 0.34, r3 * 0.42, -r3 * 0.62)
		eye.material_override = sclera_mat
		visual_node.add_child(eye)

		var pup := MeshInstance3D.new()
		var pm := SphereMesh.new()
		pm.radius = r3 * 0.11
		pm.height = r3 * 0.22
		pup.mesh = pm
		pup.position = Vector3(side * r3 * 0.34, r3 * 0.45, -r3 * 0.80)
		pup.material_override = pupil_mat
		visual_node.add_child(pup)

		var brow := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(r3 * 0.44, r3 * 0.10, r3 * 0.12)
		brow.mesh = bm
		brow.position = Vector3(side * r3 * 0.34, r3 * 0.66, -r3 * 0.64)
		brow.rotation.z = -side * 0.36
		brow.material_override = brow_mat
		visual_node.add_child(brow)

	# Silly determined little open mouth
	var mouth := MeshInstance3D.new()
	var mm := CapsuleMesh.new()
	mm.radius = r3 * 0.10
	mm.height = r3 * 0.34
	mouth.mesh = mm
	mouth.rotation.z = PI * 0.5
	mouth.position = Vector3(0.0, r3 * 0.20, -r3 * 0.88)
	var m_mat := StandardMaterial3D.new()
	m_mat.albedo_color = Color(0.54, 0.20, 0.34)
	mouth.material_override = m_mat
	visual_node.add_child(mouth)

	visual_node.position = TrackData2D.to_3d(global_position, base_elev + r3 * 0.78)
	visual_parent.add_child(visual_node)


func _physics_process(delta: float) -> void:
	_sim_time += delta
	if _cooldown > 0.0:
		_cooldown -= delta

	# Look for nearest racer within chase range around home_pos
	var target_racer: Racer2D = null
	var best_d: float = chase_range
	for r in _target_racers:
		if r == null or r.finished:
			continue
		var d_home: float = r.global_position.distance_to(home_pos)
		var d_self: float = r.global_position.distance_to(global_position)
		if d_home < chase_range + 180.0 and d_self < best_d:
			best_d = d_self
			target_racer = r

	var desired_pos: Vector2
	var spd: float = move_speed
	if target_racer != null:
		desired_pos = target_racer.global_position
		spd = move_speed * 1.15
	else:
		desired_pos = home_pos + patrol_normal * (sin(_sim_time * 0.95 + phase) * patrol_amp)
		spd = move_speed * 0.78

	var diff: Vector2 = desired_pos - global_position
	if diff.length() > 6.0:
		var dir: Vector2 = diff.normalized()
		global_position += dir * minf(spd * delta, diff.length())
		# Keep within leash radius of home so WBC never wanders off track
		var from_home: Vector2 = global_position - home_pos
		if from_home.length() > patrol_amp + 220.0:
			global_position = home_pos + from_home.normalized() * (patrol_amp + 220.0)
		var want_angle: float = dir.angle()
		_face_angle = lerp_angle(_face_angle, want_angle, clampf(delta * 6.0, 0.0, 1.0))

	if visual_node != null:
		var r3: float = radius * TrackData2D.WORLD_SCALE
		var wobble: float = 1.0 + sin(_sim_time * 4.5 + phase) * 0.07
		visual_node.global_position = TrackData2D.to_3d(global_position, base_elev + r3 * 0.78 + absf(sin(_sim_time * 3.0 + phase)) * 0.16)
		visual_node.rotation.y = TrackData2D.heading_2d_to_yaw_3d(_face_angle)
		visual_node.scale = Vector3(wobble, 1.0 / wobble, wobble)


func _on_body_entered(body: Node2D) -> void:
	if _cooldown > 0.0 or not (body is Racer2D):
		return
	_cooldown = 1.15
	racer_bumped_wbc.emit(body as Racer2D, global_position)
