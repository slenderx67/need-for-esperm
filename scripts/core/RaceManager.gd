class_name RaceManager
extends Node

## Main controller connecting:
## - Pure 2D physics blockout & combat (TrackBlockout2D, Racer2D, ItemBox2D, TrapIUD2D)
## - Ultra-realistic Forward+ 2.5D isometric view (TrackBlockout3D, SpermVisual3D, IsometricCamera3D)
## - Procedural isometric purple/pink HUD (ProceduralHUD)

@onready var physics_world_2d: Node2D = $PhysicsWorld2D
@onready var visual_world_3d: Node3D = $VisualWorld3D
@onready var iso_camera: IsometricCamera3D = $VisualWorld3D/IsometricCamera3D
@onready var hud: ProceduralHUD = $HUDLayer/ProceduralHUD

var track_data: TrackData2D
var track_blockout_2d: TrackBlockout2D
var track_blockout_3d: TrackBlockout3D
var items_visual_root: Node3D

var racers: Array[Racer2D] = []
var player_racer: Racer2D
var visuals: Array[SpermVisual3D] = []

var countdown_timer: float = 3.2
var race_started: bool = false
var race_time: float = 0.0
var race_over: bool = false
var debug_2d_enabled: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_build_race()


func _build_race() -> void:
	track_data = TrackData2D.new()

	# 1. Pure 2D physics blockout
	track_blockout_2d = TrackBlockout2D.new()
	track_blockout_2d.name = "TrackBlockout2D"
	physics_world_2d.add_child(track_blockout_2d)
	track_blockout_2d.setup(track_data)
	track_blockout_2d.racer_entered_boost.connect(_on_racer_entered_boost)
	track_blockout_2d.racer_finished.connect(_on_racer_finished)

	# 2. 2.5D Forward+ extruded blockout view
	track_blockout_3d = TrackBlockout3D.new()
	track_blockout_3d.name = "TrackBlockout3D"
	visual_world_3d.add_child(track_blockout_3d)
	track_blockout_3d.setup(track_data)

	items_visual_root = Node3D.new()
	items_visual_root.name = "ItemsAndTraps3D"
	visual_world_3d.add_child(items_visual_root)

	# 3. Spawn item boxes on track
	for i in range(track_data.item_spawns.size()):
		var spec: Dictionary = track_data.item_spawns[i]
		var box := ItemBox2D.new()
		box.name = "ItemBox_%d" % i
		physics_world_2d.add_child(box)
		box.setup(spec["pos"], float(spec["radius"]), items_visual_root)
		box.collected.connect(_on_item_box_collected)

	# 4. Spawn 4 sperm racers (player + 3 AI rivals)
	var roster: Array[Dictionary] = [
		{"name": "VOCÊ", "player": true, "body": Color(0.98, 0.94, 1.0), "accent": Color(0.84, 0.32, 1.0)},
		{"name": "ALFA", "player": false, "body": Color(1.0, 0.86, 0.94), "accent": Color(1.0, 0.24, 0.62)},
		{"name": "BETA", "player": false, "body": Color(0.86, 0.92, 1.0), "accent": Color(0.46, 0.52, 1.0)},
		{"name": "OMEGA", "player": false, "body": Color(0.96, 0.88, 1.0), "accent": Color(0.68, 0.22, 0.94)},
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
			cfg["accent"]
		)
		racer.item_used.connect(_on_racer_used_item)
		racer.bump_occurred.connect(_on_bump_occurred)
		racers.append(racer)

		var vis := SpermVisual3D.new()
		vis.name = "SpermVisual_%d" % i
		visual_world_3d.add_child(vis)
		vis.setup(racer)
		visuals.append(vis)

		if bool(cfg["player"]):
			player_racer = racer

	# 5. Bind isometric camera & procedural HUD
	iso_camera.setup(player_racer)
	hud.setup(player_racer)
	hud.restart_requested.connect(_restart_race)
	player_racer.status_message.connect(hud.show_toast)
	player_racer.item_slots_changed.connect(hud.update_item_slots)

	# Give the player a starting item slot feel (optional empty? Keep 3 clean empty slots ready to pick up!)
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
			for r in racers:
				r.can_move = true
			get_tree().create_timer(0.85).timeout.connect(func() -> void:
				if is_instance_valid(hud):
					hud.set_countdown_text("")
			)
	elif not race_over:
		race_time += delta

	_update_rankings()
	if player_racer != null:
		hud.update_telemetry(
			player_racer.get_display_speed(),
			player_racer.get_speed_ratio(),
			player_racer.tsao / Racer2D.MAX_TSAO,
			player_racer.race_rank,
			racers.size(),
			player_racer.race_progress,
			player_racer.current_zone,
			race_time,
			player_racer.is_boosting or player_racer.pill_timer > 0.0 or player_racer.pad_boost_timer > 0.0,
			player_racer.has_condom_shield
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
			iso_camera.add_shake(0.28)


func _on_item_box_collected(_box: ItemBox2D, racer: Racer2D) -> void:
	var rank_ratio: float = float(racer.race_rank - 1) / maxf(float(racers.size() - 1), 1.0)
	var item_id: int = ItemCatalog.get_random_item_id(_rng, rank_ratio)
	racer.try_pickup_item(item_id)


func _on_racer_used_item(racer: Racer2D, item_id: int) -> void:
	if item_id == ItemDefinition.ItemType.IUD:
		var drop_pos: Vector2 = racer.global_position - Vector2.from_angle(racer.heading) * 48.0
		var trap := TrapIUD2D.new()
		physics_world_2d.add_child(trap)
		trap.setup(drop_pos, racer.heading, racer, items_visual_root)
	elif item_id == ItemDefinition.ItemType.PILL and racer.is_player:
		iso_camera.add_shake(0.35)


func _on_bump_occurred(world_pos: Vector2, intensity: float) -> void:
	if player_racer != null and world_pos.distance_to(player_racer.global_position) < 260.0:
		iso_camera.add_shake(intensity * 0.52)


func _on_racer_finished(body: Node2D) -> void:
	if not (body is Racer2D):
		return
	var racer := body as Racer2D
	if racer.finished or not race_started:
		return
	racer.finished = true
	racer.finish_time = race_time
	_update_rankings()

	if racer.is_player:
		race_over = true
		hud.show_finish_panel(racer.race_rank, racers.size(), race_time)


func _restart_race() -> void:
	get_tree().reload_current_scene()
