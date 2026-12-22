class_name DemoBot
extends RefCounted

var direction := Vector2.ZERO
var aim := Vector2.ZERO
var interact := false
var fire := false
var reload := false
var target_drop: ItemDrop

var _route := PackedVector2Array()
var _route_index := 0
var _think_in := 0.0
var _destination := Vector2.INF
var _life_serial := -1
var _reaction := 0.0
var _progress_point := Vector2.INF
var _plan_retry := 0.0


func update(delta: float, match_state: DemoMatch, pawn: DemoPawn, enemy: DemoPawn) -> void:
	direction = Vector2.ZERO
	interact = false
	fire = false
	reload = false
	target_drop = null
	var point := pawn.global_position
	var gun := pawn.equipped_gun
	if gun == null or gun.magazine_ammo + gun.reserve_ammo == 0:
		for slot in pawn.GUN_SLOT_COUNT:
			var stored := pawn.get_gun_in_slot(slot)
			if stored != null and stored.magazine_ammo + stored.reserve_ammo > 0:
				pawn.equip(slot)
				gun = stored
				break
	var charge: ChargeShotDefinition = gun.definition.charge_shot if gun != null else null
	var projectile_speed := 1.0 if gun == null else gun.definition.projectile_speed
	var gun_range := 0.0 if gun == null else gun.definition.projectile_range * 0.85
	if charge != null:
		projectile_speed = charge.orb_speed
		gun_range = charge.orb_speed * charge.orb_lifetime
	# Acquire a visible opponent, irrespective of which pawn has local input.
	var distance := minf(gun_range, 1600.0)
	var seeing_enemy := false
	for candidate in match_state.combat.pawns:
		if not candidate.alive or candidate.team_id == pawn.team_id:
			continue
		var d := point.distance_to(candidate.global_position)
		if d < distance and match_state.combat.can_see(pawn, candidate):
			enemy = candidate
			seeing_enemy = true
			distance = d
	_reaction = _reaction + delta if seeing_enemy else 0.0
	if gun != null:
		reload = gun.reserve_ammo > 0 and (gun.magazine_ammo <= 0 or (not seeing_enemy and gun.magazine_ammo * 2 < gun.definition.magazine_size))

	var carried := match_state.carried_flag(pawn)
	var own := match_state.flags[pawn.team_id]
	var opposing := match_state.flags[1 - pawn.team_id]
	var destination: Vector2
	if carried == opposing:
		destination = match_state.capture_center(pawn.team_id)
		interact = match_state.inside_capture(pawn)
	elif carried == own:
		destination = own.base_point
	elif own.state == DemoFlag.State.DROPPED:
		destination = own.global_position
		interact = point.distance_to(destination) < match_state.FLAG_REACH
	elif own.state == DemoFlag.State.CARRIED:
		destination = own.global_position
	elif is_instance_valid(match_state.boss) and match_state.hunters.has(pawn):
		destination = match_state.boss.global_position
		var boss_distance := point.distance_to(destination)
		if not seeing_enemy and gun != null and gun.magazine_ammo + gun.reserve_ammo > 0 and boss_distance < minf(1350, gun_range):
			if match_state.combat.wall_hit(point, destination).is_empty() and match_state.combat.smoke_visible(point, destination):
				aim = destination
				fire = true
				reload = gun.magazine_ammo == 0
				return
	elif opposing.state != DemoFlag.State.CARRIED:
		destination = opposing.global_position
		interact = point.distance_to(destination) < match_state.FLAG_REACH
	else:
		destination = own.base_point

	if carried == null and (gun == null or gun.magazine_ammo + gun.reserve_ammo == 0):
		target_drop = match_state.closest_gun_drop(pawn)
		if target_drop != null:
			destination = target_drop.global_position
			interact = match_state.can_reach(pawn, destination, ItemDrop.PICKUP_DISTANCE)

	if seeing_enemy:
		aim = enemy.global_position
		if gun.definition.beam == null:
			aim += enemy.velocity * distance / projectile_speed * 0.45
		fire = _reaction >= 0.28
		if carried == null and not interact and gun.magazine_ammo > 0:
			return

	if interact:
		if not seeing_enemy:
			aim = destination
		return

	_think_in -= delta
	var blocked := false
	if _think_in <= 0.0:
		blocked = point.distance_squared_to(_progress_point) < 25.0 ** 2
		_progress_point = point
		_think_in = 1.2
	_plan_retry = maxf(0.0, _plan_retry - delta)
	var target_changed := destination.distance_squared_to(_destination) > 180.0 ** 2
	if _life_serial != pawn.life_serial or target_changed or (blocked and _plan_retry <= 0.0):
		_life_serial = pawn.life_serial
		_destination = destination
		_route = match_state.navigation.destination_path(point, _destination)
		_route_index = 0
		_plan_retry = 0.7
	while _route_index < _route.size() and point.distance_squared_to(_route[_route_index]) < 8.0 ** 2:
		_route_index += 1
	if _route_index < _route.size():
		var waypoint := _route[_route_index]
		direction = point.direction_to(waypoint)
		if not seeing_enemy:
			aim = waypoint
