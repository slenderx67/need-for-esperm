class_name Racer2D
extends CharacterBody2D

## Upgraded 2D arcade physics racer with realistic KM/H mapping, drift boost ("Tsão"),
## 4 expressive mascot personalities, 4 fanciful contraceptive items (Camisinha,
## Espermicida, Pílula do Dia Seguinte, and rare DIU), slow debuff, and celebration state.

signal item_slots_changed(slots: Array[int], selected_index: int, action_kind: String, slot_index: int)
signal item_used(racer: Racer2D, item_id: int)
signal bump_occurred(world_pos: Vector2, intensity: float)
signal boost_state_changed(is_boosting: bool)
signal status_message(text: String, color: Color)

@export var racer_name: String = "VOCÊ"
@export var personality_id: int = 0 # 0=Protagonista, 1=Engraçado, 2=Competitiva, 3=Rival Malicioso
@export var is_player: bool = false
@export var accent_color: Color = Color(1.0, 0.42, 0.72, 1.0)
@export var body_tint: Color = Color(0.99, 0.98, 1.0, 1.0)
@export var eye_color: Color = Color(0.32, 0.72, 1.0, 1.0)

# Arcade racing physics tuning (calibrated to authentic KM/H!)
const MAX_SPEED: float = 560.0       # ~120 KM/H normal top speed
const BOOST_BONUS_SPEED: float = 250.0 # ~174 KM/H with Tsão turbo
const REVERSE_MAX_SPEED: float = 220.0
const KMH_SCALE: float = 0.2143      # 560 px/s -> 120 KM/H
const ACCEL: float = 780.0
const BRAKE_DECEL: float = 960.0
const COAST_DRAG: float = 340.0
const STEER_SPEED: float = 2.85
const DRIFT_STEER_MULT: float = 1.44
const LATERAL_GRIP: float = 8.4
const DRIFT_LATERAL_GRIP: float = 2.55
const RACER_RADIUS: float = 23.0

# Turbo ("Tsão") stamina tuning
const MAX_TSAO: float = 100.0
const TSAO_DRAIN_RATE: float = 31.0
const TSAO_REGEN_RATE: float = 13.5
const TSAO_DRIFT_REGEN_MULT: float = 2.6

# Runtime racing state
var heading: float = -PI * 0.5
var forward_speed: float = 0.0
var lateral_speed: float = 0.0
var steer_input: float = 0.0
var throttle_input: float = 0.0
var is_drifting: bool = false
var is_boosting: bool = false
var is_winner: bool = false
var tsao: float = 100.0
var current_elevation: float = 0.0

# Power-up & combat timers
var item_slots: Array[int] = [0, 0, 0]
var selected_slot: int = 0
var pad_boost_timer: float = 0.0
var shield_timer: float = 0.0
var has_condom_shield: bool = false
var slow_timer: float = 0.0
var stun_timer: float = 0.0
var spin_angle: float = 0.0
var hit_flash: float = 0.0
var knockback_vel: Vector2 = Vector2.ZERO
var collision_cooldown: float = 0.0

# Race tracking
var race_progress: float = 0.0
var race_distance: float = 0.0
var race_rank: int = 1
var current_zone: String = "LARGADA"
var finished: bool = false
var finish_time: float = 0.0
var can_move: bool = false

# AI settings
var track_data: TrackData2D
var ai_lane_offset: float = 0.0
var ai_skill: float = 0.92
var ai_item_delay: float = 0.0
var ai_rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(
	data: TrackData2D,
	start_pos: Vector2,
	start_angle: float,
	player_controlled: bool,
	display_name: String,
	base_col: Color,
	rim_col: Color,
	iris_col: Color,
	personality: int
) -> void:
	track_data = data
	global_position = start_pos
	heading = start_angle
	is_player = player_controlled
	racer_name = display_name
	body_tint = base_col
	accent_color = rim_col
	eye_color = iris_col
	personality_id = personality
	rotation = heading

	collision_layer = 2
	collision_mask = 1 | 2
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	ai_rng.randomize()
	ai_lane_offset = ai_rng.randf_range(-0.36, 0.36)
	ai_skill = ai_rng.randf_range(0.84, 0.98)

	if get_child_count() == 0:
		var cs := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = RACER_RADIUS
		cs.shape = circle
		add_child(cs)


func _physics_process(delta: float) -> void:
	if track_data == null:
		return

	_update_timers(delta)

	var throttle: float = 0.0
	var want_drift: bool = false
	var want_boost: bool = false

	if not can_move or finished:
		throttle = 0.0
		steer_input = 0.0
		want_drift = false
		want_boost = false
		if finished:
			forward_speed = move_toward(forward_speed, 0.0 if is_winner else 75.0, 320.0 * delta)
	elif stun_timer > 0.0:
		throttle = 0.0
		steer_input = 0.0
		spin_angle += delta * 15.0
		forward_speed = move_toward(forward_speed, 80.0, 560.0 * delta)
	elif is_player:
		var inp := _read_player_input()
		throttle = inp["throttle"]
		steer_input = inp["steer"]
		want_drift = inp["drift"]
		want_boost = inp["boost"]
	else:
		var ai_inp := _compute_ai_input(delta)
		throttle = ai_inp["throttle"]
		steer_input = ai_inp["steer"]
		want_drift = ai_inp["drift"]
		want_boost = ai_inp["boost"]

	throttle_input = throttle

	# Turbo ("Tsão") stamina drain/regen
	var prev_boosting: bool = is_boosting
	if want_boost and tsao > 3.5 and stun_timer <= 0.0 and not finished:
		is_boosting = true
		tsao = maxf(0.0, tsao - TSAO_DRAIN_RATE * delta)
	else:
		is_boosting = false
		var regen: float = TSAO_REGEN_RATE * (TSAO_DRIFT_REGEN_MULT if (is_drifting and absf(forward_speed) > 150.0) else 1.0)
		tsao = minf(MAX_TSAO, tsao + regen * delta)

	if prev_boosting != is_boosting:
		boost_state_changed.emit(is_boosting)

	# Steering scales naturally with forward speed
	is_drifting = want_drift and absf(forward_speed) > 170.0 and stun_timer <= 0.0
	var speed_factor: float = clampf(absf(forward_speed) / 240.0, 0.28, 1.0)
	var reverse_sign: float = -1.0 if forward_speed < -20.0 else 1.0
	var drift_mult: float = DRIFT_STEER_MULT if is_drifting else 1.0
	heading += steer_input * STEER_SPEED * drift_mult * speed_factor * reverse_sign * delta

	# Target top speed (with slow debuff & turbo bonuses)
	var top_speed: float = MAX_SPEED * (1.0 if is_player else ai_skill)
	if slow_timer > 0.0:
		top_speed *= 0.56
	if is_boosting:
		top_speed += BOOST_BONUS_SPEED
	if pad_boost_timer > 0.0:
		top_speed += 225.0

	var active_accel: float = ACCEL * (1.7 if (is_boosting or pad_boost_timer > 0.0) else 1.0)
	if throttle > 0.01:
		forward_speed = move_toward(forward_speed, top_speed * throttle, active_accel * delta)
	elif throttle < -0.01:
		if forward_speed > 20.0:
			forward_speed = move_toward(forward_speed, 0.0, BRAKE_DECEL * delta)
		else:
			forward_speed = move_toward(forward_speed, -REVERSE_MAX_SPEED, BRAKE_DECEL * 0.65 * delta)
	else:
		forward_speed = move_toward(forward_speed, 0.0, COAST_DRAG * delta)

	if (is_boosting or pad_boost_timer > 0.0) and throttle >= 0.0 and stun_timer <= 0.0:
		forward_speed = maxf(forward_speed, minf(top_speed, forward_speed + 500.0 * delta))

	var forward_dir := Vector2.from_angle(heading)
	var right_dir := Vector2(-forward_dir.y, forward_dir.x)

	var grip: float = DRIFT_LATERAL_GRIP if is_drifting else LATERAL_GRIP
	if is_drifting:
		lateral_speed += -steer_input * forward_speed * 0.55 * delta
	lateral_speed = move_toward(lateral_speed, 0.0, (absf(lateral_speed) * grip + 80.0) * delta)
	lateral_speed = clampf(lateral_speed, -260.0, 260.0)

	knockback_vel = knockback_vel.move_toward(Vector2.ZERO, 980.0 * delta)
	velocity = forward_dir * forward_speed + right_dir * lateral_speed + knockback_vel
	move_and_slide()
	_resolve_collisions()

	rotation = heading + spin_angle
	_update_track_progress()


func _update_timers(delta: float) -> void:
	if pad_boost_timer > 0.0:
		pad_boost_timer = maxf(0.0, pad_boost_timer - delta)
	if shield_timer > 0.0:
		shield_timer = maxf(0.0, shield_timer - delta)
		if shield_timer <= 0.0:
			has_condom_shield = false
	if slow_timer > 0.0:
		slow_timer = maxf(0.0, slow_timer - delta)
	if stun_timer > 0.0:
		stun_timer = maxf(0.0, stun_timer - delta)
		if stun_timer <= 0.0:
			spin_angle = 0.0
	else:
		spin_angle = move_toward(spin_angle, 0.0, delta * 12.0)
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta * 3.8)
	if collision_cooldown > 0.0:
		collision_cooldown = maxf(0.0, collision_cooldown - delta)


func _read_player_input() -> Dictionary:
	var throttle: float = Input.get_action_strength("accelerate") - Input.get_action_strength("brake")
	var steer: float = Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
	var want_drift: bool = Input.is_action_pressed("drift")
	var want_boost: bool = Input.is_action_pressed("boost")

	if Input.is_action_just_pressed("slot_1"):
		select_slot(0)
	elif Input.is_action_just_pressed("slot_2"):
		select_slot(1)
	elif Input.is_action_just_pressed("slot_3"):
		select_slot(2)

	if Input.is_action_just_pressed("use_item"):
		try_use_selected_item()

	return {
		"throttle": throttle,
		"steer": steer,
		"drift": want_drift,
		"boost": want_boost,
	}


func _compute_ai_input(delta: float) -> Dictionary:
	var info: Dictionary = track_data.get_closest_track_info(global_position)
	var look_idx: int = clampi(int(info["index"]) + 5, 0, track_data.centerline.size() - 1)
	var target_hw: float = track_data.half_widths[look_idx]
	var target_pt: Vector2 = track_data.centerline[look_idx] + track_data.normals[look_idx] * (ai_lane_offset * target_hw)

	for o in track_data.obstacles:
		var obs_pos: Vector2 = o["pos"]
		var d: float = global_position.distance_to(obs_pos)
		if d < 165.0:
			target_pt += (global_position - obs_pos).normalized() * (170.0 - d) * 1.4

	var desired_angle: float = (target_pt - global_position).angle()
	var angle_diff: float = wrapf(desired_angle - heading, -PI, PI)

	var steer: float = clampf(angle_diff * 2.4, -1.0, 1.0)
	var want_drift: bool = absf(angle_diff) > 0.50 and forward_speed > 280.0
	var want_boost: bool = absf(angle_diff) < 0.25 and tsao > 58.0 and slow_timer <= 0.0

	if _has_any_item():
		ai_item_delay -= delta
		if ai_item_delay <= 0.0:
			try_use_selected_item()

	return {
		"throttle": 1.0 if absf(angle_diff) < 1.35 else 0.65,
		"steer": steer,
		"drift": want_drift,
		"boost": want_boost,
	}


func _resolve_collisions() -> void:
	for i in range(get_slide_collision_count()):
		var col: KinematicCollision2D = get_slide_collision(i)
		var collider := col.get_collider()
		var n: Vector2 = col.get_normal()

		if collider is Racer2D:
			var other := collider as Racer2D
			if collision_cooldown <= 0.0:
				if has_condom_shield and not other.has_condom_shield:
					other.apply_hit_knockback(-n * 460.0, 0.72)
					apply_bump_velocity(n * 90.0)
					bump_occurred.emit(col.get_position(), 1.0)
				elif other.has_condom_shield and not has_condom_shield:
					apply_hit_knockback(n * 460.0, 0.72)
					other.apply_bump_velocity(-n * 90.0)
					bump_occurred.emit(col.get_position(), 1.0)
				else:
					apply_bump_velocity(n * 270.0)
					other.apply_bump_velocity(-n * 270.0)
					bump_occurred.emit(col.get_position(), 0.62)
				collision_cooldown = 0.22
		else:
			var reflected := velocity.bounce(n)
			var forward_dir := Vector2.from_angle(heading)
			var kept_speed: float = clampf(reflected.dot(forward_dir), -120.0, maxf(forward_speed * 0.88, 120.0))
			forward_speed = minf(forward_speed, maxf(kept_speed, forward_speed * 0.78))
			if n.length_squared() > 0.01 and collision_cooldown <= 0.0:
				knockback_vel += n * 105.0
				hit_flash = 0.24
				bump_occurred.emit(col.get_position(), 0.36)
				collision_cooldown = 0.14


func apply_bump_velocity(impulse: Vector2) -> void:
	knockback_vel += impulse
	hit_flash = maxf(hit_flash, 0.42)


func apply_hit_knockback(impulse: Vector2, stun_duration: float) -> void:
	if has_condom_shield:
		has_condom_shield = false
		shield_timer = 0.0
		hit_flash = 0.85
		knockback_vel += impulse * 0.30
		if is_player:
			status_message.emit("CAMISINHA PROTEGEU!", Color(1.0, 0.86, 0.32, 1.0))
		return

	knockback_vel += impulse
	stun_timer = maxf(stun_timer, stun_duration)
	hit_flash = 1.0
	forward_speed *= 0.44
	if is_player:
		status_message.emit("ATINGIDO!", Color(1.0, 0.26, 0.34, 1.0))


func apply_slow_debuff(duration: float, label: String = "LENTIDÃO!") -> void:
	if has_condom_shield:
		if is_player:
			status_message.emit("BLOQUEADO!", Color(1.0, 0.86, 0.32, 1.0))
		return
	slow_timer = maxf(slow_timer, duration)
	forward_speed *= 0.70
	hit_flash = maxf(hit_flash, 0.5)
	if is_player:
		status_message.emit(label, Color(0.56, 0.98, 0.38, 1.0))


func apply_boost_pad(pad_angle: float) -> void:
	pad_boost_timer = 1.15
	forward_speed = maxf(forward_speed, MAX_SPEED + 225.0)
	tsao = minf(MAX_TSAO, tsao + 22.0)
	knockback_vel += Vector2.from_angle(pad_angle) * 145.0
	if is_player:
		status_message.emit("ACELERAÇÃO!", Color(1.0, 0.82, 0.20, 1.0))


func try_pickup_item(item_id: int) -> bool:
	for i in range(item_slots.size()):
		if item_slots[i] == ItemDefinition.ItemType.NONE:
			item_slots[i] = item_id
			if item_slots[selected_slot] == ItemDefinition.ItemType.NONE:
				selected_slot = i
			item_slots_changed.emit(item_slots.duplicate(), selected_slot, "pickup", i)
			ai_item_delay = ai_rng.randf_range(1.2, 3.6)
			if is_player:
				var cat := ItemCatalog.create_default_items()
				if cat.has(item_id):
					var def: ItemDefinition = cat[item_id]
					status_message.emit("+ %s" % def.display_name, def.accent_color)
			return true
	return false


func select_slot(idx: int) -> void:
	selected_slot = clampi(idx, 0, item_slots.size() - 1)
	item_slots_changed.emit(item_slots.duplicate(), selected_slot, "select", selected_slot)


func try_use_selected_item() -> void:
	if stunned_or_locked():
		return
	var slot_idx: int = selected_slot
	if item_slots[slot_idx] == ItemDefinition.ItemType.NONE:
		for i in range(item_slots.size()):
			if item_slots[i] != ItemDefinition.ItemType.NONE:
				slot_idx = i
				break

	var item_id: int = item_slots[slot_idx]
	if item_id == ItemDefinition.ItemType.NONE:
		return

	item_slots[slot_idx] = ItemDefinition.ItemType.NONE
	for i in range(item_slots.size()):
		if item_slots[i] != ItemDefinition.ItemType.NONE:
			selected_slot = i
			break

	_activate_self_item_effect(item_id)
	item_used.emit(self, item_id)
	item_slots_changed.emit(item_slots.duplicate(), selected_slot, "use", slot_idx)


func _activate_self_item_effect(item_id: int) -> void:
	match item_id:
		ItemDefinition.ItemType.CONDOM:
			has_condom_shield = true
			shield_timer = 6.5
			if is_player:
				status_message.emit("CAMISINHA ATIVA!", Color(1.0, 0.48, 0.78, 1.0))
		ItemDefinition.ItemType.SPERMICIDE:
			if is_player:
				status_message.emit("ESPERMICIDA!", Color(0.45, 0.96, 0.36, 1.0))
		ItemDefinition.ItemType.PILL:
			if is_player:
				status_message.emit("ONDA DE REVERSÃO!", Color(1.0, 0.80, 0.24, 1.0))
		ItemDefinition.ItemType.IUD:
			if is_player:
				status_message.emit("DIU ESPECIAL!", Color(0.95, 0.28, 0.46, 1.0))


func stunned_or_locked() -> bool:
	return not can_move or finished or stun_timer > 0.0


func _has_any_item() -> bool:
	for id in item_slots:
		if id != ItemDefinition.ItemType.NONE:
			return true
	return false


func _update_track_progress() -> void:
	var info: Dictionary = track_data.get_closest_track_info(global_position)
	race_distance = float(info["distance"])
	race_progress = float(info["progress"])
	current_zone = str(info["zone"])
	current_elevation = lerpf(current_elevation, float(info["elevation"]), 0.14)


func get_speed_ratio() -> float:
	return clampf(absf(forward_speed) / (MAX_SPEED + BOOST_BONUS_SPEED), 0.0, 1.25)


func get_display_speed() -> int:
	# Authentic calibrated KM/H matching real physics velocity
	return int(round(absf(forward_speed) * KMH_SCALE))
