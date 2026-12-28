class_name IsometricCamera3D
extends Camera3D

## Smooth isometric 2.5D camera following the player sperm racer.
## Narrow FOV delivers stylized isometric perspective while keeping Godot Forward+
## lighting, reflections, volumetric fog, and shadows crisp and cinematic.

var target_racer: Racer2D
var _smooth_focus: Vector3 = Vector3.ZERO
var _shake_amount: float = 0.0
var _base_offset: Vector3 = Vector3(5.6, 14.5, 13.8)


func setup(racer: Racer2D) -> void:
	target_racer = racer
	fov = 34.0
	near = 0.2
	far = 360.0
	_smooth_focus = TrackData2D.to_3d(racer.global_position, 0.5)
	global_position = _smooth_focus + _base_offset
	look_at(_smooth_focus, Vector3.UP)


func add_shake(amount: float) -> void:
	_shake_amount = minf(1.2, _shake_amount + amount)


func _process(delta: float) -> void:
	if target_racer == null:
		return

	var pos_3d: Vector3 = TrackData2D.to_3d(target_racer.global_position, 0.4)
	var vel_dir_2d: Vector2 = Vector2.from_angle(target_racer.heading)
	var speed_ratio: float = target_racer.get_speed_ratio()

	# Subtle isometric look-ahead toward travel direction
	var look_ahead := Vector3(vel_dir_2d.x, 0.0, vel_dir_2d.y) * (2.2 + speed_ratio * 2.8)
	var desired_focus: Vector3 = pos_3d + look_ahead
	_smooth_focus = _smooth_focus.lerp(desired_focus, clampf(delta * 6.5, 0.0, 1.0))

	# Pull slightly back when boosting with Tsão or Pílula
	var boost_zoom: float = 1.0 + (0.14 if (target_racer.is_boosting or target_racer.pill_timer > 0.0) else 0.0) + speed_ratio * 0.08
	var desired_pos: Vector3 = _smooth_focus + _base_offset * boost_zoom

	var shake_offset := Vector3.ZERO
	if _shake_amount > 0.001:
		shake_offset = Vector3(
			randf_range(-1.0, 1.0),
			randf_range(-0.6, 0.6),
			randf_range(-1.0, 1.0)
		) * _shake_amount * 0.55
		_shake_amount = maxf(0.0, _shake_amount - delta * 2.8)

	global_position = global_position.lerp(desired_pos, clampf(delta * 5.8, 0.0, 1.0)) + shake_offset
	look_at(_smooth_focus, Vector3.UP)
