class_name ItemBox2D
extends Area2D

## Colorful floating cartoon item capsule backed by 2D Area2D collision.

signal collected(box: ItemBox2D, racer: Racer2D)

@export var respawn_time: float = 5.0

var visual_node: Node3D
var _base_elev: float = 0.0
var _available: bool = true
var _respawn_timer: float = 0.0
var _spin_offset: float = 0.0


func setup(pos_2d: Vector2, radius: float, elev: float, visual_parent: Node3D) -> void:
	global_position = pos_2d
	_base_elev = elev
	collision_layer = 4
	collision_mask = 2
	_spin_offset = randf() * TAU

	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	cs.shape = circle
	add_child(cs)

	body_entered.connect(_on_body_entered)

	# Glowing floating capsule with golden spinning ring
	visual_node = Node3D.new()
	visual_node.position = TrackData2D.to_3d(pos_2d, _base_elev + 1.15)

	var cap := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.42
	cm.height = 1.15
	cap.mesh = cm
	cap.rotation.z = 0.55
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.36, 0.72)
	mat.roughness = 0.08
	mat.metallic = 0.25
	mat.clearcoat_enabled = true
	mat.clearcoat = 1.0
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.62, 0.28)
	mat.emission_energy_multiplier = 2.0
	cap.material_override = mat
	visual_node.add_child(cap)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.78
	tm.outer_radius = 0.90
	ring.mesh = tm
	ring.rotation.x = 0.5
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.88, 0.28)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.82, 0.22)
	rmat.emission_energy_multiplier = 2.6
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
		visual_node.rotation = Vector3(0.25, t * 2.1, sin(t * 1.4) * 0.2)
		visual_node.position.y = _base_elev + 1.15 + sin(t * 3.1) * 0.26


func _on_body_entered(body: Node2D) -> void:
	if not _available or not (body is Racer2D):
		return
	var racer := body as Racer2D
	_available = false
	_respawn_timer = respawn_time
	if visual_node != null:
		visual_node.visible = false
	collected.emit(self, racer)
