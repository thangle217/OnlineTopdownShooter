extends SceneTree

const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const ICE := preload("res://game/weapons/rifles/rifle_t1_ice_blue.tres")
const COPPER := preload("res://game/weapons/rifles/rifle_t1_navy_copper.tres")
const KNIFE := preload("res://game/weapons/shared/knife_t1.tres")
const FRAG := preload("res://game/weapons/shared/frag_t1.tres")
const SMOKE := preload("res://game/weapons/shared/smoke_t1.tres")
const CARD := preload("res://game/weapons/shared/explosion_card_t1.tres")

var game: DemoMatch
var pawn: DemoPawn
var failures := 0


func _initialize() -> void:
	call_deferred(&"_run")


func check(condition: bool, message: String) -> void:
	print(("PASS  " if condition else "FAIL  ") + message)
	if not condition:
		failures += 1


func frames(count: int) -> void:
	for index in count:
		await physics_frame


func place(item: ItemDefinition, quantity := 1, payload: Gun = null) -> ItemDrop:
	return ItemDrop.spawn(game.world_drops, pawn.global_position + Vector2(0, 106), item, quantity, payload)


func interact() -> void:
	Input.action_press(&"interact")
	await frames(3)
	Input.action_release(&"interact")
	await frames(4)


func _run() -> void:
	# Inspector overrides may clear the profile while editing another pawn property.
	for team in 2:
		var unconfigured := load("res://game/player/demo_pawn.tscn").instantiate() as DemoPawn
		unconfigured.poses = null
		unconfigured.team_id = team
		unconfigured.move_speed = 550.0
		root.add_child(unconfigured)
		check(unconfigured.poses == DemoPawn.DEFAULT_POSES[team] and unconfigured.body.texture != null, "missing pose uses the correct team profile at startup")
		unconfigured.spawn_at(Vector2.ZERO, ICE, 0.0)
		check(unconfigured.equipped_gun != null and is_equal_approx(unconfigured.get_effective_move_speed(), 550.0), "fallback pose equips a gun and preserves the edited movement speed")
		unconfigured.queue_free()
	await frames(1)
	game = MAIN.instantiate() as DemoMatch
	game.loot_mode = DemoMatch.LootMode.FIXED
	game.countdown_seconds = 0.0
	root.add_child(game)
	await frames(4)
	pawn = game.player
	# Keep the natural fixtures away so F always selects the test item.
	game.loot.position += Vector2(100000, 0)
	var hud: MatchHud = game.get_node("HUD/MatchHUD")
	var starter := pawn.get_gun_in_slot(0)
	starter.magazine_ammo = 3
	starter.reserve_ammo = 7
	pawn.equip(4)
	var rifle_drop := place(ICE)
	await interact()
	check(not is_instance_valid(rifle_drop), "F collects a gun while a different category is selected")
	check(pawn.get_gun_in_slot(0) == starter and pawn.get_gun_in_slot(1).definition == ICE, "gun fills the empty slot and retains the starter")
	check(pawn.equipped_slot == 4 and pawn.equipped_gun == null, "pickup preserves the selected slot")
	check(hud.get_node("%Slot2Icon").texture == ICE.inventory_icon, "stored gun appears in HUD immediately")
	check(not is_instance_valid(game.player_drop_target), "consumed interaction target is cleared before its next frame")
	var time_before := game.time_left
	await frames(15)
	check(game.time_left < time_before and not paused, "match keeps running after a pickup")

	var blocked := place(COPPER)
	await interact()
	check(is_instance_valid(blocked) and blocked.quantity == 1, "full gun slots require selecting a gun to replace")
	check("CHỌN Ô 1 HOẶC 2" in hud.get_node("%PickupLabel").text, "HUD explains the full gun loadout")
	pawn.equip(0)
	await interact()
	check(pawn.equipped_gun.definition == COPPER and pawn.get_gun_in_slot(1).definition == ICE, "F swaps only the selected full gun slot")
	var old_drop := starter.get_parent() as ItemDrop
	check(old_drop != null and old_drop.gun == starter and starter.magazine_ammo == 3 and starter.reserve_ammo == 7, "swapped gun retains its exact ammunition")
	old_drop.global_position += Vector2(1000, 0)

	for item: ItemDefinition in [FRAG, SMOKE, CARD, KNIFE]:
		pawn.equip(0)
		var drop := place(item)
		await interact()
		check(not is_instance_valid(drop) and pawn.equipped_slot == 0, "F stores %s from the gun slot" % item.display_name)
	check(pawn.grenades.selected_item() == FRAG and pawn.cards.selected_item() == CARD, "first consumable is automatically selected in each box")
	check(hud.get_node("InGame/Loadout/Slots/Slot4/Rows/ItemArt").texture == CARD.inventory_icon, "selected spell icon appears in the loadout")
	check(hud.get_node("InGame/Loadout/Slots/Slot5/Rows/ItemArt").texture == FRAG.inventory_icon, "selected grenade icon appears in the loadout")
	check(FRAG.inventory_icon != SMOKE.inventory_icon and CARD.inventory_icon != null, "grenades and spell have distinct assigned sprites")
	pawn.equip(4)
	check(pawn.held_item.texture == FRAG.held_texture and is_equal_approx(pawn.held_item.scale.x, FRAG.held_scale), "held grenade uses its own sprite and scale")
	pawn.select_stack(1)
	check(pawn.held_item.texture == SMOKE.held_texture, "wheel selection switches the held grenade")
	pawn.equip(2)
	pawn.aim_at(pawn.global_position + Vector2(0, 600))
	pawn.attack(pawn.global_position + Vector2(0, 600), true, false, game.combat)
	await frames(22)
	check(pawn._stab_delay < 0.0 and pawn._strike_time < 0.0 and pawn.floating_weapon.visible, "knife animation and hit complete without interrupting the match")

	# Concurrent pickup of the same entity may transfer its quantity only once.
	pawn.equip(0)
	var before := pawn.cards.total()
	var shared := place(CARD)
	pawn.pick_up(shared, game)
	game.bots[0].pick_up(shared, game)
	check(pawn.cards.total() == before + 1 and game.bots[0].cards.total() == 0, "queued deletion prevents a second pawn collecting the same drop")
	await frames(3)
	var bot_gun := game.bots[0].get_gun_in_slot(0)
	bot_gun.magazine_ammo = 0
	bot_gun.reserve_ammo = 0
	var supply := place(ICE)
	game.bots[0].pick_up(supply, game)
	await frames(3)
	check(game.bots[0].equipped_slot == 1 and game.bots[0].equipped_gun.definition == ICE, "bot switches to a stocked gun collected in its empty slot")

	# Leave one space in a full box and collect part of a stack from a natural marker.
	pawn.cards.clear()
	pawn.cards.add(CARD, 14)
	var location := ItemDropLocation.new()
	location.item_definition = CARD
	location.cooldown_min = 0.3
	location.cooldown_max = 0.3
	location.position = pawn.global_position + Vector2(0, 106)
	game.add_child(location)
	location.start()
	var partial := location.current_drop
	partial.quantity = 3
	await interact()
	check(pawn.cards.total() == 15 and is_instance_valid(partial) and partial.quantity == 2, "only available capacity is collected, remainder stays on the ground")
	await frames(25)
	check(location.current_drop == partial, "partially collected spawn does not start its cooldown")
	pawn.cards.remove(0, 2)
	await interact()
	check(pawn.cards.total() == 15 and not is_instance_valid(partial), "remaining stack transfers after space is freed")
	await frames(25)
	check(is_instance_valid(location.current_drop) and location.current_drop.quantity == 1, "spawn cooldown runs after the whole item is collected")
	location.queue_free()
	await frames(2)
	check(game.player_drop_target == null and not paused, "external removal clears the target and leaves the match running")

	# An empty box reselects its first pickup from any active slot.
	pawn.cards.clear()
	pawn.grenades.clear()
	pawn.equip(1)
	place(SMOKE)
	await interact()
	place(CARD)
	await interact()
	check(pawn.cards.selected_item() == CARD and pawn.grenades.selected_item() == SMOKE, "empty wheels choose the first item again")
	check(game.bots.size() == 7 and game.combat.pawns.size() == 8 and game.bots.filter(func(b): return b.team_id == 0).size() == 2, "five red bots and two blue allies")
	check(is_equal_approx(pawn.health, 200.0) and is_equal_approx(pawn.max_health, 200.0), "the human player starts with 200 HP")
	check(game.bots.all(func(bot: DemoPawn) -> bool: return is_equal_approx(bot.max_health, 200.0)), "red bots also start with 200 HP")
	game.set_physics_process(false)
	var carrier := game.bots[2]
	game.flags[0].give_to(carrier)
	carrier.global_position = game.capture_center(1)
	for second in 4:
		game._tick_pawn(carrier, Vector2.ZERO, pawn.global_position, true, false, null, 1.0)
		for teammate in game.bots:
			if teammate != carrier:
				game._tick_pawn(teammate, Vector2.ZERO, pawn.global_position, false, false, null, 0.016)
	check(is_equal_approx(game.capture_time[1], 4.0), "teammates do not reset the flag carrier's channel")
	var teammate := game.bots[0]
	var attack := HitDamage.origin(pawn, &"test")
	teammate.spawn_protection = 0.0
	HitDamage.apply(teammate, attack, 1000.0, teammate.global_position)
	check(not teammate.alive and is_equal_approx(game.capture_time[1], 4.0), "a teammate's death preserves another bot's capture")
	game._physics_process(1.0)
	check(game.scores[1] == 1 and carrier.captures == 1, "any red bot can complete capture and score")
	game._tick_life(teammate, 10.0)
	check(teammate.alive and is_equal_approx(teammate.health, 200.0), "an individual red bot respawns with its own health")
	for bot in game.bots:
		game.drop_carried_flag(bot, true)
	pawn.spawn_protection = 0.0
	var enemy_attack := HitDamage.origin(carrier, &"test")
	HitDamage.apply(pawn, enemy_attack, 1000.0, pawn.global_position)
	game._tick_life(pawn, 10.0)
	check(pawn.alive and is_equal_approx(pawn.health, 200.0), "the player retains 200 HP after respawn")
	print("Pickup regression failures: ", failures)
	quit(0 if failures == 0 else 1)
