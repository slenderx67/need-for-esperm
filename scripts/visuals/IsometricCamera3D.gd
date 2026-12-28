class_name IsometricCamera3D
extends Camera3D

## Wide orthogonal isometric 2.5D camera (~40 deg pitch) for NEED FOR SPERM v0.2:
## - True PROJECTION_ORTHOGONAL for crisp, consistent isometric readability
## - Pulled well back so curves, obstacles, items, and all 4 racers stay clearly visible
## - Subtle look-ahead + orthogonal size breathing on acceleration/turbo + curve sway
## - Switches smoothly to cinematic perspective orbit on FECUNDADO! victory finish!

const BASE_ORTHO_SIZE: float = 40.0
const MAX_SPEED_ORTHO_EXTRA: float = 4.5
const BOOST_ORTHO_EXTRA: float = 4.0

var target_racer: Racer2D
var _smooth_focus: Vector3 = Vector3.ZERO
var _smooth_turn_offset: Vector3 = Vector3.ZERO
var _shake_amount: float = 0.0
# ~40.3 deg vertical pitch, gentle 26 deg isometric side angle
var _base_offset: Vector3 = Vector3(20.2, 39.0, 41.3)
var _victory_mode: bool = false
var _victory_orbit_angle: float = 0.0


func setup(racer: Racer2D) -> void:
	target_racer = racer
	projection = Camera3D.PROJECTION_ORTHOGONAL
	size = BASE_ORTHO_SIZE
	fov = 38.0
	near = 0.5
	far = 520.0
	_victory_mode = false
	_smooth_turn_offset = Vector3.ZERO
	_smooth_focus = TrackData2D.to_3d(racer.global_position, racer.current_elevation + 0.6)
	global_position = _smooth_focus + _base_offset
	look_at(_smooth_focus, Vector3.UP)


func set_victory_target(winner: Racer2D) -> void:
	target_racer = winner
	_victory_mode = true
	_victory_orbit_angle = 0.45
	# Perspective framing makes the hero orbit around the winner & Útero pop!
	projection = Camera3D.PROJECTION_PERSPECTIVE
	fov = 40.0


func add_shake(amount: float) -> void:
	_shake_amount = minf(1.1, _shake_amount + amount)


func _process(delta: float) -> void:
	if target_racer == null:
		return

	if _victory_mode:
		_victory_orbit_angle += delta * 0.62
		var focus := TrackData2D.to_3d(target_racer.global_position, target_racer.current_elevation + 1.1)
		_smooth_focus = _smooth_focus.lerp(focus, clampf(delta * 4.2, 0.0, 1.0))
		var orbit_pos := _smooth_focus + Vector3(sin(_victory_orbit_angle) * 8.6, 5.2, cos(_victory_orbit_angle) * 8.6)
		global_position = global_position.lerp(orbit_pos, clampf(delta * 3.8, 0.0, 1.0))
		fov = lerpf(fov, 38.0, clampf(delta * 3.0, 0.0, 1.0))
		look_at(_smooth_focus, Vector3.UP)
		return

	# Ensure orthogonal isometric mode during racing
	if projection != Camera3D.PROJECTION_ORTHOGONAL:
		projection = Camera3D.PROJECTION_ORTHOGONAL

	var pos_3d: Vector3 = TrackData2D.to_3d(target_racer.global_position, target_racer.current_elevation + 0.5)
	var vel_dir_2d: Vector2 = Vector2.from_angle(target_racer.heading)
	var right_dir_2d := Vector2(-vel_dir_2d.y, vel_dir_2d.x)
	var speed_ratio: float = target_racer.get_speed_ratio()
	var boosted: bool = target_racer.is_boosting or target_racer.pad_boost_timer > 0.0

	# Generous look-ahead along heading so upcoming curves and hazards are readable early
	var look_ahead := Vector3(vel_dir_2d.x, 0.0, vel_dir_2d.y) * (5.2 + speed_ratio * 6.4)
	# Subtle lateral shift into turns for dynamic arcade cornering feel
	var desired_turn := Vector3(right_dir_2d.x, 0.0, right_dir_2d.y) * (target_racer.steer_input * 1.9 * clampf(speed_ratio, 0.2, 1.0))
	_smooth_turn_offset = _smooth_turn_offset.lerp(desired_turn, clampf(delta * 3.8, 0.0, 1.0))

	var desired_focus: Vector3 = pos_3d + look_ahead + _smooth_turn_offset
	_smooth_focus = _smooth_focus.lerp(desired_focus, clampf(delta * 6.0, 0.0, 1.0))

	# Smooth orthogonal zoom-out at high speed / turbo (no fish-eye distortion!)
	var target_size: float = BASE_ORTHO_SIZE + clampf(speed_ratio, 0.0, 1.0) * MAX_SPEED_ORTHO_EXTRA + (BOOST_ORTHO_EXTRA if boosted else 0.0)
	size = lerpf(size, target_size, clampf(delta * 4.5, 0.0, 1.0))

	# Gentle micro-vibration on boost / impact shake
	var hi_vib: float = (0.09 if boosted else (0.025 if speed_ratio > 0.72 else 0.0))
	var shake_total: float = _shake_amount + hi_vib
	var shake_offset := Vector3.ZERO
	if shake_total > 0.001:
		shake_offset = Vector3(
			randf_range(-1.0, 1.0),
			randf_range(-0.4, 0.4),
			randf_range(-1.0, 1.0)
		) * shake_total * 0.48
		_shake_amount = maxf(0.0, _shake_amount - delta * 3.2)

	var desired_pos: Vector3 = _smooth_focus + _base_offset
	global_position = global_position.lerp(desired_pos, clampf(delta * 6.0, 0.0, 1.0)) + shake_offset
	look_at(_smooth_focus, Vector3.UP)
