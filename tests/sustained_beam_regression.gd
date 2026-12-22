extends SceneTree

const CYAN := preload("res://game/weapons/pistols/pistol_cyan_beam_t3.tres")
const RIBBON := preload("res://game/weapons/pistols/pistol_cyan_beam_t5.tres")
const VIOLET := preload("res://game/weapons/pistols/pistol_violet_charge_t4.tres")
const RAPID := preload("res://game/weapons/pistols/pistol_rapid_t2.tres")
const STANDARD := preload("res://game/weapons/pistols/pistol_standard.tres")
const PAWN := preload("res://game/player/demo_pawn.tscn")
const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const AIM := Vector2(3000, 300)

var _failures := 0


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	_check(CYAN.tier == 3 and CYAN.drop_rank == 3, "Red pistol has Gun Tier 3 and Drop Rank 3")
	_check(RIBBON.tier == 5 and RIBBON.drop_rank == 5, "Orange pistol has Gun Tier 5 and red Drop Rank 5")
	await _test_beam(CYAN)
	await _test_beam(RIBBON)
	await _test_aim_and_cancel()
	await _test_other_guns()
	await _test_drops()
	print("Sustained beam regression failures: %d" % _failures)
	quit(0 if _failures == 0 else 1)


func _test_beam(definition: GunDefinition) -> void:
	var style := definition.beam as SustainedBeamDefinition
	var world := _world()
	var shooter := _pawn(world, Vector2(200, 300), definition, 0)
	var enemy := _pawn(world, Vector2(1090, 300), STANDARD, 1)
	# Keep the first target alive for a full DPS sample even after weapon tuning.
	enemy.max_health = maxf(enemy.max_health, style.damage_per_second * 2.0)
	enemy.health = enemy.max_health
	var rear := _pawn(world, Vector2(1430, 300), STANDARD, 1)
	await physics_frame
	var gun := shooter.equipped_gun
	_check(gun.magazine_ammo == 100 and gun.reserve_ammo == 1000, "Starts with 100 in the magazine and 1,000 reserve")
	shooter.attack(AIM, true, true, null)
	await _frames(10)
	_check(is_equal_approx(shooter.get_effective_move_speed(), shooter.move_speed * definition.charge_move_speed_percent / 100.0), "Charging reduces actual player speed")
	shooter.attack(AIM, false, false, null)
	await _frames(2)
	_check(gun._sustained_beam == null and gun.magazine_ammo == 100 and enemy.health == enemy.max_health, "Early release cancels without spending ammo or dealing damage")
	_check(is_equal_approx(gun.movement_multiplier(), 1.0), "Cancelling restores speed")

	shooter.spawn_protection = 5.0
	shooter.attack(AIM, true, true, null)
	var beam := gun._sustained_beam
	await _frames(roundi(style.charge_duration * Engine.physics_ticks_per_second) - 1)
	_check(not beam.is_firing and gun.magazine_ammo == 100 and shooter.spawn_protection > 0.0, "The charge windup is harmless")
	await _frames(3)
	_check(beam.is_firing and shooter.spawn_protection == 0.0, "The beam fires automatically after charging and clears spawn protection")
	_check(beam.global_position.is_equal_approx(gun.muzzle.global_position), "The beam starts at the equipped gun's muzzle")
	_check(beam._length > 0.0 and beam._length < 200.0 and enemy.health == enemy.max_health, "The beam travels from the muzzle instead of hitting instantly")
	_check(is_equal_approx(shooter.get_effective_move_speed(), shooter.move_speed * definition.held_fire_move_speed_percent / 100.0), "Sustained fire applies the weapon-specific speed")

	while not beam._has_contact and beam.is_firing:
		await physics_frame
	var enemy_contact := beam.to_global(beam._contact)
	_check(enemy_contact.x < enemy.global_position.x and is_equal_approx(enemy_contact.y, gun.muzzle.global_position.y), "First enemy clips the beam to its collision shape")
	var hp := enemy.health
	await _frames(Engine.physics_ticks_per_second)
	_check(is_equal_approx(hp - enemy.health, style.damage_per_second) and rear.health == rear.max_health, "One second of uninterrupted contact applies the exact configured DPS to the first enemy")

	var wall := StaticBody2D.new()
	wall.position = Vector2(620, 300)
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(20, 200)
	collider.shape = shape
	wall.add_child(collider)
	world.add_child(wall)
	await _frames(3)
	_check(beam._has_contact and is_equal_approx(beam.to_global(beam._contact).x, 610.0), "The beam stops at the wall")
	hp = enemy.health
	await _frames(Engine.physics_ticks_per_second)
	_check(enemy.health == hp and rear.health == rear.max_health, "Cover protects the players behind it")
	await _frames(2 * Engine.physics_ticks_per_second)
	_check(gun.magazine_ammo == 0 and gun.reserve_ammo == 1000 and gun._sustained_beam == null, "Empty magazine stops the beam after consuming 100 in about four seconds")
	_check(is_equal_approx(gun.movement_multiplier(), 1.0), "An empty magazine restores movement speed")
	gun.start_reload()
	_check(gun.is_reloading() and gun.magazine_ammo == 0, "Manual reload starts the timer")
	await _frames(ceili(gun.definition.reload_duration * Engine.physics_ticks_per_second) + 4)
	_check(not gun.is_reloading() and gun.magazine_ammo == 100 and gun.reserve_ammo == 900, "Reload puts 100 rounds back in the magazine from reserve")
	world.queue_free()
	await physics_frame


func _test_aim_and_cancel() -> void:
	var world := _world()
	var shooter := _pawn(world, Vector2(200, 300), RIBBON, 0)
	await physics_frame
	var gun := shooter.equipped_gun
	var style := RIBBON.beam as SustainedBeamDefinition
	shooter.attack(AIM, true, true, null)
	await _frames(ceili((style.charge_duration + RIBBON.projectile_range / style.extension_speed) * Engine.physics_ticks_per_second) + 6)
	var beam := gun._sustained_beam
	_check(is_equal_approx(beam._length, RIBBON.projectile_range) and not beam._has_contact, "Open beam reaches the range limit without a contact effect")
	var fixed_step := 1.0 / Engine.physics_ticks_per_second
	var prior_angle := shooter.visual.rotation
	var changed_aim := Vector2(200, 600)
	shooter.aim_at(changed_aim, fixed_step)
	_check(is_equal_approx(absf(angle_difference(prior_angle, shooter.visual.rotation)), deg_to_rad(style.turn_speed) * fixed_step), "The beam turns at its configured speed on the very first tick")
	shooter.aim_at(AIM, fixed_step)
	_check(is_zero_approx(angle_difference(prior_angle, shooter.visual.rotation)), "Reverse immediately without chasing old input")
	shooter.attack(changed_aim, false, false, null)
	_check(gun._sustained_beam == null and is_equal_approx(gun.movement_multiplier(), 1.0), "Releasing during fire immediately restores movement speed")
	var previous_ammo := gun.magazine_ammo
	shooter.attack(AIM, true, true, null)
	gun.start_reload()
	await _frames(4)
	_check(gun._sustained_beam == null and gun.magazine_ammo == previous_ammo, "Reload interrupts an in-progress charge")
	gun.holster()
	gun.show()
	shooter.attack(AIM, true, true, null)
	shooter.equip(2)
	_check(gun._sustained_beam == null and shooter.equipped_gun == null, "Switching slots cancels the beam")
	world.queue_free()
	await physics_frame


func _test_other_guns() -> void:
	var world := _world()
	var violet := _pawn(world, Vector2(200, 300), VIOLET, 0)
	var rapid := _pawn(world, Vector2(200, 600), RAPID, 0)
	var standard := _pawn(world, Vector2(200, 900), STANDARD, 0)
	await physics_frame
	violet.attack(AIM, true, true, null)
	rapid.attack(AIM, true, true, null)
	standard.attack(AIM, true, true, null)
	_check(is_equal_approx(violet.equipped_gun.movement_multiplier(), VIOLET.charge_move_speed_percent / 100.0), "Charge speed applies to the existing nonautomatic orb pistol")
	_check(is_equal_approx(rapid.equipped_gun.movement_multiplier(), RAPID.held_fire_move_speed_percent / 100.0), "Held fire speed applies to the existing automatic pistol")
	_check(is_equal_approx(standard.equipped_gun.movement_multiplier(), 1.0), "A semiautomatic pistol retains movement speed while pressed")
	rapid.attack(AIM, false, false, null)
	_check(is_equal_approx(rapid.equipped_gun.movement_multiplier(), 1.0), "Releasing conventional automatic fire restores speed")
	world.queue_free()
	await physics_frame


func _test_drops() -> void:
	var demo := MAIN.instantiate() as DemoMatch
	demo.loot_mode = DemoMatch.LootMode.FIXED
	demo.countdown_seconds = 0.0
	root.add_child(demo)
	await _frames(3)
	var markers := {
		"BlueCyanBeamPistol": CYAN, "RedCyanBeamPistol": CYAN,
		"BlueRibbonBeamPistol": RIBBON, "RedRibbonBeamPistol": RIBBON,
	}
	for name: String in markers:
		var marker := demo.loot.get_node(name) as ItemDropLocation
		_check(marker.current_drop != null and marker.item_definition == markers[name], name + " spawns the configured resource")
		_check(demo.navigation.point_is_clear(marker.global_position), name + " is on walkable ground")
	for name in ["BlueCyanBeamPistol", "BlueRibbonBeamPistol"]:
		var marker := demo.loot.get_node(name) as ItemDropLocation
		demo.player.global_position = marker.global_position + Vector2(0, 64)
		Input.action_press(&"interact")
		await _frames(2)
		Input.action_release(&"interact")
		await physics_frame
		_check(marker.current_drop == null, name + " can be collected with the normal pickup controls")


func _world() -> Node2D:
	var world := Node2D.new()
	root.add_child(world)
	return world


func _pawn(world: Node2D, point: Vector2, definition: GunDefinition, team: int) -> DemoPawn:
	var pawn := PAWN.instantiate() as DemoPawn
	pawn.team_id = team
	pawn.scale = Vector2(4, 4)
	world.add_child(pawn)
	pawn.spawn_at(point, definition, 0.0)
	pawn.aim_at(Vector2(AIM.x, point.y))
	return pawn


func _frames(count: int) -> void:
	for index in count:
		await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)
