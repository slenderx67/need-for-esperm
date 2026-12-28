class_name ItemBox2D
extends Area2D

## Floating cartoon item packet crate backed by 2D Area2D collision (v0.2).
## Cycles textured preview faces (Camisinha NEON, Espermicida, Pílula) and pops sparkles on pickup!

signal collected(box: ItemBox2D, racer: Racer2D)

@export var respawn_time: float = 5.5

var visual_node: Node3D
var _visual_parent: Node3D
var _box_mat: StandardMaterial3D
var _base_elev: float = 0.0
var _available: bool = true
var _respawn_timer: float = 0.0
var _spin_offset: float = 0.0
var _textures: Array[Texture2D] = []
var _tex_timer: float = 0.0
var _tex_idx: int = 0


func setup(pos_2d: Vector2, radius: float, elev: float, visual_parent: Node3D) -> void:
	global_position = pos_2d
	_base_elev = elev
	_visual_parent = visual_parent
	collision_layer = 4
	collision_mask = 2
	_spin_offset = randf() * TAU

	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	cs.shape = circle
	add_child(cs)

	body_entered.connect(_on_body_entered)

	for path in [
		"res://assets/textures/item_camisinha_neon.png",
		"res://assets/textures/item_espermicida.png",
		"res://assets/textures/item_pilula.png",
	]:
		if ResourceLoader.exists(path):
			_textures.append(load(path))

	visual_node = Node3D.new()
	visual_node.position = TrackData2D.to_3d(pos_2d, _base_elev + 1.45)

	# Stylized floating foil-packet crate showing real v0.2 packaging textures!
	var crate := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.55, 1.55, 0.42)
	crate.mesh = bm
	_box_mat = StandardMaterial3D.new()
	_box_mat.roughness = 0.24
	_box_mat.metallic = 0.14
	_box_mat.clearcoat_enabled = true
	_box_mat.clearcoat = 0.45
	_box_mat.albedo_color = Color(0.95, 0.95, 0.95)
	if not _textures.is_empty():
		_tex_idx = randi() % _textures.size()
		_box_mat.albedo_texture = _textures[_tex_idx]
	crate.material_override = _box_mat
	crate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	visual_node.add_child(crate)

	# Subtle warm-gold orbit ring (non-blown-out!)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.05
	tm.outer_radius = 1.18
	ring.mesh = tm
	ring.rotation.x = 0.55
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.92, 0.78, 0.42)
	rmat.emission_enabled = true
	rmat.emission = Color(0.90, 0.74, 0.36)
	rmat.emission_energy_multiplier = 0.45
	ring.material_override = rmat
	visual_node.add_child(ring)

	visual_parent.add_child(visual_node)


func _process(delta: float) -> void:
	if not _available:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_available = true
			if visual_node != null:
				visual_node.visible = true
	elif visual_node != null:
		var t: float = Time.get_ticks_msec() * 0.001 + _spin_offset
		visual_node.rotation = Vector3(0.20, t * 1.85, sin(t * 1.4) * 0.12)
		visual_node.position.y = _base_elev + 1.45 + sin(t * 2.8) * 0.28
		if _textures.size() > 1 and _box_mat != null:
			_tex_timer += delta
			if _tex_timer >= 1.8:
				_tex_timer = 0.0
				_tex_idx = (_tex_idx + 1) % _textures.size()
				_box_mat.albedo_texture = _textures[_tex_idx]


func _spawn_pickup_fx() -> void:
	if _visual_parent == null:
		return
	var p := GPUParticles3D.new()
	p.position = TrackData2D.to_3d(global_position, _base_elev + 1.5)
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 16
	p.lifetime = 0.45
	p.emitting = true

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 140.0
	pm.initial_velocity_min = 2.6
	pm.initial_velocity_max = 6.0
	pm.gravity = Vector3(0.0, -5.0, 0.0)
	pm.scale_min = 0.14
	pm.scale_max = 0.30
	pm.color = Color(0.95, 0.88, 0.56, 0.9)
	p.process_material = pm

	var sm := SphereMesh.new()
	sm.radius = 0.22
	sm.height = 0.44
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.96, 0.88, 0.52)
	mat.emission_enabled = true
	mat.emission = Color(0.95, 0.84, 0.42)
	mat.emission_energy_multiplier = 0.65
	sm.material = mat
	p.draw_pass_1 = sm
	_visual_parent.add_child(p)
	get_tree().create_timer(0.8).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free()
	)


func _on_body_entered(body: Node2D) -> void:
	if not _available or not (body is Racer2D):
		return
	var racer := body as Racer2D
	_available = false
	_respawn_timer = respawn_time
	if visual_node != null:
		visual_node.visible = false
	_spawn_pickup_fx()
	collected.emit(self, racer)
