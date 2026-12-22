extends SceneTree

const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const FRAG := preload("res://game/weapons/shared/frag_t1.tres")
const SMOKE := preload("res://game/weapons/shared/smoke_t1.tres")
const CARD := preload("res://game/weapons/shared/explosion_card_t1.tres")
const KNIFE := preload("res://game/weapons/shared/knife_t1.tres")
const BEAM := preload("res://game/weapons/pistols/pistol_cyan_beam_t5.tres")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func settle(count := 18) -> void:
	for tick in count:
		await process_frame


func snapshot(label: String) -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0].path_join(label + ".png"))


# Compare a few unpainted pixels of the HUD to the same frame without the HUD.
# A persistent backplate in any of the three rows would change the sand colour.
func check_transparency(hud: MatchHud) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var visible := root.get_texture().get_image()
	hud.hide()
	await RenderingServer.frame_post_draw
	var background := root.get_texture().get_image()
	hud.show()
	var ratio := Vector2(visible.get_size()) / hud.size
	for offset in [Vector2(-114, 12), Vector2(82, 49), Vector2(76, 78)]:
		var at := Vector2i((Vector2(hud.size.x * 0.5, 0) + offset) * ratio)
		check(visible.get_pixelv(at) == background.get_pixelv(at), "map shows through row at %d" % offset.y)


func _run() -> void:
	var game := MAIN.instantiate() as DemoMatch
	root.add_child(game)
	# Let the arena build the navigation and physics queries before freezing AI.
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	await settle()
	var pawn := game.player
	var bot := game.bots[0]
	var home := game.flags[0]
	var away := game.flags[1]
	var layer := game.get_node("HUD")
	var hud: MatchHud = layer.get_node("MatchHUD")
	var radar: Control = hud.minimap
	var wheel: ItemWheel = layer.get_node("ItemWheel")
	var mission: Label = hud.get_node("%FlagStatusText")
	var warning: Label = hud.get_node("%FlagAlert")
	check(not hud.has_node("InGame/Mode") and not hud.get_node("%LootPhase").visible, "no test banner or loot phase")
	check(not hud.get_node("InGame/Vitals").visible and not hud.get_node("InGame/Loadout").visible, "pre-spawn has no false zero HP")
	await snapshot("countdown")
	game.start_round()
	await settle()
	check(mission.text.begins_with("Hãy cướp") and not warning.visible, "normal objective")
	check(hud.get_node("%EquippedName").text == "Thường", "starter has no category prefix")
	check(hud.get_node("%Slot2").get_node("Rows/Icon").visible, "empty gun slot has a placeholder")
	var strip: Control = hud.get_node("InGame/FlagStrip")
	var banner: Control = hud.get_node("InGame/MatchBanner")
	var center := banner.get_global_rect().get_center()
	var blue_state: Label = hud.get_node("%BlueState")
	var red_state: Label = hud.get_node("%RedState")
	var blue_pos := blue_state.get_global_rect().get_center()
	var red_pos := red_state.get_global_rect().get_center()
	check(absf(center.x - hud.size.x * 0.5) <= 0.5 and absf(center.x - strip.get_global_rect().get_center().x) <= 0.5, "two rows use the same center")
	check(absf(blue_pos.x + red_pos.x - 2.0 * center.x) <= 1.0 and blue_pos.y == red_pos.y, "flag labels mirror around score")
	for team in ["Blue","Red"]:
		var row: Control = strip.get_node("FlagDirections/" + team + "/Rows")
		var y := row.get_node("Flag").get_global_rect().get_center().y as float
		check(absf(y - blue_pos.y) <= 0.5 and absf(row.get_node(team+"Arrow").get_global_rect().get_center().y-y) <= 0.5,"icon baseline " + team)
	check(strip.get_theme_stylebox("panel") is StyleBoxEmpty, "clear flag row in the scene")
	var kinds := []
	for slot in hud._slots:
		kinds.append(slot.get_node("Rows/Icon").icon)
	check(kinds == [0, MatchHud.Glyph.RIFLE, 1, 2, 3], "five distinct empty silhouettes")
	await snapshot("base")
	var camera: Camera2D = pawn.get_node("PreviewCamera")
	var original_pos := pawn.global_position
	var original_area := pawn.base_team
	var starter := pawn.get_gun_in_slot(0)
	pawn.global_position = game.arena.get_node("Objectives/BossSpawn").global_position
	pawn.base_team = -1
	camera.reset_smoothing()
	starter.holster()
	pawn.guns[0] = null
	pawn._refresh_equipment()
	await settle(24)
	check(hud.get_node("%Slot1Count").text == "" and hud.get_node("%EquippedName").text == "", "empty loadout hides ammo and name")
	await snapshot("sand-empty")
	await check_transparency(hud)
	pawn.guns[0] = starter
	pawn._refresh_equipment()
	pawn.global_position = original_pos
	pawn.base_team = original_area
	camera.reset_smoothing()
	await settle()
	var gun := pawn.get_gun_in_slot(0)
	gun.magazine_ammo -= 1
	gun.start_reload()
	await settle(12)
	var ring: Control = hud.get_node("%Reload")
	check(ring.visible and not ring.get_rect().grow(20).has_point(pawn.get_global_transform_with_canvas().origin), "ring clears the player")
	for at in [Vector2(640, 360), Vector2(553, 186), Vector2(780, 88), Vector2(1260, 60)]:
		hud.set_reload(0.6, 1.0, at)
		check(not ring.get_rect().grow(20).has_point(at) and not ring.get_rect().intersects(hud.get_node("InGame/FlagStrip").get_rect()), "reload avoids player and flag strip %s" % at)
		if at.y >= 180.0:
			check(ring.get_rect().end.y < at.y - 30.0, "above the player")
	await settle(2)
	await snapshot("reload")
	away.give_to(pawn)
	pawn.flag_cooldown = 1.0
	await settle(2)
	check(hud.get_node("%PickupLabel").text.begins_with("Thả cờ sau") and not hud.get_node("%PromptKey").visible, "blocked flag drop does not show an active G key")
	pawn.flag_cooldown = 0.0
	await settle(2)
	check(hud.get_node("%PromptKey").visible and hud.get_node("%PromptKey").text == "G", "drop key appears when ready")
	bot.global_position = pawn.global_position + Vector2(5500, 1100)
	home.give_to(bot)
	await settle()
	check(mission.text.begins_with("Hãy mang cờ kẻ") and warning.visible, "both flags stolen at once")
	check(radar._offscreen(0) and radar._carrier_teams[0] == 1 and radar._carried_here[1], "carrier directions and local marker")
	check(hud.get_node("%RedState").text == "Bạn giữ" and hud.get_node("%BlueState").text == "Bị cướp", "same strip shows both flags")
	var edge: Vector2 = radar._edge_point(radar._relative(0))
	check(Rect2(Vector2.ZERO, radar.size).has_point(edge) and absf((edge - radar.size * 0.5).normalized().cross(radar._relative(0).normalized())) < 0.001, "edge preserves bearing")
	radar._pings[0] = 2.95
	radar._process(0.1)
	check(is_equal_approx(radar._pings[0], 0.05), "sonar repeats at three seconds")
	game.scores = PackedInt32Array([1,4])
	await settle(3)
	check(banner.scores == Vector2i(1,4) and banner.get_global_rect().get_center()==center, "unequal digit widths never shift score center")
	check(blue_pos==blue_state.get_global_rect().get_center() and red_pos==red_state.get_global_rect().get_center(), "unequal flag labels retain center")
	await snapshot("stolen")
	game.scores = PackedInt32Array([0,0])
	bot.global_position = pawn.global_position + Vector2(800, -300)
	home.sync_position()
	await settle()
	check(not radar._offscreen(0) and radar._pings[0] == 0.0, "nearby enemy stops ping")
	await snapshot("near")
	home.set_dropped(bot.global_position)
	away.set_base()
	await settle()
	check(not warning.visible and hud.get_node("%BlueState").text == "Đã rơi", "drop clears carrier alert")
	home.give_to(pawn)
	await settle()
	check(mission.text.begins_with("Mang cờ về căn cứ") and not warning.visible, "recovering own flag")
	home.set_base()
	await settle()
	check(hud.get_node("%BlueState").text == "Tại bia", "return to stand")
	pawn.pick_up(ItemDrop.spawn(game.world_drops, pawn.global_position, BEAM), game)
	pawn.pick_up(ItemDrop.spawn(game.world_drops, pawn.global_position, KNIFE), game)
	pawn.pick_up(ItemDrop.spawn(game.world_drops, pawn.global_position, CARD), game)
	pawn.pick_up(ItemDrop.spawn(game.world_drops, pawn.global_position, FRAG), game)
	pawn.pick_up(ItemDrop.spawn(game.world_drops, pawn.global_position, SMOKE), game)
	pawn.equip(1)
	await settle()
	check(hud.get_node("%EquippedName").text == "Beam Xoắn" and hud.get_node("%EquippedName").get_theme_color("font_color") == ItemDrop.COLORS[4], "rank 5 gun name")
	for slot in hud._slots:
		check(not slot.get_node("Rows/Icon").visible, "item art hides the placeholder for " + slot.name)
	await snapshot("inventory")
	hud.set_pickup_prompt("Thường", 1, true)
	check(hud.get_node("%PickupLabel").text == "Đổi Thường  ·  Ô 1", "warn before replacing")
	hud.set_pickup_prompt("Thường", 2)
	check(hud.get_node("%PickupLabel").text == "Nhặt Thường  ·  Ô 2", "empty slot pickup")
	var card_count: Label = hud.get_node("%Slot4Count")
	var grenade_count: Label = hud.get_node("%Slot5Count")
	check(grenade_count.text == "×1", "one selected frag excludes the smoke stack")
	for i in CARD.max_stack:
		pawn.pick_up(ItemDrop.spawn(game.world_drops, pawn.global_position, CARD), game)
	pawn.pick_up(ItemDrop.spawn(game.world_drops, pawn.global_position, SMOKE), game)
	await settle(2)
	check(card_count.text == "×%d" % CARD.max_stack, "a second stack of the same card is counted separately")
	pawn.equip(3)
	pawn.select_stack(1)
	await settle(2)
	check(card_count.text == "×1", "card count changes even when both stacks have the same icon")
	pawn.drop_stack(1, false, game)
	await settle(2)
	check(card_count.text == "×%d" % CARD.max_stack, "depleted card stack falls back to the next stack")
	pawn.equip(4)
	pawn.select_stack(1)
	await settle(2)
	check(grenade_count.text == "×2", "switching to smoke shows only its quantity")
	pawn.drop_stack(1, true, game)
	await settle(2)
	check(grenade_count.text == "×1", "dropping one updates the selected stack")
	hud.set_mission(away, 1, false)
	check(mission.text.begins_with("Mang cờ về căn cứ"), "red team sees the mirrored return mission")
	hud.set_mission(home, 1, true)
	check(mission.text.begins_with("Hãy mang cờ kẻ") and warning.visible, "red team sees the mirrored attack mission")
	var sample := FRAG.duplicate() as GrenadeDefinition
	for rank in range(1, 6):
		sample.drop_rank = rank
		var style := MatchHud.Style.slot_style(sample, true)
		check(style.border_color == ItemDrop.COLORS[rank - 1] and style.bg_color == MatchHud.Style.fill(sample, true), "rank %d slot and wheel" % rank)
	for slot in [3, 4]:
		pawn.equip(slot)
		wheel.open(pawn.equipped_box(), slot)
		await settle()
		check(wheel.is_open and wheel.visible and wheel.box.slots.size() == (5 if slot == 3 else 4), "wheel %d" % (slot + 1))
		await snapshot("wheel%d" % (slot + 1))
		var original := wheel.box.count_at(0)
		wheel._grabbed = 0
		wheel._shift = true
		check(wheel._preview_count(0, true) == original - 1, "shift drag preview")
		wheel._shift = false
		check(wheel._preview_count(0, true) == 0 and wheel.box.count_at(0) == original, "drag preview never consumes items")
		check(wheel._preview_count(0, false) == original, "returning inside restores slot")
		wheel._grabbed = -1
		wheel.close()
		wheel.open(pawn.equipped_box(), slot)
		await settle()
		check(wheel.visible and wheel.is_open, "immediate reopen")
		wheel.close()
		await settle()
		check(not wheel.visible and not wheel.is_open, "wheel closed")
	pawn.drop_stack(1, false, game)
	pawn.drop_stack(0, false, game)
	await settle(2)
	check(grenade_count.text.is_empty(), "empty grenade box clears the counter")
	for screen in [MatchHud.Screen.SCOREBOARD, MatchHud.Screen.PAUSE, MatchHud.Screen.LEAVE_CONFIRM, MatchHud.Screen.RESPAWN, MatchHud.Screen.RESULTS, MatchHud.Screen.LOBBY, MatchHud.Screen.GAME]:
		hud.show_screen(screen)
		check(hud.screen == screen, "screen %d" % screen)
	game.queue_free()
	await settle(2)
	print("HUD failures: ", failures)
	quit(failures)
