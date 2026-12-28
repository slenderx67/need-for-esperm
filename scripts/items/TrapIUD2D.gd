class_name TrapIUD2D
extends Area2D

## Stylized metallic T-shaped DIU barrier trap with copper coil rings (v0.2).
## Hits rivals in 2D physics with funny spin-out & knockback, then despawns.

var owner_racer: Racer2D
var arm_timer: float = 0.70
var life_timer: float = 18.0
var visual_node: Node3D
var _base_elev: float = 0.0
var _triggered: bool = false


func setup(pos_2d: Vector2, heading_2d: float, owner: Racer2D, elev: float, visual_parent: Node3D) -> void:
	owner_racer = owner
	_base_elev = elev
	global_position = pos_2d
	rotation = heading_2d
	collision_layer = 8
	collision_mask = 2

	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 38.0
	cs.shape = circle
	add_child(cs)

	body_entered.connect(_on_body_entered)

	visual_node = Node3D.new()
	visual_node.position = TrackData2D.to_3d(pos_2d, _base_elev + 1.05)
	visual_node.rotation.y = TrackData2D.heading_2d_to_yaw_3d(heading_2d)

	# Brushed metallic silver plastic/steel body
	var metal_mat := StandardMaterial3D.new()
	metal_mat.albedo_color = Color(0.80, 0.83, 0.88)
	metal_mat.metallic = 0.78
	metal_mat.roughness = 0.24
	if ResourceLoader.exists("res://assets/textures/item_diu.png"):
		metal_mat.albedo_texture = load("res://assets/textures/item_diu.png")

	# Warm copper coil material
	var copper_mat := StandardMaterial3D.new()
	copper_mat.albedo_color = Color(0.82, 0.48, 0.26)
	copper_mat.metallic = 0.86
	copper_mat.roughness = 0.22
	copper_mat.emission_enabled = true
	copper_mat.emission = Color(0.76, 0.44, 0.20)
	copper_mat.emission_energy_multiplier = 0.16

	# Vertical capsule stem
	var stem := MeshInstance3D.new()
	var stem_cap := CapsuleMesh.new()
	stem_cap.radius = 0.18
	stem_cap.height = 1.65
	stem.mesh = stem_cap
	stem.material_override = metal_mat
	stem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	visual_node.add_child(stem)

	# Rounded metallic T crossbar
	var crossbar := MeshInstance3D.new()
	var bar_cap := CapsuleMesh.new()
	bar_cap.radius = 0.18
	bar_cap.height = 1.98
	crossbar.mesh = bar_cap
	crossbar.rotation.z = PI * 0.5
	crossbar.position = Vector3(0.0, 0.72, 0.0)
	crossbar.material_override = metal_mat
	crossbar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	visual_node.add_child(crossbar)

	# Copper coil torus wraps along the stem
	var stem_ring := TorusMesh.new()
	stem_ring.inner_radius = 0.16
	stem_ring.outer_radius = 0.25
	for i in range(5):
		var ring := MeshInstance3D.new()
		ring.mesh = stem_ring
		ring.position = Vector3(0.0, -0.35 + float(i) * 0.20, 0.0)
		ring.material_override = copper_mat
		visual_node.add_child(ring)

	# Copper coil wraps on left & right T arms
	for sx in [-0.46, -0.64, 0.46, 0.64]:
		var ar := MeshInstance3D.new()
		ar.mesh = stem_ring
		ar.rotation.z = PI * 0.5
		ar.position = Vector3(sx, 0.72, 0.0)
		ar.material_override = copper_mat
		visual_node.add_child(ar)

	visual_parent.add_child(visual_node)


func _process(delta: float) -> void:
	if arm_timer > 0.0:
		arm_timer -= delta
	life_timer -= delta
	if life_timer <= 0.0:
		_cleanup()
		return
	if visual_node != null:
		visual_node.rotation.y += delta * 2.2
		visual_node.position.y = _base_elev + 1.05 + sin(Time.get_ticks_msec() * 0.006) * 0.14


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
	racer.apply_hit_knockback(push_dir * 380.0, 0.88)
	_cleanup()


func _cleanup() -> void:
	if visual_node != null and is_instance_valid(visual_node):
		visual_node.queue_free()
	queue_free()
