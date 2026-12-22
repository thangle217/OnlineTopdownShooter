extends SceneTree

const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const ICE := preload("res://game/weapons/shared/ice_wall_card_t2.tres")
const HEAL := preload("res://game/weapons/shared/heal_card_t1.tres")
const RIFLE := preload("res://game/weapons/rifles/rifle_t1_navy_copper.tres")
const SHOT := preload("res://game/weapons/projectiles/projectile.tscn")
const Glyph := preload("res://game/ui/kill_glyph.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		print("FAIL ", label)
		failures += 1


func keypress(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)


func scroll(button: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)


func click_at(point: Vector2, down: bool, shift := false) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.pressed = down
	event.shift_pressed = shift
	root.push_input(event, true)


func run() -> void:
	var game := MAIN.instantiate() as DemoMatch
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game.start_round()
	await process_frame
	var layer := game.get_node("HUD")
	var hud := layer.get_node("MatchHUD") as MatchHud
	var goals := hud.get_node("InGame/Objectives") as Control
	var map := hud.full_map
	var pawn := game.player
	var enemy := game.bots[0]
	keypress(KEY_H)
	check(not hud.minimap.is_visible_in_tree() and not goals.visible, "H hides both widgets")
	keypress(KEY_M)
	await process_frame
	check(map.visible and map.mouse_filter == Control.MOUSE_FILTER_IGNORE, "M shows a nonblocking map")
	check(not paused and pawn._controls_enabled and hud.screen == MatchHud.Screen.GAME, "controls retained")
	check(map.size.x > hud.size.x * 0.8 and is_equal_approx(map.size.aspect(), map.arena_size.aspect()), "arena aspect")
	check(map._focus().is_equal_approx(map.arena_size / 2), "map fixed at arena center")
	enemy.revealed_for = 0.0
	map.set_contacts(pawn, game.combat.pawns, game.boss)
	check(map._contacts.size() == 2 and map._contacts[0].z == 0 and map._contacts[1].z == 0, "full map cannot see hidden enemies")
	enemy.revealed_for = 3
	map.set_contacts(pawn, game.combat.pawns, game.boss)
	check(map._contacts.size() == 3, "active reveal on full map")
	keypress(KEY_M)
	check(not map.visible and not goals.visible, "M remembers H")
	keypress(KEY_H)
	check(hud.minimap.is_visible_in_tree() and goals.visible, "H restores both widgets")
	keypress(KEY_M)
	keypress(KEY_TAB)
	check(not map.visible and hud.screen == MatchHud.Screen.SCOREBOARD, "scoreboard supersedes map")
	keypress(KEY_TAB)
	var aim: Vector2 = game.arena.get_node("Objectives/BossSpawn").global_position
	pawn.global_position = aim + Vector2(-440, 0)
	enemy.global_position = aim + Vector2(0, 225)
	enemy.spawn_protection = 0
	enemy.base_team = -1
	pawn.cards.add(ICE, 1)
	pawn.cards.add(HEAL, 1)
	pawn.equip(3)
	check(pawn.held_item.texture == ICE.inventory_icon, "card in hand")
	await physics_frame
	scroll(MOUSE_BUTTON_WHEEL_DOWN)
	scroll(MOUSE_BUTTON_WHEEL_UP)
	check(is_zero_approx(pawn.ice_angle), "both scroll directions")
	for i in 6:
		scroll(MOUSE_BUTTON_WHEEL_UP)
	check(is_equal_approx(pawn.ice_angle, PI / 2), "90 degree rotation")
	layer.wheel.open(pawn.cards, 3)
	scroll(MOUSE_BUTTON_WHEEL_DOWN)
	check(is_equal_approx(pawn.ice_angle, PI / 2), "scroll blocked by item wheel")
	var center: Vector2 = layer.wheel.size * 0.5
	var top := center + Vector2.UP * 102
	click_at(top, true, true)
	click_at(top + Vector2.UP * 110, false, true)
	check(game._pending_drop == Vector2i(0, 1), "shift drag outside queues one")
	game._pending_drop.x = -1
	click_at(top, true)
	click_at(top + Vector2.UP * 110, false)
	check(game._pending_drop == Vector2i(0, 0), "plain drag queues stack")
	game._pending_drop.x = -1
	var second := center + Vector2.UP.rotated(TAU / 5) * 100
	click_at(second, true)
	click_at(second, false)
	check(pawn.held_item.texture == HEAL.inventory_icon, "wheel selects the matching card")
	click_at(top, true)
	click_at(top, false)
	check(pawn.held_item.texture == ICE.inventory_icon, "wheel switches back")
	layer.wheel.close()
	pawn.attack(aim, true, false, game.combat)
	check(pawn._spell == ICE and is_equal_approx(pawn._telegraph.rotation, PI / 2), "cast locks angle")
	scroll(MOUSE_BUTTON_WHEEL_DOWN)
	check(is_equal_approx(pawn.ice_angle, PI / 2), "no re-aim during cast")
	pawn.tick(ICE.cast_time + 0.1, game.combat)
	await physics_frame
	var wall := get_first_node_in_group(&"ice_walls") as StaticBody2D
	check(wall != null and is_equal_approx(wall.rotation, PI / 2), "vertical wall")
	check(enemy.health == enemy.max_health - ICE.damage and absf(enemy.global_position.x - aim.x) > 54, "vertical hit and ejection")
	check(pawn.held_item.texture == HEAL.inventory_icon, "switch art after casting")
	pawn.equip(0)
	check(pawn.held_item.texture == null, "remove art on unequip")
	check(game.combat.wall_hit(aim + Vector2(135,-115), aim + Vector2(135,115)).is_empty(), "clear beside rotated wall")
	var shot := SHOT.instantiate() as Projectile
	game.combat.add_child(shot)
	shot.launch(aim + Vector2(-340, -210), Vector2.RIGHT, RIFLE, pawn.get_rid(), 3, null)
	shot._physics_process(0.35)
	check(shot.is_queued_for_deletion() or not shot.is_physics_processing(), "projectile stopped")
	check(is_equal_approx(shot._travelled, 340.0 - ICE.half_extents().y), "projectile meets rotated face")
	for item in [RIFLE, ICE]:
		game._report(&"kill", pawn, {"victim": "Test", "target_team": 1, "self": false, "item": item, "local": false})
		var line: Dictionary = hud.reports.entries.front()
		check(line.fields.size() == 2 and line.icon == Glyph.classify(item), "two names and a glyph")
	check(Glyph.classify(RIFLE) == Glyph.Kind.RIFLE and Glyph.classify(ICE) == Glyph.Kind.ICE, "category mapping")
	game.queue_free()
	await process_frame
	await process_frame
	print("Outpost UI checks ", checks, " failures ", failures)
	quit(int(failures > 0))
