extends CanvasLayer

@onready var match_state: DemoMatch = get_parent()
@onready var hud: MatchHud = $MatchHUD
@onready var wheel: ItemWheel = $ItemWheel
@onready var countdown_label: Label = $Countdown

@export_group("HUD opacity", "opacity_")
@export_range(0, 1, 0.01) var opacity_minimap := 0.92
@export_range(0, 1, 0.01) var opacity_objectives := 0.95
@export_range(0, 1, 0.01) var opacity_full_map := 0.72
@export_range(0, 1, 0.01) var opacity_score_flags := 1.0
@export_range(0, 1, 0.01) var opacity_health_ammo_clock := 1.0
@export_range(0, 1, 0.01) var opacity_notifications := 1.0
@export_range(0, 1, 0.01) var opacity_loadout := 1.0
@export_range(0, 1, 0.01) var opacity_wheel := 1.0
@export_range(0, 1, 0.01) var opacity_interactions := 1.0
@export_range(0, 1, 0.01) var opacity_spell_preview := 1.0
@export_range(0, 1, 0.01) var opacity_reload := 1.0
@export_range(0, 1, 0.01) var opacity_countdown := 1.0
@export_range(0.25, 1, 0.01) var opacity_menus := 1.0

const Keys := preload("res://game/ui/bindings.gd")
var preferences := preload("res://game/ui/match_preferences.gd").new()
var _last_overlay := MatchHud.Screen.GAME
var allies: Dictionary[DemoPawn,Label] = {}
var _show_radar := true
var dev_menu: Control
var _last_screen_state := -1
var web_round := preload("res://game/playtest/web_round.gd").new()
var _inventory_dirty := true
var _scoreboard_tick := 0.0


func _ready() -> void:
	preferences.setup(self)
	refresh_keys()
	call_deferred(&"_bind_match")


func refresh_keys() -> void:
	hud.strip.queue_redraw()
	hud.get_node("InGame/Shortcuts/Hint").text = "%s  Bảng điểm   ·   %s  Menu" % [Keys.label("show_scoreboard"),Keys.label("menu_back")]
	for i in 5:
		var label := hud._slots[i].get_node("Rows/Key") as Label
		label.text = Keys.label(Keys.SLOTS[i])
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.tooltip_text = label.text
	hud.get_node("Overlays/Scoreboard/Rows/BoardHint").text = "%s / %s    Đóng" % [Keys.label("show_scoreboard"),Keys.label("menu_back")]
	hud.get_node("%PickupPrompt").set_meta(&"last","")


func apply_opacity() -> void:
	$MatchHUD/InGame/MinimapPanel.modulate.a = opacity_minimap
	$MatchHUD/InGame/Objectives.modulate.a = opacity_objectives
	hud.full_map.modulate.a = opacity_full_map
	$MatchHUD/InGame/MatchBanner.modulate.a = opacity_score_flags
	$MatchHUD/InGame/FlagStrip.modulate.a = opacity_score_flags
	hud.instruments.modulate.a = opacity_health_ammo_clock
	hud.reports.modulate.a = opacity_notifications
	$MatchHUD/InGame/Loadout.modulate.a = opacity_loadout
	wheel.self_modulate.a = opacity_wheel
	$MatchHUD/InGame/PickupPrompt.modulate.a = opacity_interactions
	$MatchHUD/InGame/Capture.modulate.a = opacity_interactions
	$SpellPreview.modulate.a = opacity_spell_preview
	$MatchHUD/InGame/Reload/Ring.modulate.a = opacity_reload
	$MatchHUD/InGame/Reload/ReloadTime.modulate.a = opacity_reload
	$MatchHUD/Overlays.modulate.a = opacity_menus
	countdown_label.modulate.a = opacity_countdown
	hud.instruments.name_opacity = opacity_loadout
	hud.instruments.score_opacity = opacity_score_flags
	hud.strip.modulate.a = opacity_loadout


func _show_map(open: bool) -> void:
	hud.full_map.visible = open
	$MatchHUD/InGame/MinimapPanel.visible = _show_radar and not open
	$MatchHUD/InGame/Objectives.visible = _show_radar and not open


func _bind_match() -> void:
	hud.minimap.bind_arena(match_state.arena)
	hud.full_map.bind_arena(match_state.arena)
	hud.layout_map()
	for bot in match_state.bots:
		if bot.team_id != match_state.player.team_id:
			continue
		var label := Label.new()
		label.text = bot.callsign
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_override("font",MatchHud.HEADING)
		label.add_theme_font_size_override("font_size",12)
		label.add_theme_color_override("font_color",MatchHud.TEAM_COLORS[bot.team_id])
		label.add_theme_color_override("font_outline_color",Color("#030c18"))
		label.add_theme_constant_override("outline_size",4)
		hud.get_node("InGame").add_child(label)
		hud.get_node("InGame").move_child(label,0)
		allies[bot] = label
	if OS.is_debug_build() and (not multiplayer.has_multiplayer_peer() or multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		dev_menu = load("res://game/dev/dev_menu.gd").new()
		add_child(dev_menu)
		dev_menu.setup(match_state)
	match_state.match_event.connect(hud.report_event)
	get_window().focus_exited.connect(_lost_focus)
	match_state.player.inventory_changed.connect(_inventory_updated)
	hud.overlay_changed.connect(_screen_changed)
	hud.rematch_requested.connect(_restart)
	hud.start_requested.connect(_start)
	hud.results_back_requested.connect(_back_to_lobby)
	wheel.chosen.connect(match_state.player.select_stack)
	wheel.dropped.connect(_queue_drop)
	if OS.has_feature("web") and not get_tree().get_meta(&"rematch", false):
		hud.show_screen(MatchHud.Screen.LOBBY)
		web_round.listen(hud.show_screen.bind(MatchHud.Screen.GAME))
	if get_tree().has_meta(&"rematch"):
		get_tree().remove_meta(&"rematch")


func _physics_process(_delta: float) -> void:
	var pawn := match_state.player
	if (match_state.state != DemoMatch.State.PLAYING or hud.screen != MatchHud.Screen.GAME
			or not pawn.alive or not pawn._controls_enabled or pawn.equipped_slot != 3
			or wheel.is_open or get_tree().paused or (pawn._spell != null and not pawn._spell.targets_self())):
		$SpellPreview.hide()
		return
	$SpellPreview.update_aim(pawn, match_state.combat, match_state.get_global_mouse_position())


func _process(delta: float) -> void:
	if dev_menu != null and dev_menu.visible:
		return
	var pawn: DemoPawn = match_state.player
	for ally in allies:
		var label := allies[ally]
		label.visible = ally.alive and ally.visual.visible
		if label.visible:
			var transform := ally.get_global_transform_with_canvas()
			label.position = (transform.origin+Vector2(-label.size.x*.5,transform.y.length()*12+4)).round()
	var waiting := match_state.state == DemoMatch.State.COUNTDOWN
	countdown_label.visible = waiting and hud.screen == MatchHud.Screen.GAME
	hud.get_node("InGame/Vitals").hide()
	hud.get_node("InGame/Loadout").visible = not waiting and pawn.alive
	countdown_label.text = "BẮT ĐẦU TRONG   %d" % ceili(match_state.countdown)
	if match_state.state != _last_screen_state:
		_last_screen_state = match_state.state
		if match_state.state == DemoMatch.State.RESULTS:
			var title := "Hòa" if match_state.winner == -1 else ("Đội xanh thắng" if match_state.winner == 0 else "Đội đỏ thắng")
			var names := [PackedStringArray(), PackedStringArray()]
			for unit in match_state.combat.pawns:
				names[unit.team_id].append(unit.callsign)
			hud.set_results(title, match_state.scores[0], match_state.scores[1], names[0], names[1])
			hud.show_screen(MatchHud.Screen.RESULTS)
			web_round.finish(match_state)
	if match_state.state == DemoMatch.State.PLAYING:
		if not pawn.alive:
			_close_wheel()
			if hud.screen == MatchHud.Screen.GAME:
				hud.show_screen(MatchHud.Screen.RESPAWN)
			hud.set_respawn(pawn.respawn_remaining, false, "Đội xanh")
			hud.respawn.update(pawn,match_state.respawn_seconds)
		elif hud.screen == MatchHud.Screen.RESPAWN:
			hud.show_screen(MatchHud.Screen.GAME)
	if wheel.is_open and pawn.equipped_box() != wheel.box:
		_close_wheel()
	_update_status(pawn)
	var smoke_vision := match_state.combat.vision_radius_at(pawn.global_position) if pawn.alive else 0.0
	var zoom := pawn.get_node("PreviewCamera").zoom.x as float
	$SmokeScreen.update_view(pawn.get_global_transform_with_canvas().origin, smoke_vision * zoom)
	if _inventory_dirty:
		_update_inventory(pawn)
		_inventory_dirty = false
	_update_guns(pawn)
	_scoreboard_tick -= delta
	if _scoreboard_tick <= 0.0 and hud.screen == MatchHud.Screen.SCOREBOARD:
		_scoreboard_tick = 0.35
		var teams := [[], []]
		for unit in match_state.combat.pawns:
			var state_text := "Đang chơi"
			if not unit.alive:
				state_text = "Hồi sinh %ds" % ceili(unit.respawn_remaining) if not waiting else "Chờ trận"
			elif match_state.carried_flag(unit) != null:
				state_text = "Đang giữ cờ"
			teams[unit.team_id].append([unit.callsign, unit.kills, unit.deaths, unit.captures, unit.kill_streak,state_text])
		hud.set_scoreboard(teams[0], teams[1])


func _update_status(pawn: DemoPawn) -> void:
	hud.set_match(match_state.scores[0], match_state.scores[1], match_state.time_left)
	var effect := ""
	if pawn.spawn_protection > 0.0:
		effect = "BẢO HỘ  %.1f s" % pawn.spawn_protection
	elif pawn.frost.remaining > 0.0:
		effect = "BĂNG −%d%%  %.1f s" % [roundi(100 * (1.0 - pawn.frost.factor)), pawn.frost.remaining]
	elif pawn.base_team == pawn.team_id:
		effect = "KHÁNG SÁT THƯƠNG 20%"
	elif pawn.base_team >= 0:
		effect = "TỐC CHẠY −15%"
	hud.set_health(ceili(pawn.health), ceili(pawn.max_health), effect)
	hud.instruments.boss_seconds = ceili(match_state.boss_remaining)
	hud.instruments.boss_hp = -1.0
	if is_instance_valid(match_state.combat.boss) and pawn.global_position.distance_to(match_state.boss.global_position) < 2400:
		hud.instruments.boss_hp = match_state.combat.boss.health
		hud.instruments.boss_max = match_state.combat.boss.max_health
	hud.set_round_info(match_state.time_left, match_state.loot_tier(pawn.team_id), pawn)
	var capture := match_state.capture_time[pawn.team_id] if match_state._capture_pawns[pawn.team_id] == pawn else 0.0
	hud.set_capture(capture / DemoMatch.CAPTURE_SECONDS if capture > 0.0 else -1.0)
	hud.minimap.set_player_pose(pawn.global_position, pawn.visual.global_rotation + PI / 2.0, pawn.team_id)
	hud.minimap.set_contacts(pawn, match_state.combat.pawns, match_state.boss)
	if hud.full_map.visible:
		hud.full_map.set_player_pose(pawn.global_position, pawn.visual.global_rotation + PI / 2.0, pawn.team_id)
		hud.full_map.set_contacts(pawn, match_state.combat.pawns, match_state.boss)
	var stolen := false
	for flag in match_state.flags:
		hud.show_flag(flag, pawn, match_state.capture_center(pawn.team_id))
		if flag.team == pawn.team_id and flag.carrier != null and flag.carrier.team_id != pawn.team_id:
			stolen = true
	hud.set_mission(match_state.carried_flag(pawn), pawn.team_id, stolen)
	_update_prompt(pawn)


func _update_prompt(pawn: DemoPawn) -> void:
	if hud.screen != MatchHud.Screen.GAME or not pawn.alive or wheel.is_open or match_state._capture_pawns[pawn.team_id] == pawn:
		hud.set_pickup_prompt("", 0)
		return
	var flag := match_state.carried_flag(pawn)
	if flag != null and flag.team != pawn.team_id and match_state.inside_capture(pawn):
		hud.set_interact_prompt("GIỮ F  ·  NỘP CỜ 5 s")
	elif is_instance_valid(match_state.player_flag_target):
		hud.set_interact_prompt("F  ·  NHẶT CỜ")
	elif is_instance_valid(match_state.player_drop_target):
		var item := match_state.player_drop_target.definition
		var slot := pawn.pickup_slot(item)
		if slot >= 0:
			var replacing := (item is GunDefinition and pawn.get_gun_in_slot(slot) != null) or (item is MeleeDefinition and pawn.melee != null)
			hud.set_pickup_prompt(MatchHud.Style.item_name(item), slot + 1, replacing)
		elif item is GunDefinition:
			hud.set_interact_prompt("%s  ·  CHỌN Ô 1 HOẶC 2 ĐỂ ĐỔI SÚNG" % MatchHud.Style.item_name(item))
		else:
			hud.set_interact_prompt("%s  ·  HỘP ĐÃ ĐẦY" % MatchHud.Style.item_name(item))
	elif flag != null:
		if pawn.flag_cooldown > 0.0:
			hud.set_interact_prompt("Thả cờ sau %.1f s" % (ceilf(pawn.flag_cooldown * 10.0) / 10.0))
		else:
			hud.set_interact_prompt("G  ·  THẢ CỜ")
	else:
		hud.set_pickup_prompt("", 0)


func _update_inventory(pawn: DemoPawn) -> void:
	for slot in 2:
		var gun := pawn.get_gun_in_slot(slot)
		hud.set_slot(slot, gun.definition if gun != null else null)
	hud.set_slot(2, pawn.melee)
	hud.set_slot(3, pawn.cards.selected_item(), pawn.cards.count_at(pawn.cards.selected))
	hud.set_slot(4, pawn.grenades.selected_item(), pawn.grenades.count_at(pawn.grenades.selected))
	hud.set_equipped_slot(pawn.equipped_slot)
	wheel.queue_redraw()


func _update_guns(pawn: DemoPawn) -> void:
	for slot in 2:
		var gun := pawn.get_gun_in_slot(slot)
		hud.set_gun_ammo(slot, gun.magazine_ammo if gun != null else -1, gun.reserve_ammo if gun != null else -1)
	var equipped := pawn.equipped_gun
	if equipped != null and equipped.is_reloading():
		hud.set_reload(equipped.reload_timer.time_left, equipped.reload_timer.wait_time, pawn.get_global_transform_with_canvas().origin)
	else:
		hud.set_reload(0.0, 0.0)


func _input(event: InputEvent) -> void:
	if hud.screen==MatchHud.Screen.PAUSE and preferences.listen(event):
		get_viewport().set_input_as_handled()
		return
	var key := event as InputEventKey
	if dev_menu != null:
		var pressed := key != null and key.pressed and not key.echo
		if pressed and not key.ctrl_pressed and not key.alt_pressed and (key.keycode == KEY_I or key.physical_keycode == KEY_I):
			if dev_menu.visible:
				dev_menu.close()
			elif hud.screen in [MatchHud.Screen.GAME, MatchHud.Screen.RESPAWN] and match_state._initialized:
				_close_wheel()
				_show_map(false)
				dev_menu.open()
			get_viewport().set_input_as_handled()
			return
		if dev_menu.visible:
			if pressed and key.keycode == KEY_ESCAPE:
				dev_menu.close()
				get_viewport().set_input_as_handled()
			return
	if not event is InputEventKey and not event is InputEventMouseButton:
		return
	var pressed_now := event.is_pressed() and not event.is_echo()
	var back := event.is_action_pressed("menu_back") or (key != null and key.keycode==KEY_ESCAPE and pressed_now)
	if pressed_now:
		if hud.screen in [MatchHud.Screen.GAME, MatchHud.Screen.RESPAWN]:
			if event.is_action_pressed(&"toggle_minimap"):
				_show_radar = not _show_radar
				_show_map(hud.full_map.visible)
				get_viewport().set_input_as_handled()
				return
			if event.is_action_pressed(&"toggle_full_map"):
				_show_map(not hud.full_map.visible)
				get_viewport().set_input_as_handled()
				return
		if wheel.is_open and (back or Keys.SLOTS.any(func(slot):return event.is_action_pressed(slot))):
			_close_wheel()
			if back:get_viewport().set_input_as_handled()
			return
		if back:
			match hud.screen:
				MatchHud.Screen.GAME, MatchHud.Screen.RESPAWN: hud.show_screen(MatchHud.Screen.PAUSE)
				MatchHud.Screen.PAUSE, MatchHud.Screen.SCOREBOARD: hud.show_screen(_play_view())
				MatchHud.Screen.LEAVE_CONFIRM: hud.show_screen(MatchHud.Screen.PAUSE)
				_: return
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("show_scoreboard") and hud.screen in [MatchHud.Screen.GAME, MatchHud.Screen.RESPAWN, MatchHud.Screen.SCOREBOARD]:
			hud.show_screen(_play_view() if hud.screen==MatchHud.Screen.SCOREBOARD else MatchHud.Screen.SCOREBOARD)
			get_viewport().set_input_as_handled()
			return
		if not wheel.is_open and hud.screen==MatchHud.Screen.GAME and match_state.state==DemoMatch.State.PLAYING:
			if event.is_action_pressed("rotate_ice_left") or event.is_action_pressed("rotate_ice_right"):
				if match_state.player.rotate_ice(1 if event.is_action_pressed("rotate_ice_left") else -1):
					get_viewport().set_input_as_handled()
				return
	if event.is_action_pressed("open_wheel") and hud.screen == MatchHud.Screen.GAME and match_state.player.alive:
		match_state.player.cancel_throw()
		var items := match_state.player.equipped_box()
		if wheel.is_open:
			_close_wheel()
		elif items != null:
			wheel.open(items, match_state.player.equipped_slot)
			match_state.wheel_open = true
			match_state.player.cancel_cast()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and wheel.is_open:
		wheel.handle_button(event)
		get_viewport().set_input_as_handled()


func _play_view() -> MatchHud.Screen:
	return MatchHud.Screen.GAME if match_state.player.alive or match_state.state==DemoMatch.State.COUNTDOWN else MatchHud.Screen.RESPAWN


func _lost_focus() -> void:
	if not preferences.capture.is_empty():
		preferences._stop_capture()
	match_state.player.cancel_throw()
	match_state.player.cancel_cast()
	if is_instance_valid(match_state.player.equipped_gun):
		match_state.player.equipped_gun.cancel_trigger()
	match_state.player._fire_blocked_until_release = true
	_close_wheel()


func _screen_changed(screen: int) -> void:
	if screen == MatchHud.Screen.LOBBY:
		web_round.leave()
	if _last_overlay == MatchHud.Screen.PAUSE and screen!=MatchHud.Screen.PAUSE:
		preferences.cancel()
	if screen==MatchHud.Screen.PAUSE:
		preferences.begin()
	_last_overlay = screen
	if screen not in [MatchHud.Screen.GAME, MatchHud.Screen.RESPAWN]:
		_show_map(false)
	_scoreboard_tick = 0.0
	_close_wheel()
	match_state.player.set_controls_enabled(screen == MatchHud.Screen.GAME and match_state.state != DemoMatch.State.RESULTS)
	get_tree().paused = screen in [MatchHud.Screen.PAUSE, MatchHud.Screen.LEAVE_CONFIRM, MatchHud.Screen.LOBBY, MatchHud.Screen.RESULTS]


func _close_wheel() -> void:
	if wheel.is_open:
		wheel.close()
		match_state.wheel_open = false
		match_state.player._fire_blocked_until_release = Input.is_action_pressed(&"fire")


func _queue_drop(index: int, single: bool) -> void:
	match_state.request_stack_drop(index, single)


func _inventory_updated() -> void:
	_inventory_dirty = true


func _start() -> void:
	if match_state.state == DemoMatch.State.COUNTDOWN and match_state.countdown == match_state.countdown_seconds:
		hud.show_screen(MatchHud.Screen.GAME)
	else:
		_restart()


func _restart() -> void:
	get_tree().set_meta(&"rematch", true)
	get_tree().paused = false
	get_tree().reload_current_scene()


func _back_to_lobby() -> void:
	hud.show_screen(MatchHud.Screen.LOBBY)
