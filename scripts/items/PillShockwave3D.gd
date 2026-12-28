class_name PillShockwave3D
extends Node3D

## Expanding pink-and-white shockwave ring spawned by Pílula do Dia Seguinte (v0.2).

var _age: float = 0.0
var _duration: float = 0.78
var _ring: MeshInstance3D
var _packet: MeshInstance3D
var _mat: StandardMaterial3D


func setup(pos_2d: Vector2, elev: float) -> void:
	position = TrackData2D.to_3d(pos_2d, elev + 0.85)
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.25
	tm.outer_radius = 1.75
	tm.rings = 32
	tm.ring_segments = 12
	_ring.mesh = tm

	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.94, 0.64, 0.78, 0.88)
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.emission_enabled = true
	_mat.emission = Color(0.96, 0.88, 0.92)
	_mat.emission_energy_multiplier = 0.65
	_ring.material_override = _mat
	add_child(_ring)

	# Quick floating pink-white packet icon pop above center
	_packet = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.2, 1.2, 0.25)
	_packet.mesh = bm
	var pmat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/item_pilula.png"):
		pmat.albedo_texture = load("res://assets/textures/item_pilula.png")
	pmat.roughness = 0.25
	_packet.material_override = pmat
	_packet.position = Vector3(0.0, 2.2, 0.0)
	add_child(_packet)


func _process(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		queue_free()
		return
	var p: float = _age / _duration
	var sc: float = lerpf(1.0, 15.0, 1.0 - pow(1.0 - p, 2.2))
	_ring.scale = Vector3(sc, 1.0, sc)
	_mat.albedo_color.a = (1.0 - p) * 0.85
	if _packet != null:
		_packet.rotation.y += delta * 6.0
		_packet.position.y = 2.2 + p * 2.4
		_packet.scale = Vector3.ONE * (1.0 - p * 0.7)
