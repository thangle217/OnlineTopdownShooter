extends SceneTree
const MATCH := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const SOLAR := preload("res://game/weapons/snipers/sniper_t5_solar_phoenix.tres")
const LUNAR := preload("res://game/weapons/rifles/rifle_t4_lunar_moth.tres")
var fails := 0
var count := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		fails += 1
		print("FAIL ", label)


func run() -> void:
	var game := MATCH.instantiate() as DemoMatch
	game.loot_mode = DemoMatch.LootMode.FIXED
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game.start_round()
	await physics_frame
	var pawn := game.player
	for item in [LUNAR, SOLAR]:
		check(game.loot_table.items.count(item) == 1, "one catalog entry")
		var markers := 0
		for point in game.loot.find_children("*", "Marker2D", true, false):
			if point is ItemDropLocation and point.item_definition == item:
				markers += 1
				check(game.navigation.point_is_clear(point.global_position), "walkable " + point.name)
				if point.name.begins_with("Blue"):
					pawn.pick_up(point.current_drop, game)
		check(markers == 2, "both bases")
		check(item.impact_frames.get_frame_count("impact") == 4 and not item.impact_frames.get_animation_loop("impact"), "impact playback")
		var expected := Vector2(5000,5000) if item == SOLAR else Vector2(3000,2500)
		check(Vector2(item.projectile_speed, item.projectile_range) == expected, "range and speed "+item.display_name)
		check(item.projectile_scale == 8 and item.impact_scale == 6, "sprite scale")
		check(item.trail_length == 280 and item.trail_width == 14 and is_equal_approx(item.trail_linger_duration, 0.15), "tracer defaults")
	var target := game.bots[0]
	var center: Vector2 = game.arena.get_node("Objectives/BossSpawn").global_position
	pawn.global_position = center - Vector2.RIGHT * 390
	target.global_position = center + Vector2.RIGHT * 390
	target.spawn_protection = 0
	target.base_team = -1
	pawn.aim_at(target.global_position)
	await physics_frame
	for slot in [0, 1]:
		pawn.equip(slot)
		var gun := pawn.equipped_gun
		var item := gun.definition
		check(item == [SOLAR, LUNAR][slot], "equipped from fixed loot")
		for shot_index in (1 if slot == 0 else 2):
			var tip := item.muzzle_in_texture if shot_index == 0 else item.alternate_muzzle_in_texture
			var texture := item.held_texture.get_image()
			check(texture.get_pixel(floori(tip.x), int(tip.y) - 1).a > 0, "visible tip")
			var origin := gun.held_art.to_global(tip)
			var before := gun.magazine_ammo
			var hp := target.health
			pawn.attack(target.global_position, shot_index == 0, true, game.combat)
			check(gun.magazine_ammo == before - 1, "round consumed")
			var projectile := game.get_child(-1) as Projectile
			check(projectile != null and projectile.global_position.is_equal_approx(origin), "barrel order")
			check(gun.muzzle_flash.visible and gun.muzzle_flash.global_position.is_equal_approx(origin), "flash follows muzzle")
			check(projectile.hframes == 2 and projectile.frame == 0, "initial wing pose")
			for n in 6:
				await physics_frame
			check(projectile.frame == 1 and projectile.trail.visible and projectile.trail.get_child_count() == 1, "animated flight and ribbons")
			for n in 10:
				await physics_frame
			check(target.health == hp - item.damage, "single hit on actor")
			var impact := game.get_child(-1) as AnimatedSprite2D
			check(impact != null and impact.sprite_frames == item.impact_frames, "correct impact")
			for n in 25:
				await physics_frame
			check(not is_instance_valid(projectile) and not is_instance_valid(impact), "shot and effects expire")
	game.queue_free()
	await process_frame
	await process_frame
	print("Astral weapons ", count, " checks, failures ", fails)
	quit(int(fails > 0))
