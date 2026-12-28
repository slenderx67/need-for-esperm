class_name PillShockwave3D
extends Node3D

## Expanding pink-gold reversal shockwave ring spawned by Pílula do Dia Seguinte.

var _age: float = 0.0
var _duration: float = 0.72
var _ring: MeshInstance3D
var _mat: StandardMaterial3D


func setup(pos_2d: Vector2, elev: float) -> void:
	position = TrackData2D.to_3d(pos_2d, elev + 0.65)
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.2
	tm.outer_radius = 1.65
	tm.rings = 32
	tm.ring_segments = 12
	_ring.mesh = tm

	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(1.0, 0.80, 0.24, 0.92)
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.emission_enabled = true
	_mat.emission = Color(1.0, 0.44, 0.72)
	_mat.emission_energy_multiplier = 2.8
	_ring.material_override = _mat
	add_child(_ring)


func _process(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		queue_free()
		return
	var p: float = _age / _duration
	var sc: float = lerpf(1.0, 14.5, 1.0 - pow(1.0 - p, 2.2))
	scale = Vector3(sc, 1.0, sc)
	_mat.albedo_color.a = (1.0 - p) * 0.95
