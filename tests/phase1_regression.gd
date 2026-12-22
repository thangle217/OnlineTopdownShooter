extends SceneTree

const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const Boss := preload("res://game/boss/gorilla.gd")
const FRAG := preload("res://game/weapons/shared/frag_t1.tres")
const CARD := preload("res://game/weapons/shared/explosion_card_t1.tres")
const KNIFE := preload("res://game/weapons/shared/knife_t1.tres")

var fails := 0
var passed := 0
var game: DemoMatch

func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		fails += 1
		print("FAIL ", label)
	else:
		passed += 1


func run() -> void:
	game = MAIN.instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game.start_round()
	await physics_frame
	game.loot_rng.seed = 42
	test_loot()
	test_movement()
	await test_boss()
	game.queue_free()
	await process_frame
	await process_frame
	print("Phase 1 checks ", passed, " failures ", fails)
	quit(int(fails > 0))


func test_loot() -> void:
	var table := game.loot_table
	var approved := {}
	for marker in game.loot.find_children("*", "Marker2D", true, false):
		if marker is ItemDropLocation and marker.item_definition != null:
			approved[marker.item_definition] = true
	check(approved.size() == table.items.size(), "one catalog entry per distinct demo item")
	for item in approved:
		check(table.items.has(item), "catalog includes " + item.resource_path)
	for gun in game.respawn_guns:
		check(approved.has(gun), "respawn weapon is in demo loot")
	check(table.missing_cells().size() == 11, "11 missing strict cells")
	var points := game.get_node("RandomLoot").find_children("*", "Marker2D", true, false)
	check(not points.is_empty() and get_nodes_in_group(ItemDrop.GROUP).size() == points.size(), "one active drop per editable marker")
	var areas := {}
	var drops := {}
	for marker: ItemDropLocation in points:
		check(marker.owner == game, "local to Outpost: " + marker.name)
		areas[marker.loot_area] = true
		drops[marker.current_drop] = true
	check(areas.size() == 3 and not areas.has(ItemDropLocation.Area.FIXED), "all three random areas")
	check(drops.size() == points.size(), "independent drops")
	for location: ItemDropLocation in points:
		var at := location.global_position
		check(location.current_drop != null and location.current_drop.definition.inventory_icon != null, "playtest item")
		for flag in game.flags:
			check(game.navigation.point_is_clear(at) and not game.navigation.destination_path(flag.base_point, at).is_empty(), "inaccessible %s %s" % [location.get_path(), at])
	for rank in range(1, 6):
		check(table.select_item(rank, game.loot_rng).drop_rank == rank, "boss pool")
		check(game.respawn_guns[rank-1].tier == [1,1,2,3,4][rank-1], "respawn tier")
	for center in [true,false]:
		var matrix := table.CENTER if center else table.SIDE
		for phase in matrix.size():
			var counts := [0,0,0,0,0]
			for i in 1000:
				var item := table.roll(center, phase, false, game.loot_rng)
				counts[item.drop_rank - 1] += 1
				check(table.category(item) >= 0, "playtest no placeholders")
			for j in 5:
				check(absf(counts[j] * 0.1 - matrix[phase][j]) < 6, "expected odds %s %d %d" % [center,phase,j])
	var strict_counts := [0,0,0,0]
	for i in 2000:
		var item := table.roll(true,3,true,game.loot_rng)
		var k := table.category(item)
		if k < 0:
			k = table.CATEGORIES.find(item.display_name.get_slice("-",0))
		check(k >= 0 and item.drop_rank >= 4, "strict category and rank")
		strict_counts[k] += 1
	for i in 4:
		check(absf(strict_counts[i] * 0.05 - table.WEIGHTS[i]) < 5, "strict weights")
	var marker := points[0] as ItemDropLocation
	var other := points[1] as ItemDropLocation
	var old := marker.current_drop
	game.phases[0] = 4
	marker._physics_process(59.0)
	check(old == marker.current_drop, "phase does not replace early")
	marker._physics_process(1.1)
	check(old.is_queued_for_deletion() and marker.current_drop.definition.drop_rank > 1, "reroll from new phase")
	marker.current_drop.consume(1)
	check(marker.current_drop == null and marker._remaining >= 10 and marker._remaining <= 25 and other.current_drop != null, "independent cooldown")
	marker._physics_process(26.0)
	check(marker.current_drop != null, "respawn on cooldown")
	game.phases[0] = 0


func test_movement() -> void:
	var pawn := game.player
	pawn.attack(Vector2.ZERO, true, false, game.combat)
	check(is_equal_approx(pawn.action_speed_scale(),0.9), "semi shot")
	pawn.equip(4)
	check(is_equal_approx(pawn.action_speed_scale(),0.9), "survives switch")
	pawn.tick(0.31,game.combat)
	check(pawn.action_speed_scale() == 1.0, "slow expires")
	pawn.grenades.add(FRAG,1)
	pawn.attack(Vector2.ZERO,true,true,game.combat)
	pawn.tick(1.6,game.combat)
	check(is_equal_approx(pawn.action_speed_scale(),0.8) and pawn.held_item.position.is_equal_approx(Vector2(-12,7)), "right-side prime")
	pawn.equip(3)
	pawn.cards.add(CARD,1)
	pawn.attack(pawn.global_position,true,false,game.combat)
	check(is_equal_approx(pawn.action_speed_scale(),0.85), "casting speed")
	pawn.equip(0)
	check(pawn.action_speed_scale() == 1.0, "cancel restored speed")


func test_boss() -> void:
	var pawn := game.player
	game.time_left = 301
	game._update_center_phase()
	game._tick_boss(1.0)
	check(game.boss == null, "no early boss")
	game.time_left = 300
	game._update_center_phase()
	game._tick_boss(0.1)
	var boss := game.boss as Boss
	check(boss != null and boss.health == 1500 and game.hunters.size() == 4 and game.hunters.filter(func(b): return b.team_id == 0).size() == 2, "two hunters per team")
	if boss == null: return
	boss.set_physics_process(false)
	pawn.global_position = boss.home + Vector2(0, 560)
	pawn.base_team = -1
	await physics_frame
	boss._physics_process(0.1)
	check(boss.target == pawn and boss.state == Boss.State.TRACK, "aggro and track")
	boss._fire()
	for i in 20: await physics_frame
	check(pawn.health < pawn.max_health, "live projectile hit")
	var hit := HitDamage.origin(pawn,&"gun")
	boss.take_damage(hit,600,boss.global_position)
	boss._prepare()
	check(boss.state == Boss.State.SWEEP, "mixed phase at 60%")
	game.combat.cast_explosion(pawn, CARD, boss.global_position)
	check(boss.health == 900-CARD.damage, "spell affects boss")
	var collider := boss.get_node("Collider") as CollisionShape2D
	var reach := KNIFE.reach + (collider.shape as CircleShape2D).radius * collider.global_scale.x
	pawn.global_position = boss.global_position + Vector2.DOWN * (reach + 1.0)
	check(not game.combat.stab(pawn, KNIFE, Vector2.UP), "melee beyond boss collider misses")
	pawn.global_position = boss.global_position + Vector2.DOWN * (reach - 1.0)
	check(game.combat.stab(pawn, KNIFE, Vector2.UP), "melee affects boss")
	boss.position += Vector2(0,boss.leash+10)
	var before := boss.health
	boss._physics_process(0.10)
	check(boss.target == null and boss.state == Boss.State.RETURNING and boss.health > before, "reset and heal")
	boss.take_damage(hit,2000,boss.global_position)
	check(game.boss == null and game.boss_remaining == 120.0 and game.combat.boss == null, "can die during return")
	var rewards := []
	for node in game.world_drops.get_children():
		if node.has_meta(&"boss_reward"):
			rewards.append(node.definition.drop_rank)
	check(rewards == [4,5], "exact rewards")
	game.center_phase = 0 # Same conditions as a boss spawned early via the I menu.
	game._tick_boss(119.0)
	check(game.boss == null, "not yet")
	game._tick_boss(1.0)
	check(game.boss != null and game.boss != boss, "one new boss")
