class_name ItemBox2D
extends Area2D

## Floating Mario Kart-style contraceptive pickup box backed by 2D Area2D collision.

signal collected(box: ItemBox2D, racer: Racer2D)

@export var respawn_time: float = 5.0

var visual_node: Node3D
var _available: bool = true
var _respawn_timer: float = 0.0
var _spin_offset: float = 0.0


func setup(pos_2d: Vector2, radius: float, visual_parent: Node3D) -> void:
	global_position = pos_2d
	collision_layer = 4
	collision_mask = 2
	_spin_offset = randf() * TAU

	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	cs.shape = circle
	add_child(cs)

	body_entered.connect(_on_body_entered)

	# Create glowing 3D crystal pickup synced to this 2D trigger
	visual_node = Node3D.new()
	visual_node.position = TrackData2D.to_3d(pos_2d, 1.05)

	var cube := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.92, 0.92, 0.92)
	cube.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.76, 0.30, 1.0, 0.88)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.08
	mat.metallic = 0.25
	mat.clearcoat_enabled = true
	mat.clearcoat = 1.0
	mat.emission_enabled = true
	mat.emission = Color(0.94, 0.28, 0.82)
	mat.emission_energy_multiplier = 2.4
	cube.material_override = mat
	visual_node.add_child(cube)

	var light := OmniLight3D.new()
	light.light_color = Color(0.86, 0.35, 1.0)
	light.light_energy = 1.8
	light.omni_range = 4.6
	visual_node.add_child(light)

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
		visual_node.rotation = Vector3(t * 1.1, t * 1.7, t * 0.5)
		visual_node.position.y = 1.05 + sin(t * 3.0) * 0.22


func _on_body_entered(body: Node2D) -> void:
	if not _available or not (body is Racer2D):
		return
	var racer := body as Racer2D
	_available = false
	_respawn_timer = respawn_time
	if visual_node != null:
		visual_node.visible = false
	collected.emit(self, racer)
