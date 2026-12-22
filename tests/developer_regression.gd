extends SceneTree

const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
var failures := 0
var game: DemoMatch


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ",message)


func _initialize() -> void:
	run.call_deferred()


func toggle() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_I
	key.pressed = true
	game.get_node("HUD")._input(key)


func snapshot(label: String) -> void:
	if DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().is_empty():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(label + ".png"))


func run() -> void:
	game = MAIN.instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	await process_frame
	toggle()
	var menu = game.get_node("HUD").dev_menu
	var pawn := game.player
	check(menu.visible and paused and menu._buttons.size() == game.loot_table.items.size(), "I opens only a local paused debug menu")
	menu._start()
	menu._invincible(true)
	menu._freeze(true)
	menu._tier_changed(4,0)
	menu._tier_changed(1,1)
	menu._tier_changed(3,2)
	menu.set_clock(120)
	menu.reroll()
	check(game.phases == PackedInt32Array([4,1]) and game.center_phase == 2 and game.time_left == 120, "tiers/time")
	menu.spawn_boss()
	menu._boss_health(0.3)
	check(game.boss.health == 450, "boss preset")
	var scene_center: Vector2 = game.boss.home
	menu.teleport(scene_center)
	check(pawn.global_position.distance_to(scene_center) < 500 and game.navigation.point_is_clear(pawn.global_position), "center tele avoids boss")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = menu.map.size * 0.5 + Vector2(0, 17)
	click.pressed = true
	menu.map._gui_input(click)
	check(pawn.global_position.distance_to(scene_center + Vector2(0,520)) < 140, "map click")
	for item in game.loot_table.items:
		menu.grant(item)
		check(pawn.active_item()==item, item.display_name)
	menu.slot.select(1)
	menu.grant(game.respawn_guns[2])
	check(pawn.equipped_slot==1 and pawn.guns[1].definition==game.respawn_guns[2],"exact slot")
	pawn.health = 42
	menu.heal()
	pawn.guns[1].magazine_ammo = 0
	menu.refill()
	check(pawn.health==pawn.max_health and pawn.guns[1].magazine_ammo > 0, "refill")
	menu.reset_flags()
	for i in 5: await process_frame
	await snapshot("dev")
	toggle()
	check(not paused and pawn._controls_enabled, "resume")
	var old_pos := game.bots[0].global_position
	for i in 38: await physics_frame
	check(pawn.health==pawn.max_health and game.bots[0].global_position==old_pos and game.time_left<120, "freeze bots only")
	await snapshot("boss")
	toggle()
	menu.teleport(game.flags[1].base_point)
	toggle()
	for i in 6: await physics_frame
	await snapshot("flag")
	toggle()
	menu._freeze(false)
	menu._invincible(false)
	toggle()
	HitDamage.apply(pawn,HitDamage.origin(game.bots[0],&"gun"),9999,pawn.global_position)
	await process_frame
	toggle()
	menu.heal()
	toggle()
	for i in 5: await physics_frame
	check(pawn.alive and not paused and pawn._controls_enabled,"revive and resume")
	game.queue_free()
	await process_frame
	print("Developer failures: ",failures)
	quit(int(failures>0))
