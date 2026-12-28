class_name IsometricCamera3D
extends Camera3D

## Dynamic arcade 2.5D follow camera with exhilarating speed sensation:
## - Smooth elevation tracking along hills/dips
## - Dynamic FOV punch (36° -> 47°) when accelerating & using turbo
## - Subtle high-speed micro-vibration + impact screen shake
## - Cinematic hero orbit around the winner after crossing the Útero finish line!

var target_racer: Racer2D
var _smooth_focus: Vector3 = Vector3.ZERO
var _shake_amount: float = 0.0
var _base_offset: Vector3 = Vector3(3.8, 13.4, 13.6)
var _victory_mode: bool = false
var _victory_orbit_angle: float = 0.0


func setup(racer: Racer2D) -> void:
	target_racer = racer
	fov = 36.0
	near = 0.2
	far = 420.0
	_victory_mode = false
	_smooth_focus = TrackData2D.to_3d(racer.global_position, racer.current_elevation + 0.6)
	global_position = _smooth_focus + _base_offset
	look_at(_smooth_focus, Vector3.UP)


func set_victory_target(winner: Racer2D) -> void:
	target_racer = winner
	_victory_mode = true
	_victory_orbit_angle = 0.35


func add_shake(amount: float) -> void:
	_shake_amount = minf(1.25, _shake_amount + amount)


func _process(delta: float) -> void:
	if target_racer == null:
		return

	if _victory_mode:
		_victory_orbit_angle += delta * 0.65
		var focus := TrackData2D.to_3d(target_racer.global_position, target_racer.current_elevation + 1.1)
		_smooth_focus = _smooth_focus.lerp(focus, clampf(delta * 4.5, 0.0, 1.0))
		var orbit_pos := _smooth_focus + Vector3(sin(_victory_orbit_angle) * 7.5, 4.4, cos(_victory_orbit_angle) * 7.5)
		global_position = global_position.lerp(orbit_pos, clampf(delta * 3.8, 0.0, 1.0))
		fov = lerpf(fov, 38.0, delta * 3.0)
		look_at(_smooth_focus, Vector3.UP)
		return

	var pos_3d: Vector3 = TrackData2D.to_3d(target_racer.global_position, target_racer.current_elevation + 0.45)
	var vel_dir_2d: Vector2 = Vector2.from_angle(target_racer.heading)
	var speed_ratio: float = target_racer.get_speed_ratio()
	var boosted: bool = target_racer.is_boosting or target_racer.pad_boost_timer > 0.0

	# Dynamic look-ahead + boost FOV punch for visceral speed feel
	var look_ahead := Vector3(vel_dir_2d.x, 0.0, vel_dir_2d.y) * (2.6 + speed_ratio * 3.4)
	var desired_focus: Vector3 = pos_3d + look_ahead
	_smooth_focus = _smooth_focus.lerp(desired_focus, clampf(delta * 6.8, 0.0, 1.0))

	var target_fov: float = 36.0 + clampf(speed_ratio, 0.0, 1.0) * 6.5 + (5.2 if boosted else 0.0)
	fov = lerpf(fov, target_fov, clampf(delta * 6.0, 0.0, 1.0))

	var zoom_mult: float = 1.0 + (0.14 if boosted else 0.0) + clampf(speed_ratio, 0.0, 1.0) * 0.07
	var desired_pos: Vector3 = _smooth_focus + _base_offset * zoom_mult

	# Subtle high-speed micro-vibration (never harms visibility)
	var hi_vib: float = (0.12 if boosted else (0.045 if speed_ratio > 0.65 else 0.0))
	var shake_total: float = _shake_amount + hi_vib
	var shake_offset := Vector3.ZERO
	if shake_total > 0.001:
		shake_offset = Vector3(
			randf_range(-1.0, 1.0),
			randf_range(-0.6, 0.6),
			randf_range(-1.0, 1.0)
		) * shake_total * 0.42
		_shake_amount = maxf(0.0, _shake_amount - delta * 2.9)

	global_position = global_position.lerp(desired_pos, clampf(delta * 6.2, 0.0, 1.0)) + shake_offset
	look_at(_smooth_focus, Vector3.UP)
