class_name RaceManager
extends Node

## Main controller for NEED FOR SPERM:
## connects expanded biological 2D physics, 3D organic cartoon visuals,
## 4 expressive mascot racers, AudioManager, all 4 fanciful items,
## slow-mo FECUNDADO! victory sequence, and refreshed arcade HUD + minimap.

@onready var physics_world_2d: Node2D = $PhysicsWorld2D
@onready var visual_world_3d: Node3D = $VisualWorld3D
@onready var iso_camera: IsometricCamera3D = $VisualWorld3D/IsometricCamera3D
@onready var hud: ProceduralHUD = $HUDLayer/ProceduralHUD

var audio_mgr: AudioManager
var track_data: TrackData2D
var track_blockout_2d: TrackBlockout2D
var track_blockout_3d: TrackBlockout3D
var items_visual_root: Node3D

var racers: Array[Racer2D] = []
var player_racer: Racer2D
var visuals: Array[SpermVisual3D] = []

var countdown_timer: float = 3.1
var race_started: bool = false
var race_time: float = 0.0
var race_over: bool = false
var debug_2d_enabled: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	Engine.time_scale = 1.0
	_rng.randomize()
	_build_race()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _build_race() -> void:
	audio_mgr = AudioManager.new()
	audio_mgr.name = "AudioManager"
	add_child(audio_mgr)

	track_data = TrackData2D.new()

	# 1. Expanded 2D physics blockout & hazards
	track_blockout_2d = TrackBlockout2D.new()
	track_blockout_2d.name = "TrackBlockout2D"
	physics_world_2d.add_child(track_blockout_2d)
	track_blockout_2d.setup(track_data)
	track_blockout_2d.racer_entered_boost.connect(_on_racer_entered_boost)
	track_blockout_2d.racer_hit_bubble.connect(_on_racer_hit_bubble)
	track_blockout_2d.racer_finished.connect(_on_racer_finished)

	# 2. Vibrant pink/red/orange biological 3D environment
	track_blockout_3d = TrackBlockout3D.new()
	track_blockout_3d.name = "TrackBlockout3D"
	visual_world_3d.add_child(track_blockout_3d)
	track_blockout_3d.setup(track_data)

	items_visual_root = Node3D.new()
	items_visual_root.name = "ItemsAndHazards3D"
	visual_world_3d.add_child(items_visual_root)
	track_blockout_2d.attach_dynamic_visuals(items_visual_root)

	# 3. Spawn floating capsule item pickups
	for i in range(track_data.item_spawns.size()):
		var spec: Dictionary = track_data.item_spawns[i]
		var box := ItemBox2D.new()
		box.name = "ItemCapsule_%d" % i
		physics_world_2d.add_child(box)
		box.setup(spec["pos"], float(spec["radius"]), float(spec["elev"]), items_visual_root)
		box.collected.connect(_on_item_box_collected)

	# 4. Spawn the 4 distinct expressive mascot racers!
	var roster: Array[Dictionary] = [
		{
			"name": "VOCÊ",
			"player": true,
			"body": Color(0.99, 0.98, 1.0),       # Branco perolado
			"accent": Color(1.0, 0.42, 0.68),
			"eye": Color(0.28, 0.72, 1.0),        # Olhos azuis claros
			"personality": 0,                     # Protagonista confiante
		},
		{
			"name": "BUBBA",
			"player": false,
			"body": Color(0.56, 0.86, 1.0),       # Azul-claro
			"accent": Color(0.24, 0.68, 0.96),
			"eye": Color(0.24, 0.88, 0.36),       # Olhos verdes
			"personality": 1,                     # Sorriso engraçado / amigável
		},
		{
			"name": "ROSA",
			"player": false,
			"body": Color(1.0, 0.44, 0.72),       # Rosa vibrante
			"accent": Color(0.95, 0.18, 0.48),
			"eye": Color(0.46, 0.26, 0.14),       # Olhos castanhos
			"personality": 2,                     # Expressão competitiva
		},
		{
			"name": "OURO",
			"player": false,
			"body": Color(1.0, 0.84, 0.22),       # Amarelo-dourado
			"accent": Color(0.96, 0.56, 0.10),
			"eye": Color(0.56, 0.96, 0.32),       # Olhos verdes claros
			"personality": 3,                     # Sorriso malicioso / rival
		},
	]

	for i in range(roster.size()):
		var cfg: Dictionary = roster[i]
		var racer := Racer2D.new()
		racer.name = "Racer_%d_%s" % [i, cfg["name"]]
		physics_world_2d.add_child(racer)
		racer.setup(
			track_data,
			track_data.start_positions[i],
			track_data.start_heading,
			bool(cfg["player"]),
			str(cfg["name"]),
			cfg["body"],
			cfg["accent"],
			cfg["eye"],
			int(cfg["personality"])
		)
		racer.item_used.connect(_on_racer_used_item)
		racer.bump_occurred.connect(_on_bump_occurred)
		racer.boost_state_changed.connect(func(active: bool) -> void:
			if racer.is_player and active:
				audio_mgr.play_sfx("turbo_burst", -5.0)
		)
		racers.append(racer)

		var vis := SpermVisual3D.new()
		vis.name = "SpermMascot_%d" % i
		visual_world_3d.add_child(vis)
		vis.setup(racer)
		visuals.append(vis)

		if bool(cfg["player"]):
			player_racer = racer

	# 5. Bind camera & HUD
	iso_camera.setup(player_racer)
	hud.setup(track_data, player_racer)
	hud.restart_requested.connect(_restart_race)
	hud.victory_baby_started.connect(func() -> void:
		audio_mgr.play_sfx("baby_cry", -1.0)
	)
	player_racer.status_message.connect(hud.show_toast)
	player_racer.item_slots_changed.connect(hud.update_item_slots)
	hud.update_item_slots(player_racer.item_slots, player_racer.selected_slot)


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_debug"):
		debug_2d_enabled = not debug_2d_enabled
		track_blockout_2d.set_debug_visible(debug_2d_enabled)

	if Input.is_action_just_pressed("restart"):
		_restart_race()
		return

	if not race_started:
		countdown_timer -= delta
		if countdown_timer > 0.0:
			hud.set_countdown_text(str(ceili(countdown_timer)))
		else:
			race_started = true
			hud.set_countdown_text("VAI!")
			audio_mgr.play_sfx("pickup_item", -4.0, 1.15)
			for r in racers:
				r.can_move = true
			get_tree().create_timer(0.85).timeout.connect(func() -> void:
				if is_instance_valid(hud):
					hud.set_countdown_text("")
			)
	elif not race_over:
		race_time += delta
	else:
		# Smooth cinematic slow-motion right after the winner crosses the finish line
		Engine.time_scale = move_toward(Engine.time_scale, 0.36, delta * 1.4)

	_update_rankings()
	if player_racer != null:
		audio_mgr.update_swim_intensity(player_racer.get_speed_ratio(), player_racer.is_boosting)
		var dots: Array[Dictionary] = []
		for r in racers:
			dots.append({"pos": r.global_position, "color": r.body_tint, "is_player": r.is_player})
		hud.update_telemetry(
			player_racer.get_display_speed(),
			player_racer.get_speed_ratio(),
			player_racer.tsao / Racer2D.MAX_TSAO,
			player_racer.race_rank,
			racers.size(),
			player_racer.race_progress,
			player_racer.current_zone,
			race_time,
			player_racer.throttle_input > 0.1,
			player_racer.is_boosting or player_racer.pad_boost_timer > 0.0,
			player_racer.has_condom_shield,
			player_racer.slow_timer > 0.0,
			dots
		)


func _update_rankings() -> void:
	var sorted: Array[Racer2D] = racers.duplicate()
	sorted.sort_custom(func(a: Racer2D, b: Racer2D) -> bool:
		if a.finished and b.finished:
			return a.finish_time < b.finish_time
		if a.finished != b.finished:
			return a.finished
		return a.race_distance > b.race_distance
	)
	for i in range(sorted.size()):
		sorted[i].race_rank = i + 1


func _on_racer_entered_boost(body: Node2D, pad_angle: float) -> void:
	if body is Racer2D:
		var racer := body as Racer2D
		racer.apply_boost_pad(pad_angle)
		if racer.is_player:
			audio_mgr.play_sfx("turbo_burst", -4.5, 1.1)
			iso_camera.add_shake(0.32)


func _on_racer_hit_bubble(body: Node2D, bubble_pos: Vector2) -> void:
	if body is Racer2D:
		var racer := body as Racer2D
		var away: Vector2 = (racer.global_position - bubble_pos).normalized()
		racer.apply_bump_velocity(away * 140.0)
		racer.apply_slow_debuff(1.35, "BOLHA!")
		if racer.is_player:
			audio_mgr.play_sfx("bubble_pop", -3.0)
			iso_camera.add_shake(0.24)


func _on_item_box_collected(_box: ItemBox2D, racer: Racer2D) -> void:
	var rank_ratio: float = float(racer.race_rank - 1) / maxf(float(racers.size() - 1), 1.0)
	var item_id: int = ItemCatalog.get_random_item_id(_rng, rank_ratio)
	if racer.try_pickup_item(item_id) and racer.is_player:
		audio_mgr.play_sfx("pickup_item", -4.0)


func _on_racer_used_item(racer: Racer2D, item_id: int) -> void:
	match item_id:
		ItemDefinition.ItemType.CONDOM:
			if racer.is_player:
				audio_mgr.play_sfx("shield_on", -3.5)
		ItemDefinition.ItemType.SPERMICIDE:
			var forward_dir := Vector2.from_angle(racer.heading)
			var spawn_pos := racer.global_position + forward_dir * 46.0
			var cloud := SpermicideCloud2D.new()
			physics_world_2d.add_child(cloud)
			cloud.setup(spawn_pos, forward_dir, racer, track_data, items_visual_root)
			if racer.is_player:
				audio_mgr.play_sfx("spermicide_spray", -3.0)
		ItemDefinition.ItemType.PILL:
			var wave := PillShockwave3D.new()
			items_visual_root.add_child(wave)
			wave.setup(racer.global_position, racer.current_elevation)
			# Slow & push nearby rival racers in 2D physics
			for other in racers:
				if other != racer and other.global_position.distance_to(racer.global_position) < 420.0:
					var away: Vector2 = (other.global_position - racer.global_position).normalized()
					other.apply_bump_velocity(away * 260.0)
					other.apply_slow_debuff(2.8, "ONDA DE REVERSÃO!")
			if racer.is_player:
				audio_mgr.play_sfx("pill_wave", -3.0)
				iso_camera.add_shake(0.38)
		ItemDefinition.ItemType.IUD:
			var drop_pos: Vector2 = racer.global_position - Vector2.from_angle(racer.heading) * 52.0
			var trap := TrapIUD2D.new()
			physics_world_2d.add_child(trap)
			trap.setup(drop_pos, racer.heading, racer, track_data.get_elevation_at_2d(drop_pos), items_visual_root)
			if racer.is_player:
				audio_mgr.play_sfx("diu_drop", -3.0)


func _on_bump_occurred(world_pos: Vector2, intensity: float) -> void:
	if player_racer != null and world_pos.distance_to(player_racer.global_position) < 280.0:
		iso_camera.add_shake(intensity * 0.52)
		audio_mgr.play_sfx("bump_hit", -7.0, randf_range(0.92, 1.12))


func _on_racer_finished(body: Node2D) -> void:
	if not (body is Racer2D):
		return
	var racer := body as Racer2D
	if racer.finished or not race_started:
		return
	racer.finished = true
	racer.finish_time = race_time
	_update_rankings()

	# Special FECUNDADO! victory sequence triggers ONLY when the 1st racer crosses the Útero finish!
	if not race_over:
		race_over = true
		racer.is_winner = true
		iso_camera.set_victory_target(racer)
		audio_mgr.duck_music_for_victory()
		audio_mgr.play_sfx("victory_fanfare", -1.5)

		var sorted: Array[Racer2D] = racers.duplicate()
		sorted.sort_custom(func(a: Racer2D, b: Racer2D) -> bool:
			if a.finished and b.finished:
				return a.finish_time < b.finish_time
			if a.finished != b.finished:
				return a.finished
			return a.race_distance > b.race_distance
		)
		var standings: Array[Dictionary] = []
		for r in sorted:
			standings.append({
				"name": r.racer_name,
				"color": r.body_tint,
				"finished": r.finished,
				"time": r.finish_time,
				"progress": r.race_progress,
			})
		hud.start_victory_sequence(racer.racer_name, standings)


func _restart_race() -> void:
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()
