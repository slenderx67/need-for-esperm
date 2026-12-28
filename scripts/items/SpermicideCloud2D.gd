class_name SpermicideCloud2D
extends Area2D

## Cartoon white-and-blue bubbly Espermicida cloud projectile (v0.2).
## Carries a spinning Espermicida sachet core inside a soft misty cloud!

var owner_racer: Racer2D
var direction: Vector2 = Vector2.UP
var speed: float = 690.0
var life_timer: float = 2.6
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
	circle.radius = 52.0
	cs.shape = circle
	add_child(cs)

	body_entered.connect(_on_body_entered)

	visual_node = Node3D.new()

	# Textured white-blue Espermicida core sachet
	var core := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.1, 1.1, 0.28)
	core.mesh = bm
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.95, 0.97, 1.0)
	if ResourceLoader.exists("res://assets/textures/item_espermicida.png"):
		cmat.albedo_texture = load("res://assets/textures/item_espermicida.png")
	cmat.roughness = 0.28
	core.material_override = cmat
	visual_node.add_child(core)

	# Stylized cluster of soft white-and-blue mist bubbles
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.76, 0.90, 0.98, 0.62)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.22
	mat.emission_enabled = true
	mat.emission = Color(0.56, 0.80, 0.94)
	mat.emission_energy_multiplier = 0.28

	var offsets: Array[Vector3] = [
		Vector3(-0.78, 0.20, 0.25),
		Vector3(0.78, 0.16, -0.25),
		Vector3(0.0, 0.52, -0.45),
		Vector3(0.38, -0.10, 0.62),
		Vector3(-0.42, 0.08, -0.58),
	]
	for idx in range(offsets.size()):
		var mi := MeshInstance3D.new()
		var sph := SphereMesh.new()
		var r: float = 0.54 if idx % 2 == 0 else 0.42
		sph.radius = r
		sph.height = r * 2.0
		mi.mesh = sph
		mi.position = offsets[idx]
		mi.material_override = mat
		visual_node.add_child(mi)

	visual_node.position = TrackData2D.to_3d(pos_2d, track_data.get_elevation_at_2d(pos_2d) + 1.15)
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
		visual_node.global_position = TrackData2D.to_3d(global_position, elev + 1.15)
		visual_node.rotation.y += delta * 4.5
		var s: float = 1.0 + sin(Time.get_ticks_msec() * 0.014) * 0.10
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
