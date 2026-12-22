extends SceneTree

const MATCH := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const BLAST := preload("res://game/weapons/shared/explosion_card_t1.tres")
const ICE := preload("res://game/weapons/shared/ice_wall_card_t2.tres")
const HEAL := preload("res://game/weapons/shared/heal_card_t1.tres")
var failures := 0
var checks := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", label)


func run() -> void:
	var game := MATCH.instantiate() as DemoMatch
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game.start_round()
	var combat := game.combat
	var pawn := game.player
	var enemy := game.bots[0]
	var ally := game.bots[1]
	enemy.team_id = 1
	ally.team_id = 0
	for actor in [pawn, enemy, ally]:
		actor.base_team = -1
		actor.spawn_protection = 0.0
	await physics_frame
	for spell in [BLAST, ICE, HEAL]:
		check(game.loot_table.items.count(spell) == 1, "catalog " + spell.display_name)
		var copy := spell.duplicate() as SpellCardDefinition
		for rank in range(1, 6):
			copy.drop_rank = rank
			check(copy.inventory_icon.region == Rect2((rank - 1) * 40, 0, 40, 56), "rank gem")
		check(spell.inventory_icon.region.position.x == (spell.drop_rank - 1) * 40, "independent atlas")
	for marker in game.loot.find_children("*", "Marker2D", true, false):
		if marker is ItemDropLocation and marker.item_definition in [BLAST, ICE, HEAL]:
			check(game.navigation.point_is_clear(marker.global_position), "walkable " + marker.name)
	check(BLAST.effect_frames.get_frame_count("explode") == 16 and BLAST.drop_rank == 1, "new blast")
	check(ICE.drop_rank == 2 and HEAL.drop_rank == 1, "card ranks")

	var home: Vector2 = game.arena.get_node("Objectives/BossSpawn").global_position
	check(combat.cast_ice_wall(pawn, ICE, home), "wall on empty boss spawn")
	game._spawn_boss()
	check(game.boss == null and game.boss_remaining >= ICE.wall_duration, "avoid spawning inside ice")
	for wall in get_nodes_in_group(&"ice_walls"):
		wall._physics_process(5.1)
	await physics_frame
	game._tick_boss(5.2)
	check(is_instance_valid(game.boss), "spawn once ice clears")
	var boss := game.boss
	boss.set_physics_process(false)
	var center := boss.global_position
	pawn.global_position = center + Vector2(-286, -35)
	enemy.global_position = center + Vector2(200, -35)
	ally.global_position = center + Vector2(-168, 35)
	await physics_frame
	pawn.cards.add(ICE, 2)
	pawn.equip(3)
	pawn.attack(center, true, false, combat)
	check(pawn._spell == ICE and pawn.cards.total() == 2, "ice cast starts")
	pawn.tick(ICE.cast_time + 0.01, combat)
	await physics_frame
	check(pawn.cards.total() == 1, "spent one card")
	check(enemy.health == 150 and boss.health == boss.max_health - 50, "50 damage to enemies + boss")
	check(pawn.health == 200 and ally.health == 200, "friends take no damage")
	check(is_equal_approx(enemy.frost.factor, 0.8) and is_equal_approx(boss.frost.factor, 0.8), "ice slows enemies + boss")
	check(pawn.frost.factor == 1.0 and ally.frost.factor == 1.0, "no friendly slow")
	for actor in [pawn, enemy, ally, boss]:
		var radius: float = actor.get_node("Collider").shape.radius * actor.global_scale.x
		check(not ICE.covers(actor.global_position - center, radius), "ejected " + actor.name)
		check(actor.test_move(actor.global_transform, center - actor.global_position), "movement blocked " + actor.name)
	check(not combat.wall_hit(center + Vector2.UP * 180, center + Vector2.DOWN * 180).is_empty(), "ice stops shots")
	pawn.tick(1.1, combat)
	pawn.attack(center, true, false, combat)
	check(pawn._spell == null and pawn.cards.total() == 1, "no stacking wall")
	enemy.tick(1.99, combat)
	check(enemy.frost.remaining > 0 and enemy.health == 150, "slow lasts, no repeat damage")
	enemy.tick(0.02, combat)
	check(enemy.frost.factor == 1, "slow expires")
	for wall in get_nodes_in_group(&"ice_walls"):
		wall._physics_process(5.1)
	await physics_frame
	check(get_nodes_in_group(&"ice_walls").is_empty(), "ice expires")
	check(not boss.test_move(boss.global_transform, center - boss.global_position), "boss can return")

	pawn.attack(center, true, false, combat)
	check(pawn._spell == ICE, "can cast again")
	check(combat.cast_ice_wall(pawn, ICE, center), "other cast gets there first")
	await physics_frame
	pawn.tick(ICE.cast_time + 0.01, combat)
	check(pawn._spell == null and pawn.cards.total() == 1 and pawn._spell_cooldown == 0.0, "interrupted placement is free")

	pawn.cards.clear()
	pawn.cards.add(HEAL, 3)
	pawn.select_stack(0)
	pawn.attack(center, true, false, combat)
	check(pawn._spell == null and pawn.cards.total() == 3, "full health blocks heal")
	pawn.health = 130
	for expected in [180, 200]:
		pawn.attack(center, true, false, combat)
		pawn.tick(HEAL.cast_time + 0.01, combat)
		check(pawn.health == expected, "heal capped at 200")
		pawn.tick(HEAL.cooldown + 0.01, combat)
	check(pawn.cards.total() == 1, "two successful heals")
	pawn.cards.clear()
	pawn.cards.add(BLAST, 1)
	pawn.select_stack(0)
	# The second wall still separates the two actors. First verify that it blocks the cast.
	pawn.global_position = center + Vector2(0, -230)
	enemy.global_position = center + Vector2(0, 230)
	pawn.attack(enemy.global_position, true, false, combat)
	check(pawn._spell == null and pawn.cards.total() == 1, "cannot cast through ice")
	for wall in get_nodes_in_group(&"ice_walls"):
		wall._physics_process(ICE.wall_duration + 0.1)
	await physics_frame
	pawn.attack(enemy.global_position, true, false, combat)
	pawn.tick(BLAST.cast_time + 0.01, combat)
	check(enemy.health == 110 and pawn.cards.total() == 0, "40 hit once")
	# The headless renderer can run hundreds of frames before the last frame is due.
	var effect_time := BLAST.effect_frames.get_frame_count(&"explode") / BLAST.effect_fps
	await create_timer(effect_time + 0.15).timeout
	await process_frame
	check(enemy.health == 110 and combat.find_children("*", "AnimatedSprite2D", true, false).is_empty(), "afterglow visual only and disposed")
	await check_escape_routes(game, center + Vector2.RIGHT * 750)
	game.queue_free()
	await process_frame
	await process_frame
	print("Rune cards checks ", checks, " failures ", failures)
	quit(int(failures > 0))


func check_escape_routes(game: DemoMatch, center: Vector2) -> void:
	var target := game.bots[0]
	target.global_position = center + Vector2.UP * 18
	target.spawn_protection = 3.0
	var before := target.health
	var walls := StaticBody2D.new()
	walls.position = center
	game.add_child(walls)
	var lower: CollisionShape2D
	for side in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(700, 20) if side.x == 0 else Vector2(20, 220)
		collider.shape = shape
		collider.position = side * (100 if side.x == 0 else 330)
		walls.add_child(collider)
		if side == Vector2.DOWN:
			lower = collider
	await physics_frame
	check(not game.combat.cast_ice_wall(game.player, ICE, center), "no room for ejection")
	check(target.global_position == center + Vector2.UP * 18 and target.health == before, "failed cast is atomic")
	lower.queue_free()
	await physics_frame
	check(game.combat.cast_ice_wall(game.player, ICE, center), "one safe exit")
	check(target.global_position.y > center.y + 100, "push away from solid cover")
	check(target.health == before and target.frost.factor == 1, "spawn protection blocks damage and slow")
