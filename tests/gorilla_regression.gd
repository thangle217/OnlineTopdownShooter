extends SceneTree

const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const Boss := preload("res://game/boss/gorilla.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		print("FAIL ", message)
		failures += 1


func snapshot(label: String) -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0].path_join(label + ".png"))


func _run() -> void:
	var game := MAIN.instantiate() as DemoMatch
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game.start_round()
	game._spawn_boss()
	var boss := game.boss as Boss
	boss.set_physics_process(false)
	var player := game.player
	var camera := player.get_node("PreviewCamera") as Camera2D
	game.get_node("HUD").hide()
	player.global_position = boss.home + Vector2(0, 920)
	camera.global_position = boss.home + Vector2(0, 130)
	camera.zoom = Vector2.ONE * 1.2
	await physics_frame
	await physics_frame
	var left := boss.rig.get_node("Arms/LeftArm") as Sprite2D
	var right := boss.rig.get_node("Arms/RightArm") as Sprite2D
	var back := left.position
	var front := right.position
	check(back.x < 0 and front.x > 0 and absf(front.y - back.y) <= 2, "paired rear grips")
	for grip in [back, front]:
		check(grip.y >= boss.gun.position.y and grip.y < boss.gun.position.y + boss.barrel.position.y * 0.5, "hand on rear receiver")
	for angle in [0.0, 0.72, PI, -PI/2]:
		boss.rig.rotation = angle
		boss._fire()
		var pellet := game.combat.get_child(-1) as Projectile
		check(pellet != null and pellet.global_position.is_equal_approx(boss.muzzle.global_position), "launch at barrel tip")
		check(boss.muzzle.position.y == boss.barrel.region_rect.size.y, "marker at last barrel row")
		var axis := boss.rig.global_transform.y.normalized()
		check(absf(axis.angle_to(pellet._direction)) <= deg_to_rad(boss.settings.spread_degrees) + 0.0001, "spread around barrel axis")
		var rest := boss.muzzle.global_position
		boss._animate_gun(boss.settings.recoil_seconds * 0.25)
		check((rest - boss.muzzle.global_position).dot(axis) > 0.0, "kick along firing axis")
		check(left.position == back and right.position == front, "recoil keeps both grips fixed")
		boss._animate_gun(boss.settings.recoil_seconds)
		check(rest.is_equal_approx(boss.muzzle.global_position), "barrel returns to rest")
		pellet.queue_free()
	await physics_frame
	boss.rig.rotation = 0.0
	boss._fire()
	var shot := game.combat.get_child(-1) as Projectile
	for tick in 10:
		await physics_frame
		boss._animate_gun(1.0/60)
	check(shot.trail.visible and shot.trail.points[0].distance_to(shot.trail.points[-1]) > 100, "visible projectile trail")
	boss._fire()
	await snapshot("gorilla-grip")
	camera.zoom = Vector2.ONE * 0.65
	camera.global_position = boss.home + Vector2(-180, 90)
	boss.rig.rotation = 0.87
	for tick in 21:
		await physics_frame
		boss._animate_gun(1.0/60)
		if tick % 7 == 6:
			boss._fire()
	await snapshot("gorilla-fire")
	boss.health -= 100
	boss.position = boss.home + Vector2.RIGHT * 1100
	boss._physics_process(1.0 / 60)
	check(boss.state != Boss.State.RETURNING and boss.health == boss.max_health - 100, "past old boundary without reset")
	boss.position = boss.home + Vector2.RIGHT * (boss.leash + 2)
	boss._physics_process(1.0 / 60)
	check(boss.state == Boss.State.RETURNING and boss.health > boss.max_health - 100, "return and regen outside leash")
	# Simulate a chase around a crate on the new, wider patrol route.
	var cover := StaticBody2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(100, 240)
	var collider := CollisionShape2D.new()
	collider.shape = shape
	cover.add_child(collider)
	cover.position = boss.home + Vector2(460, 0)
	game.add_child(cover)
	boss.position = boss.home
	await physics_frame
	for direction: Vector2 in [Vector2.DOWN, Vector2.RIGHT, Vector2.UP]:
		boss.rig.rotation = direction.angle() - PI/2
		var length := 900.0 if direction == Vector2.RIGHT else 380.0
		var start := boss.position
		for step in 400:
			if boss.position.distance_to(start) >= length:
				break
			boss._pursue(direction * (boss.settings.stop_range + 500))
			await physics_frame
	check(boss.position.x > cover.position.x and boss.test_move(boss.global_transform, boss.home - boss.position), "crate blocks the direct return")
	for step in 400:
		boss._return_home(1.0 / Engine.physics_ticks_per_second)
		if boss.state == Boss.State.GUARD:
			break
		await physics_frame
	check(boss.position.distance_to(boss.home) < 2 and boss.state == Boss.State.GUARD, "returns around cover")
	game.queue_free()
	await process_frame
	print("Gorilla failures: ", failures)
	quit(int(failures > 0))
