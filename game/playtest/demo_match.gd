class_name DemoMatch
extends Node2D

signal match_event(event: Dictionary)

const LootTable := preload("res://game/weapons/pickups/loot_table.gd")
const LootMode := LootTable.Mode
enum State { COUNTDOWN, PLAYING, RESULTS }
const FLAG_REACH := 188.0
const CAPTURE_SECONDS := 5.0
const MAX_SCORE := 5
const WORLD_MASK := 5

@export var countdown_seconds := 10.0
@export var match_seconds := 600.0
@export var respawn_seconds := 10.0
@export var respawn_guns: Array[GunDefinition]
@export var loot_mode: LootTable.Mode = LootMode.PLAYTEST
@export var loot_table: LootTable = preload("res://game/weapons/pickups/outpost_catalog.tres")
var loot_rng := RandomNumberGenerator.new()

@export_group("World Boss")
@export var boss_scene: PackedScene
@export var boss_respawn_seconds := 120.0
@export var boss_drop_seconds := 90.0
@export_range(0, 2, 1) var hunters_per_team := 2
var boss_remaining := 0.0
var hunters: Array[DemoPawn] = []
var dev_freeze_bots := false
var dev_center_phase := -1
var _assign_in := 0.0

@onready var arena: Node2D = $OutpostV4Minimal
@onready var player: DemoPawn = $Player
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
var _drops_changed := false
var bots: Array[DemoPawn] = []
var bot_brains: Array[DemoBot] = []
var capture_time := PackedFloat64Array([0, 0])
var winner := -1
var player_drop_target: ItemDrop
var player_flag_target: DemoFlag
@export_enum("Medium", "Hard", "Insane") var bot_difficulty := 1
var combat_time := 0.0
var wheel_open := false
# Empty for the original single-player scene. The host supplies the two remote seats.
var remote_driver: Callable
var replica := false
signal rematch_requested
signal stack_chosen(index: int)

var _objectives: Array[Node2D] = []
var _team_areas: Array[CollisionShape2D] = []
var _capture_zones: Array[Area2D] = []
var _initialized := false
var _bot_fire_in: Array[float] = []
var _capture_pawns: Array[DemoPawn] = [null, null]
var _position_before_capture := [Vector2.INF, Vector2.INF]
var _last_ground: Dictionary[DemoPawn, Vector2] = {}
var boss: Node2D
var _event_number := 0
var _last_scorer: DemoPawn
var _capture_chain := 0
var _pawn_ready := false
var _pending_drop := Vector2i(-1, 0)
var _pending_drop_slot := -1


var blood_limits := Vector2(0, 1)


var scroll_queue: Array[int] = []
var human_slots := {0:true}
var local_callsign := ""
var _tags := {}
var _names := RandomNumberGenerator.new()

func fresh_tag() -> String:
	const FIRST := ["Quiet","Mint","Frost","Swift","Night","Nova","Jet","Amber","Neon","Iron","Solar","Blue","Rapid","Steel","Echo","Tiny"]
	const LAST := ["Hawk","Lynx","Wolf","Orca","Pine","Rune","Fang","Star","Ash","Byte","Fox","Ray","Rain","Rush","Atlas","Drift"]
	var tag := ""
	while tag == "" or _tags.has(tag):
		tag = FIRST[_names.randi_range(0,FIRST.size()-1)] + LAST[_names.randi_range(0,LAST.size()-1)] + str(_names.randi_range(1,99))
	_tags[tag] = true
	return tag


func difficulty_for(pawn: DemoPawn) -> int:
	if OS.is_debug_build() and not remote_driver.is_valid() and not OS.has_feature("web"):
		return bot_difficulty
	for i in combat.pawns.size():
		if not human_slots.has(i) and combat.pawns[i].team_id == pawn.team_id:
			return int(combat.pawns[i] == pawn)
	return 0


func result_rows() -> Array:
	var rows := []
	for unit in combat.pawns:
		rows.append({"name":unit.callsign,"team":unit.team_id,"kills":unit.kills,"deaths":unit.deaths,"self":unit == player})
	return rows


func _ready() -> void:
	_names.randomize()
	if not replica:
		world_drops.child_entered_tree.connect(_on_drop_added)
	blood_limits = BloodOoze.damage_range(loot_table.items)
	time_left = match_seconds
	countdown = countdown_seconds
	player.callsign = ArenaText.t("Bạn")
	combat.pawns.assign([player])
	for child in get_children():
		if child is DemoPawn and child != player:
			child.move_speed = player.move_speed
			child.max_health = player.max_health
			bots.append(child)
			child.callsign = fresh_tag()
			bot_brains.append(DemoBot.new())
			_bot_fire_in.append(0.0)
			combat.pawns.append(child)
	_objectives.assign([arena.get_node("Objectives/Blue"), arena.get_node("Objectives/Red")])
	for team in 2:
		_team_areas.append(_objectives[team].get_node("TeamArea/Collider"))
		_capture_zones.append(_objectives[team].get_node("CaptureZone"))
		var flag := DemoFlag.new()
		flag.team = team
		flag.base_point = _objectives[team].get_node("FlagBase").global_position
		add_child(flag)
		flag.set_base()
		flags.append(flag)
	for pawn in combat.pawns:
		_last_ground[pawn] = pawn.global_position


func _on_drop_added(child: Node) -> void:
	if child is ItemDrop:
		_drops_changed = true


func _physics_process(delta: float) -> void:
	combat_time += delta
	if not _initialized:
		var shape := player.get_node("Collider").shape as CircleShape2D
		var size: Vector2 = arena.get_node("MinimalVisuals").map_size
		navigation.build(arena, size, shape.radius * player.global_scale.x)
		_initialized = true
	if _drops_changed and not replica:
		_drops_changed = false
		preload("res://game/weapons/pickups/drop_spacing.gd").resolve(self)
	if state == State.COUNTDOWN:
		countdown = maxf(0.0, countdown - delta)
		if countdown <= 0.0:
			start_round()
		return
	if state != State.PLAYING:
		return

	var tick_length := minf(delta, time_left)
	var camera := $Player/PreviewCamera
	if not remote_driver.is_valid():
		player.view_aspect = get_viewport_rect().size.aspect()
	for actor in combat.pawns:
		actor.view_rect = camera.simulated_view(actor, combat.smoke_depth(actor.global_position), tick_length)
	if remote_driver.is_valid():
		remote_driver.call(player, 0, tick_length)
	else:
		_tick_player(tick_length)
	for index in bots.size():
		if remote_driver.is_valid():
			remote_driver.call(bots[index], index+1, tick_length)
		else:
			_tick_bot(index, tick_length)
	for flag in flags:
		flag.sync_position()
		if flag.carrier != null and flag.carrier.team_id == flag.team:
			var return_radius := area_radius(_objectives[flag.team].get_node("FlagBase")) + 48.0
			if flag.global_position.distance_to(flag.base_point) <= return_radius:
				_report(&"return", flag.carrier)
				flag.set_base()
	camera.update_smoke(combat.smoke_depth(player.global_position), tick_length, not player.alive)
	for pawn in combat.pawns:
		pawn.update_visibility(player, combat)
		if _capture_pawns[pawn.team_id] == pawn and capture_time[pawn.team_id] >= CAPTURE_SECONDS - 0.000001 and pawn.alive and inside_capture(pawn):
			var flag := carried_flag(pawn)
			if flag != null and flag.team != pawn.team_id:
				scores[pawn.team_id] += 1
				pawn.captures += 1
				_capture_chain = _capture_chain + 1 if pawn == _last_scorer else 1
				_last_scorer = pawn
				_report(&"score", pawn, {"streak": _capture_chain})
				var previous := phases[flag.team]
				phases[flag.team] = maxi(previous, mini(4, scores[pawn.team_id]))
				if phases[flag.team] > previous:
					_report(&"loot", null, {"team": flag.team, "tier": phases[flag.team] + 1})
				flag.set_base()
				_reset_capture(pawn.team_id)
	var before := time_left
	time_left = maxf(0.0, time_left - delta)
	for threshold in [300, 60, 30, 10]:
		if before > threshold and time_left <= threshold:
			_report(&"time", null, {"seconds": threshold})
	if scores[0] >= MAX_SCORE or scores[1] >= MAX_SCORE or time_left <= 0.0001:
		_finish_round()
	else:
		_update_center_phase()
		_tick_boss(tick_length)


func start_round() -> void:
	if state != State.COUNTDOWN:
		return
	state = State.PLAYING
	for pawn in combat.pawns:
		_spawn(pawn, 0.0)
	_pawn_ready = true
	var fixed := loot_mode == LootMode.FIXED
	var points := loot if fixed else $RandomLoot
	if loot_mode == LootMode.STRICT:
		var missing := loot_table.missing_cells()
		if not missing.is_empty():
			print("Strict loot placeholders: ", ", ".join(missing))
	for marker in points.find_children("*", "Marker2D", true, false):
		if marker is ItemDropLocation:
			marker.child_entered_tree.connect(_on_drop_added)
			marker.start(Callable() if fixed else _roll_item)


func _roll_item(area: int) -> ItemDefinition:
	var center := area == ItemDropLocation.Area.CENTER
	var phase := center_phase if center else phases[int(area == ItemDropLocation.Area.RED)]
	return loot_table.roll(center, phase, loot_mode == LootMode.STRICT, loot_rng)


func equipment_input() -> Vector2i:
	const SLOTS = preload("res://game/ui/bindings.gd").SLOTS
	var slot := -1
	for i in SLOTS.size():
		if Input.is_action_just_pressed(SLOTS[i]):
			slot = i
	if wheel_open and $HUD/ItemWheel._grabbed >= 0 and (slot < 0 or slot == player.equipped_slot):
		return Vector2i(-1, 0)
	if wheel_open or slot >= 0:
		scroll_queue.clear()
	elif not scroll_queue.is_empty():
		slot = scroll_queue.pop_front()
	return Vector2i(slot, int(Input.is_action_just_pressed(&"reload")))


func _tick_player(delta: float) -> void:
	if not _tick_life(player, delta):
		return
	var enabled := player._controls_enabled
	var move := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down") if enabled else Vector2.ZERO
	var aim := get_global_mouse_position()
	if enabled:
		var equipment := equipment_input()
		player.handle_equipment_input(equipment.x, equipment.y == 1)
		if Input.is_action_just_pressed(&"swap_guns"): player.swap_guns()
		if Input.is_action_just_pressed(&"previous_item"): player.equip_previous()
		if Input.is_action_just_pressed(&"claim_reward"):
			claim_reward()
		if Input.is_action_just_pressed(&"drop_flag"):
			drop_carried_flag(player)
	if _pending_drop.x >= 0:
		if enabled and player.equipped_slot == _pending_drop_slot:
			player.drop_stack(_pending_drop.x, _pending_drop.y == 1, self)
		_pending_drop.x = -1
	_refresh_player_targets()
	_tick_pawn(player, move, aim, enabled and Input.is_action_pressed(&"interact"), enabled and Input.is_action_just_pressed(&"interact"), player_drop_target, delta)
	var held := Input.is_action_pressed(&"fire")
	if not held:
		player._fire_blocked_until_release = false
	if enabled and not wheel_open and not player._fire_blocked_until_release:
		player.attack(aim, Input.is_action_just_pressed(&"fire"), held, combat)



func request_stack_drop(index: int, single: bool) -> void:
	_pending_drop = Vector2i(index, int(single))
	_pending_drop_slot = player.equipped_slot


func allowed_followup(pawn: DemoPawn) -> bool:
	var index := bots.find(pawn)
	if index < 0 or (index == 0 and remote_driver.is_valid()):
		return true
	return state == State.PLAYING and not dev_freeze_bots and bot_brains[index].valid_attack(self, pawn)


func _tick_bot(index: int, delta: float) -> void:
	var bot := bots[index] if index < bots.size() else player
	if not _tick_life(bot, delta):
		return
	if OS.is_debug_build() and dev_freeze_bots:
		bot.velocity = Vector2.ZERO
		if bot.equipped_gun != null:
			bot.equipped_gun.cancel_trigger()
			bot.equipped_gun._cancel_burst()
		_reset_capture(bot.team_id, bot)
		return
	var bot_brain := bot_brains[index]
	bot_brain.update(delta, self, bot, player)
	if not bot_brain.has_shot and bot.equipped_gun != null:
		bot.equipped_gun._cancel_burst()
	# A moving bot still chooses its loot goal in update(). Only perform the
	# second, close-range pickup search when it actually presses interact.
	var target: ItemDrop
	if bot_brain.interact:
		var desired := bot_brain.target_drop
		if is_instance_valid(desired) and not desired.is_queued_for_deletion() and can_reach(bot, desired.global_position, ItemDrop.PICKUP_DISTANCE):
			target = desired
		else:
			target = nearby_drop(bot)
	_tick_pawn(bot, bot_brain.direction, bot_brain.aim, bot_brain.interact, bot_brain.interact, target, delta)
	if bot_brain.has_shot and not bot_brain.valid_attack(self, bot):
		bot_brain.fire = false
		if bot.equipped_gun != null:
			bot.equipped_gun._cancel_burst()
	if bot_brain.reload and bot.equipped_gun != null:
		bot.equipped_gun.start_reload()
	if bot.equipped_slot >= 2:
		bot.attack(bot_brain.aim, bot_brain.fire and bot.primed == null, bot_brain.fire, combat)
		return
	var gun := bot.equipped_gun
	if gun != null and gun.definition.charge_shot != null:
		if bot_brain.fire:
			bot.attack(bot_brain.aim, not gun.is_charging(), not gun.is_charge_ready(), combat)
		else:
			gun.cancel_charge()
		return
	if gun != null and (gun.definition.automatic or gun.definition.beam is SustainedBeamDefinition):
		bot.attack(bot_brain.aim, bot_brain.fire, bot_brain.fire, combat)
		return
	_bot_fire_in[index] -= delta
	if bot_brain.fire and _bot_fire_in[index] <= 0.0:
		bot.attack(bot_brain.aim, true, false, combat)
		_bot_fire_in[index] = 0.19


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
		if _capture_pawns[team] != pawn:
			_reset_capture(team)
			_capture_pawns[team] = pawn
		var point := pawn.global_position
		if capture_time[team] > 0.0 and point.distance_squared_to(_position_before_capture[team]) > 0.25:
			_reset_capture(team)
		else:
			capture_time[team] += delta
			_position_before_capture[team] = point
	else:
		_reset_capture(team, pawn)
		if pressed:
			var nearby := nearby_flag(pawn)
			if nearby != null:
				nearby.give_to(pawn)
				_report(&"recover" if nearby.team == team else &"steal", pawn)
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
		_last_ground[pawn] = pawn.global_position


func _spawn(pawn: DemoPawn, protection: float) -> void:
	var options := _objectives[pawn.team_id].get_node("Spawns").get_children()
	options.shuffle()
	var point: Vector2 = options.front().global_position
	if not _pawn_ready and _spawn_is_clear(pawn, pawn.global_position):
		point = pawn.global_position
	else:
		for marker: Node2D in options:
			if _spawn_is_clear(pawn, marker.global_position):
				point = marker.global_position
				break
	var index := respawn_gun_tier(pawn.team_id)
	pawn.spawn_at(point, respawn_guns[index], protection)
	pawn.base_team = _team_area_at(point)
	_last_ground[pawn] = point


func _spawn_is_clear(pawn: DemoPawn, point: Vector2) -> bool:
	if not navigation.point_is_clear(point):
		return false
	var radius := (pawn.get_node("Collider").shape as CircleShape2D).radius * pawn.global_scale.x
	for other in combat.pawns:
		if other != pawn and other.alive:
			var other_radius := (other.get_node("Collider").shape as CircleShape2D).radius * other.global_scale.x
			if point.distance_to(other.global_position) < radius + other_radius + 6.0:
				return false
	return true


func loot_tier(team: int) -> int:
	return phases[team] + 1


func respawn_gun_tier(team: int) -> int:
	if respawn_guns.is_empty():
		return 0
	var elapsed := maxf(0.0, match_seconds - time_left)
	var time_tier := clampi(int(floorf(elapsed / 120.0)), 0, respawn_guns.size() - 1)
	return mini(maxi(phases[team], time_tier), respawn_guns.size() - 1)


func _report(kind: StringName, actor: DemoPawn = null, extra := {}) -> void:
	_event_number += 1
	var event := {
		"id": _event_number, "kind": kind, "tick": Engine.get_physics_frames(),
		"is_solo_self": local_callsign.is_empty() and not remote_driver.is_valid() and actor == player,
		"actor_slot": combat.pawns.find(actor), "actor": actor.callsign if actor != null else "",
		"team": actor.team_id if actor != null else -1, "local": actor != null and actor == player,
	}
	event.merge(extra, true)
	match_event.emit(event)


func _tick_boss(delta: float) -> void:
	if (center_phase < 2 and boss_remaining <= 0.0 and not is_instance_valid(boss)) or boss_scene == null:
		return
	if not is_instance_valid(boss):
		boss_remaining = maxf(0.0, boss_remaining - delta)
		if boss_remaining > 0.0:
			return
		_spawn_boss()
		if not is_instance_valid(boss):
			return
	_assign_in -= delta
	if _assign_in <= 0.0:
		_assign_in = 1.0
		hunters.clear()
		for team in 2:
			if flags[team].state != DemoFlag.State.AT_BASE:
				continue
			var available: Array[DemoPawn] = []
			for bot in combat.pawns:
				if not human_slots.has(combat.pawns.find(bot)) and bot.team_id == team and bot.alive and carried_flag(bot) == null:
					available.append(bot)
			available.sort_custom(func(a: DemoPawn, b: DemoPawn) -> bool:
				return a.global_position.distance_squared_to(boss.global_position) < b.global_position.distance_squared_to(boss.global_position))
			for i in mini(hunters_per_team, available.size()):
				hunters.append(available[i])


func _spawn_boss() -> void:
	if is_instance_valid(boss) or boss_scene == null:
		return
	var unit := boss_scene.instantiate() as CharacterBody2D
	unit.position = to_local(arena.get_node("Objectives/BossSpawn").global_position)
	for wall in combat.get_children():
		if wall.is_in_group(&"ice_walls") and wall.overlaps_circle(to_global(unit.position), unit.get_node("Collider").shape.radius):
			unit.free()
			boss_remaining = wall.seconds_left() + 0.05
			return
	unit.combat = combat
	add_child(unit)
	combat.boss = unit
	boss_remaining = 0.0
	register_boss(unit)
	_assign_in = 0.0


func register_boss(unit: Node2D) -> void:
	if is_instance_valid(unit) and unit != boss:
		boss = unit
		_report(&"boss_spawn")


func boss_defeated(unit: Node2D, killer: DemoPawn = null) -> void:
	if is_instance_valid(boss) and boss == unit:
		if combat.boss == unit:
			combat.boss = null
			boss_remaining = boss_respawn_seconds
			hunters.clear()
			for rank in [4, 5]:
				var direction := Vector2.LEFT if rank == 4 else Vector2.RIGHT
				var point := unit.global_position + direction * 102.0
				if not navigation.point_is_clear(point) or not combat.wall_hit(unit.global_position, point, WORLD_MASK).is_empty():
					point = drop_position(unit.global_position)
				var reward := loot_table.select_item(rank, loot_rng)
				var drop := ItemDrop.spawn(world_drops, point, reward, 1, null, boss_drop_seconds)
				drop.set_meta(&"boss_reward", true)
		boss = null
		_report(&"boss_down", killer)


func on_pawn_killed(pawn: DemoPawn, source: int, attack := {}) -> void:
	_reset_capture(pawn.team_id, pawn)
	var stopped_carrier := carried_flag(pawn) == flags[1 - pawn.team_id]
	drop_carried_flag(pawn, true)
	var burst := SurfacePixelBurst.new()
	add_child(burst)
	burst.trigger(pawn.global_position, Vector2.ZERO, Vector2.ZERO, Color("#ed3747"), randi_range(20, 28), 1.25, 140.0, 1.0, true)
	pawn.release_loadout(self)
	pawn.deaths += 1
	pawn.respawn_remaining = respawn_seconds
	var killer := instance_from_id(source) as DemoPawn if is_instance_id_valid(source) else null
	pawn.kill_streak = 0
	pawn.reward_charge = 0
	pawn.revealed_for = 0.0
	var incoming: Vector2 = attack.get("incoming", Vector2.ZERO)
	var slide := -incoming.normalized() * 55.0
	if not slide.is_zero_approx():
		var hit := combat.wall_hit(pawn.global_position, pawn.global_position + slide, WORLD_MASK)
		if not hit.is_empty():
			slide *= clampf((pawn.global_position.distance_to(hit.position) - 12.0) / slide.length(), 0.0, 1.0)
	var grave := preload("res://game/playtest/grave_marker.gd").new()
	add_child(grave)
	grave.place(pawn, slide)
	var valid := killer != null and killer.team_id != pawn.team_id
	var streak := 0
	if valid:
		killer.kills += 1
		if killer.alive and attack.get("life", killer.life_serial) == killer.life_serial:
			killer.kill_streak += 1
			killer.reward_charge = mini(5, killer.reward_charge + 1)
			streak = killer.kill_streak
	_report(&"kill", killer, {
		"solo_victim": local_callsign.is_empty() and not remote_driver.is_valid() and pawn == player,
		"victim_slot": combat.pawns.find(pawn), "local_victim": pawn == player, "stopped_carrier": stopped_carrier, "victim": pawn.callsign, "target_team": pawn.team_id, "self": killer == pawn,
		"source_boss": attack.get("kind") == &"minigun",
		"total": killer.kills if valid else 0,
		"item": attack.get("item"), "streak": streak, "local": valid and killer == player,
	})


func claim_reward() -> bool:
	return claim_reward_for(player)


func claim_reward_for(user: DemoPawn) -> bool:
	if state != State.PLAYING or get_tree().paused or wheel_open or not user.alive or not user._controls_enabled or user.reward_charge < 5:
		return false
	var center := user.global_position
	var location := Vector2.INF
	var bounds := Rect2(Vector2.ZERO,arena.get_node("MinimalVisuals").map_size).grow(-ItemDrop.ICON_RADIUS)
	var drops := get_tree().get_nodes_in_group(ItemDrop.GROUP)
	for radius: float in [132.0, 198.0, 252.0]:
		for index in 12:
			var point := center + Vector2.from_angle(index * TAU / 12.0) * radius
			if not bounds.has_point(arena.to_local(point)) or not navigation.point_is_clear(point) or not combat.wall_hit(center, point, WORLD_MASK).is_empty():
				continue
			var free_space := true
			for drop: ItemDrop in drops:
				if is_ancestor_of(drop) and not drop.is_queued_for_deletion() and point.distance_squared_to(drop.resting_point()) < ItemDrop.SPACING ** 2:
					free_space = false
					break
			if free_space:
				location = point
				break
		if location.is_finite():
			break
	if not location.is_finite():
		_report(&"reward_error", user, {"reason": "Cần thêm khoảng trống để nhận đồ"})
		return false
	if loot_table.pool(4).is_empty() or loot_table.pool(5).is_empty():
		_report(&"reward_error", user, {"reason": "Kho thưởng chưa đủ vật phẩm"})
		return false
	var rank := 4 if loot_rng.randf() < 0.6 else 5
	var item := loot_table.select_item(rank, loot_rng)
	user.reward_charge = 0
	var drop := ItemDrop.spawn(world_drops, location, item, 1, null, ItemDrop.STREAK_REWARD_LIFETIME)
	drop.set_meta(&"streak_reward", true)
	var beacon := preload("res://game/weapons/pickups/reward_light.gd").new()
	beacon.tint = ItemDrop.COLORS[rank - 1]
	drop.add_child(beacon)
	_report(&"reward", user, {"tier": rank})
	return true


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


func nearby_drop(pawn: DemoPawn, include_blocked := false, fallback_to_blocked := false) -> ItemDrop:
	var found: ItemDrop
	var fallback: ItemDrop
	var nearest := ItemDrop.PICKUP_DISTANCE ** 2
	var blocked_distance := nearest
	var point := pawn.global_position
	for drop: ItemDrop in get_tree().get_nodes_in_group(ItemDrop.GROUP):
		var distance := point.distance_squared_to(drop.global_position)
		if distance >= nearest or not is_ancestor_of(drop) or drop.is_queued_for_deletion() or LootTable.category(drop.definition) < 0:
			continue
		var eligible := include_blocked or pawn.can_take(drop.definition)
		if not eligible and (not fallback_to_blocked or found != null or distance >= blocked_distance):
			continue
		if not can_reach(pawn, drop.global_position, ItemDrop.PICKUP_DISTANCE):
			continue
		if eligible:
			nearest = distance
			found = drop
		else:
			blocked_distance = distance
			fallback = drop
	return found if found != null else fallback


func closest_gun_drop(pawn: DemoPawn) -> ItemDrop:
	var found: ItemDrop
	var nearest := INF
	for node in get_tree().get_nodes_in_group(ItemDrop.GROUP):
		var drop := node as ItemDrop
		if not is_ancestor_of(drop):
			continue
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
	var point: Vector2 = pawn.global_position if navigation.point_is_clear(pawn.global_position) else _last_ground[pawn]
	flag.set_dropped(point)
	_report(&"drop", pawn, {"flag_team": flag.team})
	pawn.flag_cooldown = 2.0
	_reset_capture(pawn.team_id, pawn)


func carried_flag(pawn: DemoPawn) -> DemoFlag:
	for flag in flags:
		if flag.carrier == pawn:
			return flag
	return null



func place_player_drop(point: Vector2, item: ItemDefinition, count: int, gun: Gun) -> void:
	if gun != null and gun.magazine_ammo <= 0 and gun.reserve_ammo <= 0:
		gun.holster()
		gun.queue_free()
		return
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
	return _capture_zones[team].global_position


func inside_capture(pawn: DemoPawn) -> bool:
	var zone := _capture_zones[pawn.team_id]
	return pawn.global_position.distance_squared_to(zone.global_position) <= area_radius(zone) ** 2


func _team_area_at(point: Vector2) -> int:
	for team in 2:
		var collider := _team_areas[team]
		var size := (collider.shape as RectangleShape2D).size
		if Rect2(-size / 2.0, size).has_point(collider.to_local(point)):
			return team
	return -1


func _refresh_player_targets() -> void:
	# A freed Object can compare equal to null while still failing a typed argument check.
	if not is_instance_valid(player_drop_target):
		player_drop_target = null
	var drop := nearby_drop(player, false, true)
	if drop != player_drop_target:
		if is_instance_valid(player_drop_target):
			player_drop_target.highlighted = false
		player_drop_target = drop
		if drop != null:
			drop.highlighted = true
	player_flag_target = nearby_flag(player)


func _reset_capture(team: int, pawn: DemoPawn = null) -> void:
	if pawn != null and _capture_pawns[team] != pawn:
		return
	_capture_pawns[team] = null
	capture_time[team] = 0.0
	_position_before_capture[team] = Vector2.INF


func _update_center_phase() -> void:
	if OS.is_debug_build() and dev_center_phase >= 0:
		center_phase = dev_center_phase
		return
	center_phase = 0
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
	if not remote_driver.is_valid():
		get_tree().paused = true


static func area_radius(area: Area2D) -> float:
	var collider: CollisionShape2D = area.get_node("Collider")
	return (collider.shape as CircleShape2D).radius * collider.global_scale.x
