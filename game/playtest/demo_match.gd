class_name DemoMatch
extends Node2D

enum State { COUNTDOWN, PLAYING, RESULTS }
const FLAG_REACH := 188.0
const CAPTURE_SECONDS := 5.0
const MAX_SCORE := 5
const WORLD_MASK := 5

@export var countdown_seconds := 10.0
@export var match_seconds := 600.0
@export var respawn_seconds := 10.0
@export var respawn_guns: Array[GunDefinition]

@onready var arena: Node2D = $OutpostV4Minimal
@onready var player: DemoPawn = $Player
@onready var bot: DemoPawn = $RedBot
@onready var combat: DemoCombat = $Combat
@onready var loot: Node2D = $LootSpawns
@onready var world_drops: Node2D = $PlayerDrops

var state := State.COUNTDOWN
var time_left: float
var countdown: float
var scores := PackedInt32Array([0, 0])
var phases := PackedInt32Array([0, 0])
var center_phase := 0
var flags: Array[DemoFlag] = []
var navigation := DemoNavigation.new()
var bot_brain := DemoBot.new()
var capture_time := PackedFloat64Array([0, 0])
var winner := -1
var player_drop_target: ItemDrop
var player_flag_target: DemoFlag
var wheel_open := false

var _objectives: Array[Node2D] = []
var _initialized := false
var _bot_fire_in := 0.0
var _position_before_capture := [Vector2.INF, Vector2.INF]
var _last_ground := [Vector2.ZERO, Vector2.ZERO]
var _kills := PackedStringArray()
var _pawn_ready := false
var _pending_drop := Vector2i(-1, 0)
var _pending_drop_slot := -1


func _ready() -> void:
	time_left = match_seconds
	countdown = countdown_seconds
	combat.pawns.assign([player, bot])
	_objectives.assign([arena.get_node("Objectives/Blue"), arena.get_node("Objectives/Red")])
	for team in 2:
		var flag := DemoFlag.new()
		flag.team = team
		flag.base_point = _objectives[team].get_node("FlagBase").global_position
		add_child(flag)
		flag.set_base()
		flags.append(flag)
	_last_ground = [player.global_position, bot.global_position]


func _physics_process(delta: float) -> void:
	if not _initialized:
		var shape := player.get_node("Collider").shape as CircleShape2D
		var size: Vector2 = arena.get_node("MinimalVisuals").map_size
		navigation.build(arena, size, shape.radius * player.global_scale.x)
		_initialized = true
	if state == State.COUNTDOWN:
		countdown = maxf(0.0, countdown - delta)
		if countdown <= 0.0:
			start_round()
		return
	if state != State.PLAYING:
		return

	var tick_length := minf(delta, time_left)
	if bot.alive:
		bot_brain.update(tick_length, self, bot, player)
	_tick_player(tick_length)
	_tick_bot(tick_length)
	for flag in flags:
		flag.sync_position()
		if flag.carrier != null and flag.carrier.team_id == flag.team:
			var return_radius := area_radius(_objectives[flag.team].get_node("FlagBase")) + 48.0
			if flag.global_position.distance_to(flag.base_point) <= return_radius:
				flag.set_base()
	bot.visual.visible = bot.alive and combat.smoke_visible(player.global_position, bot.global_position)
	bot.get_node("FootShadow").visible = bot.visual.visible
	for pawn in combat.pawns:
		if capture_time[pawn.team_id] >= CAPTURE_SECONDS - 0.000001 and pawn.alive and inside_capture(pawn):
			var flag := carried_flag(pawn)
			if flag != null and flag.team != pawn.team_id:
				scores[pawn.team_id] += 1
				pawn.captures += 1
				phases[flag.team] = mini(4, scores[pawn.team_id])
				flag.set_base()
				_reset_capture(pawn.team_id)
	time_left = maxf(0.0, time_left - delta)
	if scores[0] >= MAX_SCORE or scores[1] >= MAX_SCORE or time_left <= 0.0001:
		_finish_round()
	else:
		_update_center_phase()


func start_round() -> void:
	if state != State.COUNTDOWN:
		return
	state = State.PLAYING
	for pawn in combat.pawns:
		_spawn(pawn, 0.0)
	_pawn_ready = true
	for marker in loot.find_children("*", "Marker2D", true, false):
		if marker is ItemDropLocation:
			marker.start()


func _tick_player(delta: float) -> void:
	if not _tick_life(player, delta):
		return
	var enabled := player._controls_enabled
	var move := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down") if enabled else Vector2.ZERO
	var aim := get_global_mouse_position()
	if enabled:
		var actions: Array[StringName] = [&"equip_primary", &"equip_secondary", &"equip_melee", &"equip_cards", &"equip_grenades"]
		for index in actions.size():
			if Input.is_action_just_pressed(actions[index]):
				player.equip(index)
		if Input.is_action_just_pressed(&"drop_flag"):
			drop_carried_flag(player)
	if _pending_drop.x >= 0:
		if enabled and player.equipped_slot == _pending_drop_slot:
			player.drop_stack(_pending_drop.x, _pending_drop.y == 1, self)
		_pending_drop.x = -1
	_refresh_player_targets()
	_tick_pawn(player, move, aim, enabled and Input.is_action_pressed(&"interact"), enabled and Input.is_action_just_pressed(&"interact"), player_drop_target, delta)
	if enabled and Input.is_action_just_pressed(&"reload") and player.equipped_gun != null:
		player.equipped_gun.start_reload()
	var held := Input.is_action_pressed(&"fire")
	if not held:
		player._fire_blocked_until_release = false
	if enabled and not wheel_open and not player._fire_blocked_until_release:
		player.attack(aim, Input.is_action_just_pressed(&"fire"), held, combat)



func request_stack_drop(index: int, single: bool) -> void:
	_pending_drop = Vector2i(index, int(single))
	_pending_drop_slot = player.equipped_slot


func _tick_bot(delta: float) -> void:
	if not _tick_life(bot, delta):
		return
	var target := bot_brain.target_drop
	if not is_instance_valid(target) or target.is_queued_for_deletion() or not can_reach(bot, target.global_position, ItemDrop.PICKUP_DISTANCE):
		target = nearby_drop(bot)
	_tick_pawn(bot, bot_brain.direction, bot_brain.aim, bot_brain.interact, bot_brain.interact, target, delta)
	if bot_brain.reload and bot.equipped_gun != null:
		bot.equipped_gun.start_reload()
	_bot_fire_in -= delta
	if bot_brain.fire and _bot_fire_in <= 0.0:
		bot.attack(bot_brain.aim, true, false, combat)
		_bot_fire_in = 0.19


func _tick_life(pawn: DemoPawn, delta: float) -> bool:
	if pawn.alive:
		pawn.base_team = _team_area_at(pawn.global_position)
		pawn.tick(delta, combat)
		return pawn.alive
	pawn.respawn_remaining -= delta
	if pawn.respawn_remaining <= 0.0:
		_spawn(pawn, 5.0)
	return false


func _tick_pawn(pawn: DemoPawn, move: Vector2, aim: Vector2, held: bool, pressed: bool, target: ItemDrop, delta: float) -> void:
	var team := pawn.team_id
	var flag := carried_flag(pawn)
	var valid_channel := held and move.is_zero_approx() and flag != null and flag.team != team and inside_capture(pawn)
	if valid_channel:
		var point := pawn.global_position
		if capture_time[team] > 0.0 and point.distance_squared_to(_position_before_capture[team]) > 0.25:
			_reset_capture(team)
		else:
			capture_time[team] += delta
			_position_before_capture[team] = point
	else:
		_reset_capture(team)
		if pressed:
			var nearby := nearby_flag(pawn)
			if nearby != null:
				nearby.give_to(pawn)
				pawn.flag_cooldown = 2.0
				pawn.spawn_protection = 0.0
			elif is_instance_valid(target) and not target.is_queued_for_deletion() and can_reach(pawn, target.global_position, ItemDrop.PICKUP_DISTANCE):
				pawn.pick_up(target, self)
				if target == player_drop_target and target.is_queued_for_deletion():
					player_drop_target = null
	pawn.move_and_aim(move, aim, delta)
	pawn.base_team = _team_area_at(pawn.global_position)
	if valid_channel and pawn.global_position.distance_squared_to(_position_before_capture[team]) > 0.25:
		_reset_capture(team)
	if navigation.point_is_clear(pawn.global_position):
		_last_ground[team] = pawn.global_position


func _spawn(pawn: DemoPawn, protection: float) -> void:
	var options := _objectives[pawn.team_id].get_node("Spawns").get_children()
	options.shuffle()
	var point: Vector2 = options.front().global_position
	if not _pawn_ready and navigation.point_is_clear(pawn.global_position):
		point = pawn.global_position
	else:
		for marker: Node2D in options:
			if navigation.point_is_clear(marker.global_position):
				point = marker.global_position
				break
	var index := mini(phases[pawn.team_id], respawn_guns.size() - 1)
	pawn.spawn_at(point, respawn_guns[index], protection)
	pawn.base_team = _team_area_at(point)
	_last_ground[pawn.team_id] = point


func on_pawn_killed(pawn: DemoPawn, source: int) -> void:
	_reset_capture(pawn.team_id)
	drop_carried_flag(pawn, true)
	pawn.release_loadout(self)
	pawn.deaths += 1
	pawn.respawn_remaining = respawn_seconds
	var killer := instance_from_id(source) as DemoPawn if is_instance_id_valid(source) else null
	if killer != null and killer != pawn:
		killer.kills += 1
	_kills.insert(0, "%s  ×  %s" % [String(killer.name) if killer != null else "Đấu trường", String(pawn.name)])
	if _kills.size() > 4:
		_kills.resize(4)


func can_reach(pawn: DemoPawn, point: Vector2, radius: float) -> bool:
	return pawn.global_position.distance_squared_to(point) <= radius ** 2 and combat.wall_hit(pawn.global_position, point, WORLD_MASK).is_empty()


func nearby_flag(pawn: DemoPawn) -> DemoFlag:
	if carried_flag(pawn) != null or pawn.flag_cooldown > 0.0:
		return null
	var best: DemoFlag
	for flag in flags:
		if flag.state == DemoFlag.State.DROPPED or (flag.state == DemoFlag.State.AT_BASE and flag.team != pawn.team_id):
			if can_reach(pawn, flag.global_position, FLAG_REACH):
				if best == null or pawn.global_position.distance_to(flag.global_position) < pawn.global_position.distance_to(best.global_position):
					best = flag
	return best


func nearby_drop(pawn: DemoPawn, include_blocked := false) -> ItemDrop:
	var found: ItemDrop
	var nearest := ItemDrop.PICKUP_DISTANCE ** 2
	for node in get_tree().get_nodes_in_group(ItemDrop.GROUP):
		var drop := node as ItemDrop
		var distance := pawn.global_position.distance_squared_to(drop.global_position)
		if distance < nearest and not drop.is_queued_for_deletion() and (include_blocked or pawn.can_take(drop.definition)):
			if can_reach(pawn, drop.global_position, ItemDrop.PICKUP_DISTANCE):
				nearest = distance
				found = drop
	return found


func closest_gun_drop(pawn: DemoPawn) -> ItemDrop:
	var found: ItemDrop
	var nearest := INF
	for node in get_tree().get_nodes_in_group(ItemDrop.GROUP):
		var drop := node as ItemDrop
		if not drop.definition is GunDefinition or drop.is_queued_for_deletion():
			continue
		if drop.gun != null and drop.gun.magazine_ammo + drop.gun.reserve_ammo == 0:
			continue
		var distance := pawn.global_position.distance_squared_to(drop.global_position)
		if distance < nearest:
			nearest = distance
			found = drop
	return found


func drop_carried_flag(pawn: DemoPawn, forced := false) -> void:
	var flag := carried_flag(pawn)
	if flag == null or (not forced and pawn.flag_cooldown > 0.0):
		return
	var point: Vector2 = pawn.global_position if navigation.point_is_clear(pawn.global_position) else _last_ground[pawn.team_id]
	flag.set_dropped(point)
	pawn.flag_cooldown = 2.0
	_reset_capture(pawn.team_id)


func carried_flag(pawn: DemoPawn) -> DemoFlag:
	for flag in flags:
		if flag.carrier == pawn:
			return flag
	return null



func place_player_drop(point: Vector2, item: ItemDefinition, count: int, gun: Gun) -> void:
	ItemDrop.spawn(world_drops, drop_position(point), item, count, gun, ItemDrop.PLAYER_DROP_LIFETIME)


func drop_position(center: Vector2) -> Vector2:
	var phase := randf_range(0, TAU)
	for index in 10:
		var offset := Vector2.from_angle(phase + index * TAU / 10.0) * randf_range(30, 112)
		var candidate := center + offset
		if navigation.point_is_clear(candidate) and combat.wall_hit(center, candidate, WORLD_MASK).is_empty():
			return candidate
	return center


func capture_center(team: int) -> Vector2:
	return _objectives[team].get_node("CaptureZone").global_position


func inside_capture(pawn: DemoPawn) -> bool:
	var zone: Area2D = _objectives[pawn.team_id].get_node("CaptureZone")
	return pawn.global_position.distance_squared_to(zone.global_position) <= area_radius(zone) ** 2


func _team_area_at(point: Vector2) -> int:
	for team in 2:
		var collider: CollisionShape2D = _objectives[team].get_node("TeamArea/Collider")
		var size := (collider.shape as RectangleShape2D).size
		if Rect2(-size / 2.0, size).has_point(collider.to_local(point)):
			return team
	return -1


func _refresh_player_targets() -> void:
	# A freed Object can compare equal to null while still failing a typed argument check.
	if not is_instance_valid(player_drop_target):
		player_drop_target = null
	var drop := nearby_drop(player)
	if drop == null:
		drop = nearby_drop(player, true)
	if drop != player_drop_target:
		if is_instance_valid(player_drop_target):
			player_drop_target.highlighted = false
		player_drop_target = drop
		if drop != null:
			drop.highlighted = true
	player_flag_target = nearby_flag(player)


func _reset_capture(team: int) -> void:
	capture_time[team] = 0.0
	_position_before_capture[team] = Vector2.INF


func _update_center_phase() -> void:
	var high := maxi(scores[0], scores[1])
	var low := mini(scores[0], scores[1])
	var elapsed := match_seconds - time_left
	if low >= 3 or high >= 4 or elapsed >= 480.0:
		center_phase = 3
	elif low >= 2 or high >= 3 or elapsed >= 300.0:
		center_phase = 2
	elif low >= 1 or high >= 2 or elapsed >= 120.0:
		center_phase = 1


func _finish_round() -> void:
	state = State.RESULTS
	winner = -1 if scores[0] == scores[1] else (0 if scores[0] > scores[1] else 1)
	_reset_capture(0)
	_reset_capture(1)
	for pawn in combat.pawns:
		pawn.cancel_cast()
		pawn.velocity = Vector2.ZERO
		pawn.set_controls_enabled(false)
	combat.process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().paused = true


static func area_radius(area: Area2D) -> float:
	var collider: CollisionShape2D = area.get_node("Collider")
	return (collider.shape as CircleShape2D).radius * collider.global_scale.x
