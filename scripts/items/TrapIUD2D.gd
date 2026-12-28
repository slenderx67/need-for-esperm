class_name TrapIUD2D
extends Area2D

## Deployable T-shaped DIU (IUD) trap dropped behind a racer.
## Hits rivals in 2D physics with spin-out & knockback, then despawns.

var owner_racer: Racer2D
var arm_timer: float = 0.65
var life_timer: float = 18.0
var visual_node: Node3D
var _triggered: bool = false


func setup(pos_2d: Vector2, heading_2d: float, owner: Racer2D, visual_parent: Node3D) -> void:
	owner_racer = owner
	global_position = pos_2d
	rotation = heading_2d
	collision_layer = 8
	collision_mask = 2

	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 28.0
	cs.shape = circle
	add_child(cs)

	body_entered.connect(_on_body_entered)

	# Stylized solid purple/magenta T-shaped DIU mesh in 3D
	visual_node = Node3D.new()
	visual_node.position = TrackData2D.to_3d(pos_2d, 0.72)
	visual_node.rotation.y = TrackData2D.heading_2d_to_yaw_3d(heading_2d)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.28, 1.0)
	mat.metallic = 0.55
	mat.roughness = 0.16
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.22, 0.68)
	mat.emission_energy_multiplier = 2.0

	var stem := MeshInstance3D.new()
	var stem_box := BoxMesh.new()
	stem_box.size = Vector3(0.24, 1.15, 0.24)
	stem.mesh = stem_box
	stem.material_override = mat
	visual_node.add_child(stem)

	var crossbar := MeshInstance3D.new()
	var bar_box := BoxMesh.new()
	bar_box.size = Vector3(1.38, 0.24, 0.26)
	crossbar.mesh = bar_box
	crossbar.position = Vector3(0.0, 0.52, 0.0)
	crossbar.material_override = mat
	visual_node.add_child(crossbar)

	var light := OmniLight3D.new()
	light.light_color = Color(0.95, 0.28, 0.85)
	light.light_energy = 2.2
	light.omni_range = 4.4
	visual_node.add_child(light)

	visual_parent.add_child(visual_node)


func _process(delta: float) -> void:
	if arm_timer > 0.0:
		arm_timer -= delta
	life_timer -= delta
	if life_timer <= 0.0:
		_cleanup()
		return
	if visual_node != null:
		visual_node.rotation.y += delta * 2.4
		visual_node.position.y = 0.72 + sin(Time.get_ticks_msec() * 0.007) * 0.12


func _on_body_entered(body: Node2D) -> void:
	if _triggered or not (body is Racer2D):
		return
	var racer := body as Racer2D
	if racer == owner_racer and arm_timer > 0.0:
		return

	_triggered = true
	var push_dir: Vector2 = (racer.global_position - global_position).normalized()
	if push_dir.length_squared() < 0.01:
		push_dir = Vector2.UP
	racer.apply_hit_knockback(push_dir * 420.0, 0.95)
	_cleanup()


func _cleanup() -> void:
	if visual_node != null and is_instance_valid(visual_node):
		visual_node.queue_free()
	queue_free()
