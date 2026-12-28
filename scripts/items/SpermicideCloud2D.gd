class_name SpermicideCloud2D
extends Area2D

## Cartoon bubbly lime-green Espermicida cloud projectile fired forward.
## Temporarily slows struck rivals with funny fizzing visuals!

var owner_racer: Racer2D
var direction: Vector2 = Vector2.UP
var speed: float = 860.0
var life_timer: float = 2.4
var visual_node: Node3D
var track_data: TrackData2D
var _done: bool = false


func setup(pos_2d: Vector2, dir: Vector2, owner: Racer2D, data: TrackData2D, visual_parent: Node3D) -> void:
	owner_racer = owner
	track_data = data
	direction = dir.normalized()
	global_position = pos_2d
	collision_layer = 8
	collision_mask = 2

	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 46.0
	cs.shape = circle
	add_child(cs)

	body_entered.connect(_on_body_entered)

	# Stylized cluster of glowing lime-green cartoon bubbles
	visual_node = Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.96, 0.34, 0.78)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.14
	mat.emission_enabled = true
	mat.emission = Color(0.36, 0.92, 0.28)
	mat.emission_energy_multiplier = 1.9

	var offsets: Array[Vector3] = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(-0.65, 0.22, 0.25),
		Vector3(0.65, 0.18, -0.25),
		Vector3(0.0, 0.45, -0.45),
		Vector3(0.35, -0.1, 0.55),
	]
	for idx in range(offsets.size()):
		var mi := MeshInstance3D.new()
		var sph := SphereMesh.new()
		var r: float = 0.65 if idx == 0 else 0.44
		sph.radius = r
		sph.height = r * 2.0
		mi.mesh = sph
		mi.position = offsets[idx]
		mi.material_override = mat
		visual_node.add_child(mi)

	visual_node.position = TrackData2D.to_3d(pos_2d, track_data.get_elevation_at_2d(pos_2d) + 0.95)
	visual_parent.add_child(visual_node)


func _physics_process(delta: float) -> void:
	if _done:
		return
	life_timer -= delta
	if life_timer <= 0.0:
		_cleanup()
		return
	global_position += direction * speed * delta
	if visual_node != null:
		var elev: float = track_data.get_elevation_at_2d(global_position)
		visual_node.global_position = TrackData2D.to_3d(global_position, elev + 0.95)
		visual_node.rotation.y += delta * 5.0
		var s: float = 1.0 + sin(Time.get_ticks_msec() * 0.015) * 0.12
		visual_node.scale = Vector3.ONE * s


func _on_body_entered(body: Node2D) -> void:
	if _done or not (body is Racer2D):
		return
	var racer := body as Racer2D
	if racer == owner_racer:
		return
	_done = true
	racer.apply_slow_debuff(3.2, "ESPERMICIDA!")
	_cleanup()


func _cleanup() -> void:
	if visual_node != null and is_instance_valid(visual_node):
		visual_node.queue_free()
	queue_free()
