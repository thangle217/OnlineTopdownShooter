extends SceneTree

const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const FRAG := preload("res://game/weapons/shared/frag_t1.tres")
const SMOKE := preload("res://game/weapons/shared/smoke_t1.tres")
const RIFLE := preload("res://game/weapons/rifles/rifle_t1_ice_blue.tres")
const CARD := preload("res://game/weapons/shared/explosion_card_t1.tres")
const KNIFE := preload("res://game/weapons/shared/knife_t1.tres")

var game: DemoMatch
var player: DemoPawn
var enemy: DemoPawn
var hud: MatchHud
var failures := 0
var passed := 0
var messages: Array[Dictionary] = []


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, reason: String) -> void:
	if ok:
		passed += 1
	else:
		print("FAIL ", reason)
		failures += 1


func frames(n := 2) -> void:
	for i in n:
		await process_frame


func snap(label: String) -> void:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().is_empty():
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(label + ".png"))


func run() -> void:
	game = MAIN.instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game.start_round()
	game.match_event.connect(func(ev: Dictionary): messages.append(ev))
	player = game.player
	enemy = game.bots[0]
	hud = game.get_node("HUD/MatchHUD")
	var start := Vector2(6000, 1290)
	player.global_position = start
	player.base_team = -1
	enemy.global_position = start + Vector2(950, 0)
	player.aim_at(enemy.global_position)
	await frames()
	await test_radar()
	await test_throw()
	await test_smoke()
	await test_feed()
	await test_score()
	game.queue_free()
	await frames()
	print("Field checks passed ", passed, ", failures ", failures)
	quit(failures)


func test_radar() -> void:
	var radar: Control = hud.minimap
	var ally := game.bots[1]
	ally.team_id = player.team_id
	ally.global_position = player.global_position + Vector2(-600,120)
	await frames()
	check(radar._contacts.size() == 1, "only nearby teammate")
	enemy.attack(player.global_position, true, false, game.combat)
	await frames()
	check(radar._contacts.size() == 2, "enemy shot reveals position")
	enemy.tick(2.99, game.combat)
	check(enemy.revealed_for > 0, "reveal duration")
	enemy.tick(0.02, game.combat)
	await frames()
	check(radar._contacts.size() == 1, "enemy hidden after three seconds")
	enemy.melee = KNIFE
	enemy.equip(2)
	enemy.attack(player.global_position, true, false, game.combat)
	check(enemy.revealed_for == 3, "melee reveal")
	enemy.equip(3)
	enemy.cards.add(CARD, 1)
	enemy.revealed_for = 0
	enemy.attack(enemy.global_position + Vector2.RIGHT*5000, true, false, game.combat)
	check(enemy.revealed_for == 0, "failed cast stays hidden")
	enemy.attack(enemy.global_position, true, false, game.combat)
	enemy.tick(CARD.cast_time + 0.01, game.combat)
	check(enemy.revealed_for == 3, "spell reveal")
	var old := enemy.global_position
	enemy.global_position += Vector2(5000,0)
	await frames()
	check(radar._contacts.size() == 1, "no offscreen reveal")
	var unit := Node2D.new()
	game.add_child(unit)
	unit.global_position = enemy.global_position
	game.register_boss(unit)
	await frames()
	check(radar._boss_point.is_finite() and messages.back().kind == &"boss_spawn", "boss tracking")
	unit.global_position = player.global_position + Vector2(400, 900)
	await frames()
	check(radar._boss_point.is_equal_approx(unit.global_position), "moving boss")
	game.boss_defeated(unit, player)
	unit.queue_free()
	await frames()
	check(not radar._boss_point.is_finite() and messages.back().kind == &"boss_down", "boss removed")
	enemy.global_position = old
	ally.global_position = player.global_position + Vector2(-600, 300)


func test_throw() -> void:
	player.grenades.add(FRAG, 3)
	player.grenades.add(SMOKE, 1)
	player.equip(4)
	var aim := player.global_position + Vector2(500, 0)
	player.attack(aim, true, true, game.combat)
	player.tick(0.75, game.combat)
	check(is_equal_approx(player.throw_progress(), 0.5) and player.held_item.position.y < 13, "half strength and pullback")
	player.equip(0)
	check(player.primed == null and player.grenades.total() == 4, "switch cancels")
	player.equip(4)
	player._fire_blocked_until_release = false
	player.attack(aim, true, true, game.combat)
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	game.get_node("HUD")._input(right)
	check(player.primed == null and player.grenades.total() == 4 and game.wheel_open, "wheel cancels")
	game.get_node("HUD")._input(right)
	player.attack(aim, true, true, game.combat)
	player.tick(3.9, game.combat)
	check(player.throw_progress() == 1.0, "max power after 1.5s")
	player.attack(aim, false, false, game.combat)
	var thrown := game.combat.get_child(-1) as ThrownGrenade
	check(thrown != null and is_equal_approx(thrown.remaining, 0.1), "fuse carries over")
	check(player.revealed_for == 3 and player.grenades.total() == 3, "throw reveals and consumes one")
	thrown.queue_free()
	player.tick(0.6, game.combat)
	player.attack(aim, true, true, game.combat)
	player.tick(4.0, game.combat)
	player.attack(aim, false, false, game.combat)
	check(player.primed == null and player.grenades.total() == 2, "four seconds consumes only once")
	var count := 0
	for node in game.combat.get_children():
		if node is FragShard:
			count += 1
			check(node._trail.width > 0, "shard trail")
	check(count == 12, "twelve shards")
	await physics_frame
	await physics_frame
	check(is_equal_approx(player.health, player.max_health - 2 * FRAG.shard_damage), "in-hand damage capped at two shards")
	var friend := game.bots[1]
	var hit := HitDamage.origin(player, &"frag", true, FRAG)
	check(not friend.take_damage(hit, 12, friend.global_position), "friendly fire disabled")
	check(enemy.take_damage(hit, 12, enemy.global_position), "enemy hit")
	var barrier := StaticBody2D.new()
	var collider := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(15, 300)
	collider.shape = rect
	barrier.add_child(collider)
	barrier.position = Vector2(-700, -900)
	game.add_child(barrier)
	await physics_frame
	await physics_frame
	game.combat.throw_grenade(player, FRAG, aim)
	var bounce := game.combat.get_child(-1) as ThrownGrenade
	bounce.set_physics_process(false)
	bounce.global_position = barrier.position - Vector2(100,0)
	bounce._physics_process(0.15)
	check(bounce.velocity.x < 0 and bounce.velocity.length() < FRAG.throw_speed, "wall reflection loses energy")
	for i in 120:
		bounce._physics_process(1.0 / 60.0)
	check(bounce.velocity == Vector2.ZERO and bounce.remaining > 0, "ground friction stops before expiry")
	bounce.queue_free()
	barrier.queue_free()


func test_smoke() -> void:
	var cam := player.get_node("PreviewCamera")
	var zoom: Vector2 = cam.zoom
	var point := player.global_position
	game.combat.detonate(point, SMOKE, {})
	var cloud := game.combat.smokes.back() as SmokeCloud
	cloud.age = 1
	check(cloud.z_index > player.visual.z_index and cloud.z_index < game.flags[0].z_index, "smoke above pawn below flags")
	check(not game.combat.smoke_visible(point - Vector2(500,0),point + Vector2(500,0)), "opacity across cloud")
	enemy.global_position = point + Vector2(230,0)
	check(game.combat.pawn_visible(point + Vector2(500,0),enemy), "partial visibility at rim")
	cam.update_smoke(game.combat.smoke_depth(point), 0.2)
	check(is_equal_approx(cam.zoom.x, zoom.x * 1.25), "camera zooms closer")
	cam.update_smoke(1.0, 0.2)
	check(is_equal_approx(cam.zoom.x, zoom.x * 1.25), "overlap never compounds")
	await frames()
	await snap("smoke")
	cloud.queue_free()
	cam.update_smoke(0, 0.45)
	check(cam.zoom.is_equal_approx(zoom), "zoom restored")
	await frames()


func test_feed() -> void:
	player.pick_up(ItemDrop.spawn(game.world_drops, player.global_position, RIFLE), game)
	player.equip(1)
	check(player.get_node("Visual/FrontHand/HeadCover").visible, "long gun under head")
	var lethal := HitDamage.origin(player, &"gun")
	player.equip(0)
	check(not player.get_node("Visual/FrontHand/HeadCover").visible, "pistol pose unchanged")
	player.kill_streak = 2
	HitDamage.apply(enemy, lethal, 1000, enemy.global_position, Vector2.RIGHT)
	check(not enemy.alive and messages.back().item == RIFLE and messages.back().streak == 3, "credit weapon at firing")
	var grave := game.get_child(-1)
	check(grave.z_index == -14 and grave.label == enemy.callsign, "named grave on correct layer")
	player.equip(1)
	game.time_left = 9.6
	game.phases[0] = 2
	game._report(&"loot", null, {"team":0, "tier":3})
	await frames()
	check(hud.instruments.seconds == 10 and hud.instruments.tier == 3, "timer and loot")
	check(hud.reports.entries.size() <= 3 and hud.reports.award == "HẠ GỤC", "bounded feed and local reward")
	await create_timer(0.4).timeout
	await snap("kill")
	check(grave.global_position.x < enemy.global_position.x, "grave moves against incoming direction")
	game._spawn(enemy, 5)
	await frames()
	check(not is_instance_valid(grave), "respawn removes grave")


func test_score() -> void:
	game.phases[0] = 0
	player.global_position = game.capture_center(player.team_id)
	game.flags[1].give_to(player)
	game._capture_pawns[0] = player
	game._position_before_capture[0] = player.global_position
	game.capture_time[0] = 4.99
	var next_event := messages.size()
	Input.action_press(&"interact")
	game._physics_process(0.02)
	Input.action_release(&"interact")
	check(game.scores[0] == 1 and game.loot_tier(1) == 2 and game.loot_tier(0) == 1, "score raises only opposing tier")
	check(messages.size() >= next_event + 2 and messages[next_event].kind == &"score" and messages[next_event+1].kind == &"loot" and messages[next_event+1].team == 1, "tier event follows score even when boss spawns in same tick")
	await create_timer(0.4).timeout
	await snap("capture")
	game.time_left = 0.01
	game._physics_process(0.02)
	check(game.state == DemoMatch.State.RESULTS and game.winner == 0, "end of match")
	await frames()
	await snap("results")
	paused = false
