extends SceneTree

const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const PROJECTILE := preload("res://game/weapons/projectiles/projectile.tscn")
const PISTOL := preload("res://game/weapons/pistols/pistol_standard.tres")
const CARD := preload("res://game/weapons/shared/explosion_card_t1.tres")
const KNIFE := preload("res://game/weapons/shared/knife_t1.tres")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func ticks(count: int) -> void:
	for tick in count:
		await physics_frame


func snapshot(label: String) -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0].path_join(label + ".png"))


func _run() -> void:
	var game := MAIN.instantiate() as DemoMatch
	root.add_child(game)
	await ticks(2)
	game.set_physics_process(false)
	game.start_round()
	await ticks(10)
	var blue := game.combat.get_node("BlueDummy") as PlaytestDummy
	var red := game.combat.get_node("RedDummy") as PlaytestDummy
	var pawn := game.player
	check(blue.health == 200 and red.health == 200, "200 HP per dummy")
	check(game._team_area_at(blue.position) == 0 and game._team_area_at(red.position) == 1 and blue.position.y == red.position.y and blue.position.y < 1400, "opposite upper bases")
	check(game.combat.damage_targets().size() == game.combat.pawns.size() + 2, "two extra targets, no additional pawns")
	var bullet := PROJECTILE.instantiate() as Projectile
	game.combat.add_child(bullet)
	bullet.launch(pawn.position, pawn.position.direction_to(blue.position), PISTOL, pawn.get_rid(), 3, null, null, null, HitDamage.origin(pawn, &"bullet"))
	await ticks(35)
	check(blue.total_damage == PISTOL.damage and blue.dps == PISTOL.damage and red.total_damage == 0, "real projectile from spawn only affects near dummy")
	blue.apply_hit(10.5)
	await snapshot("dummy-blue")
	await ticks(52)
	check(is_equal_approx(blue.dps, 10.5) and is_equal_approx(blue.total_damage, PISTOL.damage + 10.5), "rolling DPS expires each hit independently")
	blue.apply_hit(215.0)
	await ticks(75)
	check(blue.health == 0 and blue.dps == 0 and blue.total_damage > 200, "overkill and damage visible after DPS window")
	blue.apply_hit(4.5)
	var measured := PISTOL.damage + 230.0
	check(is_equal_approx(blue.total_damage, measured), "damage and timeout refreshed at zero HP")
	await ticks(119)
	check(blue.health == 0 and blue.total_damage > 0, "not reset before two seconds")
	await ticks(1)
	check(blue.health == 200 and blue.total_damage == 0 and blue.dps == 0 and is_equal_approx(blue.last_total, measured), "full reset with previous total at two seconds")
	await snapshot("dummy-last")
	blue.apply_hit(0.25)
	check(blue.health == 199.75 and blue.dps == 0.25 and blue.total_damage == 0.25, "new run with fractional beam damage")
	await ticks(72)
	game.combat.cast_explosion(pawn, CARD, red.position)
	check(red.total_damage == CARD.damage, "spell affects red dummy")
	await ticks(49)
	check(blue.health == 200 and red.health == 200 - CARD.damage, "separate timers and partial health reset")
	game.bots[0].position = Vector2(16650, 2400)
	pawn.position = red.position + Vector2.LEFT * 140.0
	await ticks(2)
	check(game.combat.stab(pawn, KNIFE, Vector2.RIGHT) and red.total_damage == CARD.damage + KNIFE.damage, "melee affects dummy once")
	pawn.position = Vector2(15705, 558)
	await ticks(14)
	await snapshot("dummy-red")
	game.queue_free()
	await process_frame
	print("Dummy failures: ", failures)
	quit(1 if failures else 0)
