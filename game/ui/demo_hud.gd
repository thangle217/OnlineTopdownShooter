extends CanvasLayer

@onready var match_state: DemoMatch = get_parent()
@onready var hud: MatchHud = $MatchHUD
@onready var wheel: ItemWheel = $ItemWheel
@onready var countdown_label: Control = $Countdown

@export_group("HUD opacity", "opacity_")
@export_range(0, 1, 0.01) var opacity_minimap := 0.92
@export_range(0, 1, 0.01) var opacity_objectives := 0.95
@export_range(0, 1, 0.01) var opacity_full_map := 0.72
@export_range(0, 1, 0.01) var opacity_score_flags := 1.0
@export_range(0, 1, 0.01) var opacity_health := 1.0
@export_range(0, 1, 0.01) var opacity_ammo := 1.0
@export_range(0, 1, 0.01) var opacity_clock := 1.0
@export_range(0, 1, 0.01) var opacity_flag_guide := 1.0
@export_range(0, 1, 0.01) var opacity_achievements := 1.0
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
var crosshair: Crosshair
var _window_focused := true
var _last_overlay := MatchHud.Screen.GAME
var allies: Dictionary[DemoPawn,Label] = {}
var hide_groups := {}
var keep_legible := true
var _hidden := false
var _map_requested := false
var network_waiting := false
const FlagGuide := preload("res://game/ui/flag_guide.gd")
var guide: FlagGuide
var _notices: Array[Label] = []
var dev_menu: Control
var _last_screen_state := -1
var web_round := preload("res://game/playtest/web_round.gd").new()
var _inventory_dirty := true
var _scoreboard_tick := 0.0
var _last_countdown_sec := -1
var _last_end_tick_sec := -1


func _ready() -> void:
	if process_mode == Node.PROCESS_MODE_DISABLED:
		return
	guide = FlagGuide.new()
	crosshair = Crosshair.new()
	guide.name = "FlagGuide"
	guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(guide)
	guide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	move_child(guide, hud.get_index())
	crosshair.name = "Crosshair"
	add_child(crosshair)
	move_child(crosshair, hud.get_index() + 1)
	add_to_group("locale_listeners")
	preferences.setup(self)
	refresh_keys()
	call_deferred(&"_bind_match")


func refresh_keys() -> void:
	hud.strip.queue_redraw()
	hud.get_node("InGame/Shortcuts/Hint").text = ArenaText.t("%s  Bảng điểm   ·   %s  Menu") % [Keys.label("show_scoreboard"),Keys.label("menu_back")]
	for i in 5:
		var label := hud._slots[i].get_node("Rows/Key") as Label
		label.text = Keys.label(Keys.SLOTS[i])
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.tooltip_text = label.text
	hud.get_node("Overlays/Scoreboard/Rows/BoardHint").text = ArenaText.t("%s / %s    Đóng") % [Keys.label("show_scoreboard"),Keys.label("menu_back")]
	hud.get_node("%PickupPrompt").set_meta(&"last","")


func _hidden_group(id: String) -> bool:
	return _hidden and hide_groups.get(id, false)


func _foreground(id: String) -> float:
	if _hidden_group(id):
		return 0.0
	return 1.0 if keep_legible else float(get("opacity_" + id))


func _background(id: String) -> float:
	# Applied inside the parent foreground modulation, never multiply alpha twice.
	return float(get("opacity_" + id)) if keep_legible else 1.0


func apply_opacity() -> void:
	$MatchHUD/InGame/MinimapPanel.modulate.a = _foreground("minimap")
	$MatchHUD/InGame/MinimapPanel.self_modulate.a = _background("minimap")
	hud.minimap.set_ground_opacity(_background("minimap"))
	$MatchHUD/InGame/Objectives.modulate.a = _foreground("objectives")
	hud.get_node("%FlagStatus").self_modulate.a = _background("objectives")
	hud.full_map.modulate.a = _foreground("full_map")
	hud.full_map.set_ground_opacity(_background("full_map"))
	$MatchHUD/InGame/MatchBanner.modulate.a = _foreground("score_flags")
	$MatchHUD/InGame/FlagStrip.modulate.a = _foreground("score_flags")
	hud.instruments.configure_alpha(self)
	hud.reports.configure_alpha(self)
	$MatchHUD/InGame/Loadout.modulate.a = _foreground("loadout")
	for slot in hud._slots:
		slot.self_modulate.a = _background("loadout")
	hud.strip.modulate.a = _foreground("loadout")
	wheel.self_modulate.a = _foreground("wheel")
	wheel.background_alpha = _background("wheel")
	wheel.queue_redraw()
	$MatchHUD/InGame/PickupPrompt.modulate.a = _foreground("interactions")
	$MatchHUD/InGame/PickupPrompt.self_modulate.a = _background("interactions")
	guide.modulate.a = _foreground("flag_guide")
	guide.background_alpha = _background("flag_guide")
	$SpellPreview.modulate.a = _foreground("spell_preview")
	$SpellPreview.background_alpha = _background("spell_preview")
	$MatchHUD/InGame/Reload/Ring.modulate.a = 0 if _hidden_group("reload") else opacity_reload
	$MatchHUD/InGame/Reload/ReloadTime.modulate.a = _foreground("reload")
	$MatchHUD/Overlays.modulate.a = opacity_menus
	countdown_label.modulate.a = _foreground("countdown")
	countdown_label.background_alpha = _background("countdown")
	_show_map(_map_requested)


func _show_map(open: bool) -> void:
	_map_requested = open
	hud.full_map.visible = open and not _hidden_group("full_map")
	$MatchHUD/InGame/MinimapPanel.visible = not _hidden_group("minimap") and not hud.full_map.visible
	$MatchHUD/InGame/Objectives.visible = not _hidden_group("objectives") and not hud.full_map.visible


func _bind_match() -> void:
	# Opt in only from a loopback Web export. The usual website Play flow
	# and a replica already loaded by LocalSession never enter this branch.
	if OS.has_feature("web") and not match_state.replica:
		var page := JavaScriptBridge.get_interface("window")
		if page.location.hostname in ["127.0.0.1", "localhost"] and "multiplayer=local" in str(page.location.search).trim_prefix("?").split("&"):
			get_tree().call_deferred("change_scene_to_file", "res://game/network/local_session.tscn")
			return
	hud.minimap.bind_arena(match_state.arena)
	hud.full_map.bind_arena(match_state.arena)
	hud.layout_map()
	for bot in match_state.bots:
		if bot.team_id != match_state.player.team_id:
			continue
		var label := Label.new()
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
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
	get_window().focus_entered.connect(_gained_focus)
	match_state.player.inventory_changed.connect(_inventory_updated)
	hud.overlay_changed.connect(_screen_changed)
	hud.rematch_requested.connect(_restart)
	hud.start_requested.connect(_start)
	hud.results_back_requested.connect(_back_to_lobby)
	if match_state.replica:
		hud.get_node("Overlays/Pause/Menu/Rows/Title").text = "TRẬN ONLINE"
		hud.get_node("Overlays/Pause/Menu/Rows/Title").add_theme_font_size_override("font_size",19)
		hud.get_node("Overlays/LeaveConfirm/Rows/Detail").text = "Trận vẫn tiếp tục khi bạn rời đi."
		wheel.chosen.connect(match_state.stack_chosen.emit)
	else:
		wheel.chosen.connect(match_state.player.select_stack)
	wheel.dropped.connect(_queue_drop)
	if not match_state.replica and OS.has_feature("web") and not get_tree().get_meta(&"rematch", false):
		hud.show_screen(MatchHud.Screen.LOBBY)
		web_round.listen(_enter_web)
	elif match_state.replica and OS.has_feature("web"):
		web_round.attach_room()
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
	_sync_cursor_mode()
	if dev_menu != null and dev_menu.visible:
		return
	var pawn: DemoPawn = match_state.player
	crosshair.set_gun_spread(pawn.equipped_gun._spread if is_instance_valid(pawn.equipped_gun) else 0.0)
	for ally in allies:
		var label := allies[ally]
		label.visible = ally.alive and ally.visual.visible
		if label.visible:
			var transform := ally.get_global_transform_with_canvas()
			label.position = (transform.origin+Vector2(-label.size.x*.5,transform.y.length()*12+4)).round()
	var waiting := match_state.state == DemoMatch.State.COUNTDOWN
	var presenting := hud.screen == MatchHud.Screen.GAME and not network_waiting
	countdown_label.update_clock(match_state.countdown, waiting, match_state.state == DemoMatch.State.PLAYING,
			presenting, delta, hud.instruments.reduce_motion)
	hud.get_node("InGame/Vitals").hide()
	hud.get_node("InGame/Loadout").visible = not waiting and pawn.alive
	if waiting and presenting:
		var c_sec := ceili(match_state.countdown)
		if c_sec > 0 and c_sec <= 3 and c_sec != _last_countdown_sec:
			_last_countdown_sec = c_sec
			OutpostAudio.play_ui(self, &"match_countdown_tick", 0.0, -1.0)
	else:
		_last_countdown_sec = -1
	if match_state.state != _last_screen_state:
		_last_screen_state = match_state.state
		if match_state.state == DemoMatch.State.RESULTS:
			if match_state.winner == pawn.team_id:
				OutpostAudio.play_ui(self, &"match_victory", 0.0, -0.5)
			elif match_state.winner >= 0:
				OutpostAudio.play_ui(self, &"match_defeat", 0.0, -0.5)
			var title := ArenaText.t("Hòa") if match_state.winner == -1 else (ArenaText.t("Đội xanh thắng") if match_state.winner == 0 else ArenaText.t("Đội đỏ thắng"))
			var names := [PackedStringArray(), PackedStringArray()]
			for unit in match_state.combat.pawns:
				names[unit.team_id].append("%s    K/D  %d / %d" % [unit.callsign,unit.kills,unit.deaths])
			hud.set_results(title, match_state.scores[0], match_state.scores[1], names[0], names[1])
			hud.show_screen(MatchHud.Screen.RESULTS)
			web_round.finish(match_state)
	if match_state.state == DemoMatch.State.PLAYING:
		var left_sec := ceili(match_state.time_left)
		if left_sec > 0 and left_sec <= 10 and left_sec != _last_end_tick_sec:
			_last_end_tick_sec = left_sec
			OutpostAudio.play_ui(self, &"match_countdown_tick", 0.0, -1.0)
		if not pawn.alive:
			_close_wheel()
			if hud.screen == MatchHud.Screen.GAME:
				hud.show_screen(MatchHud.Screen.RESPAWN)
			hud.set_respawn(pawn.respawn_remaining, false, ArenaText.t("Đội xanh") if pawn.team_id == 0 else ArenaText.t("Đội đỏ"))
			hud.respawn.update(pawn,match_state.respawn_seconds)
		elif hud.screen == MatchHud.Screen.RESPAWN:
			hud.show_screen(MatchHud.Screen.GAME)
			OutpostAudio.play_ui(self, &"player_respawn", 0.0, -1.0)
	if wheel.is_open and pawn.equipped_box() != wheel.box:
		_close_wheel()
	_update_status(pawn, delta)
	if _inventory_dirty:
		_update_inventory(pawn)
		_inventory_dirty = false
	_update_guns(pawn)
	_scoreboard_tick -= delta
	if _scoreboard_tick <= 0.0 and hud.screen == MatchHud.Screen.SCOREBOARD:
		_scoreboard_tick = 0.35
		var teams := [[], []]
		for unit in match_state.combat.pawns:
			var state_text := ArenaText.t("Đang chơi")
			if not unit.alive:
				state_text = ArenaText.t("Hồi sinh %ds") % ceili(unit.respawn_remaining) if not waiting else ArenaText.t("Chờ trận")
			elif match_state.carried_flag(unit) != null:
				state_text = ArenaText.t("Đang giữ cờ")
			teams[unit.team_id].append([unit.callsign, unit.kills, unit.deaths, unit.captures, unit.kill_streak,state_text,unit == pawn])
		hud.set_scoreboard(teams[0], teams[1])


func _update_status(pawn: DemoPawn, delta: float = 0.0) -> void:
	hud.set_match(match_state.scores[0], match_state.scores[1], match_state.time_left)
	var effect := ""
	if pawn.spawn_protection > 0.0:
		effect = ArenaText.t("BẢO HỘ  %.1f s") % pawn.spawn_protection
	elif pawn.frost.remaining > 0.0:
		effect = ArenaText.t("BĂNG −%d%%  %.1f s") % [roundi(100 * (1.0 - pawn.frost.factor)), pawn.frost.remaining]
	elif pawn.base_team == pawn.team_id:
		effect = ArenaText.t("KHÁNG SÁT THƯƠNG 20%")
	elif pawn.base_team >= 0:
		effect = ArenaText.t("TỐC CHẠY −15%")
	hud.set_health(ceili(pawn.health), ceili(pawn.max_health), effect)
	hud.instruments.boss_seconds = ceili(match_state.boss_remaining)
	hud.instruments.boss_hp = -1.0
	if is_instance_valid(match_state.combat.boss) and pawn.global_position.distance_to(match_state.boss.global_position) < 2400:
		hud.instruments.boss_hp = match_state.combat.boss.health
		hud.instruments.boss_max = match_state.combat.boss.max_health
	hud.set_round_info(match_state.time_left, match_state.loot_tier(pawn.team_id), pawn)
	var capture := match_state.capture_time[pawn.team_id] if match_state._capture_pawns[pawn.team_id] == pawn else 0.0

	if hud.minimap.is_visible_in_tree():
		hud.minimap.set_player_pose(pawn.global_position, pawn.visual.global_rotation + PI / 2.0, pawn.team_id)
		hud.minimap.set_contacts(pawn, match_state.combat.pawns, match_state.boss)
	if hud.full_map.visible:
		hud.full_map.set_player_pose(pawn.global_position, pawn.visual.global_rotation + PI / 2.0, pawn.team_id)
		hud.full_map.set_contacts(pawn, match_state.combat.pawns, match_state.boss)
	var stolen := false
	var capture_point := match_state.capture_center(pawn.team_id)
	for flag in match_state.flags:
		flag.reduce_motion = hud.instruments.reduce_motion
		hud.show_flag(flag, pawn, capture_point)
		if flag.team == pawn.team_id and flag.carrier != null and flag.carrier.team_id != pawn.team_id:
			stolen = true
	var held := match_state.carried_flag(pawn)
	hud.set_mission(held, pawn.team_id, stolen)
	guide.update_guide(pawn, held, capture_point, held != null and match_state.inside_capture(pawn),
			capture / DemoMatch.CAPTURE_SECONDS, delta, hud.instruments.reduce_motion,
			not network_waiting and hud.screen == MatchHud.Screen.GAME and match_state.state == DemoMatch.State.PLAYING and not wheel.is_open and guide.modulate.a > 0)
	if guide.at_zone or not pawn.buff_order.is_empty() or $SpellPreview.visible:
		var top := guide.layout_stack(pawn, $SpellPreview.visible)
		hud.instruments.buff_top = top
		$SpellPreview.hint_top = top + Vector2(0, pawn.buff_order.size() * 24 + 17)
	_update_prompt(pawn)


func _update_prompt(pawn: DemoPawn) -> void:
	if hud.screen != MatchHud.Screen.GAME or not pawn.alive or wheel.is_open or match_state._capture_pawns[pawn.team_id] == pawn:
		hud.set_pickup_prompt("", 0)
		return
	var flag := match_state.carried_flag(pawn)
	if flag != null and flag.team != pawn.team_id and match_state.inside_capture(pawn):
		hud.set_pickup_prompt("", 0)
	elif is_instance_valid(match_state.player_flag_target):
		hud.set_interact_prompt(ArenaText.t("F  ·  NHẶT CỜ"))
	elif is_instance_valid(match_state.player_drop_target):
		var item := match_state.player_drop_target.definition
		var slot := pawn.pickup_slot(item)
		if slot >= 0:
			var replacing := (item is GunDefinition and pawn.get_gun_in_slot(slot) != null) or (item is MeleeDefinition and pawn.melee != null)
			hud.set_pickup_prompt(MatchHud.Style.item_name(item), slot + 1, replacing)
		elif item is GunDefinition:
			hud.set_interact_prompt(ArenaText.t("%s  ·  CHỌN Ô 1 HOẶC 2 ĐỂ ĐỔI SÚNG") % MatchHud.Style.item_name(item))
		else:
			hud.set_interact_prompt(ArenaText.t("%s  ·  HỘP ĐÃ ĐẦY") % MatchHud.Style.item_name(item))
	elif flag != null:
		if pawn.flag_cooldown > 0.0:
			hud.set_interact_prompt(ArenaText.t("Thả cờ sau %.1f s") % (ceilf(pawn.flag_cooldown * 10.0) / 10.0))
		else:
			hud.set_interact_prompt(ArenaText.t("G  ·  THẢ CỜ"))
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
	if hud.screen == MatchHud.Screen.PAUSE and get_viewport().gui_get_focus_owner() is LineEdit and not event.is_action_pressed("menu_back") and preferences.capture.is_empty():
		return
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
				_hidden = not _hidden
				apply_opacity()
				get_viewport().set_input_as_handled()
				return
			if event.is_action_pressed(&"toggle_full_map"):
				_show_map(not _map_requested)
				get_viewport().set_input_as_handled()
				return
		if wheel.is_open and match_state.player.equipped_slot in [3,4] and event.is_action_pressed(Keys.SLOTS[match_state.player.equipped_slot]):
			return
		if wheel.is_open and (back or event.is_action_pressed("previous_item") or event.is_action_pressed("swap_guns") or Keys.SLOTS.any(func(slot):return event.is_action_pressed(slot))):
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
				var up := event.is_action_pressed("rotate_ice_left")
				if match_state.player.alive and match_state.player._controls_enabled:
					if not match_state.player.rotate_ice(1 if up else -1) and match_state.scroll_queue.size() < 12:
						match_state.scroll_queue.append(5 if up else 6)
				get_viewport().set_input_as_handled()
				return
	if not wheel.is_open and hud.screen == MatchHud.Screen.GAME and match_state.state == DemoMatch.State.PLAYING and match_state.player.alive and match_state.player._controls_enabled:
		if (event.is_action_pressed("fire") or event.is_action_pressed("open_wheel")) and match_state.player.active_item() == null:
			_empty_notice()
			return
	if event.is_action_pressed("open_wheel") and hud.screen == MatchHud.Screen.GAME and match_state.player.alive:
		match_state.player.cancel_throw()
		var items := match_state.player.equipped_box()
		if wheel.is_open:
			_close_wheel()
		elif items != null:
			wheel.open(items, match_state.player.equipped_slot)
			OutpostAudio.play_ui(self, &"ui_wheel_open", 0.03, -1.5)
			match_state.wheel_open = true
			match_state.player.cancel_cast()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and wheel.is_open:
		wheel.handle_button(event)
		get_viewport().set_input_as_handled()


func _play_view() -> MatchHud.Screen:
	return MatchHud.Screen.GAME if match_state.player.alive or match_state.state==DemoMatch.State.COUNTDOWN else MatchHud.Screen.RESPAWN


func _lost_focus() -> void:
	_window_focused = false
	_sync_cursor_mode()
	if not preferences.capture.is_empty():
		preferences._stop_capture()
	match_state.player.cancel_throw()
	match_state.player.cancel_cast()
	if is_instance_valid(match_state.player.equipped_gun):
		match_state.player.equipped_gun.cancel_trigger()
	match_state.player._fire_blocked_until_release = true
	_close_wheel()


func _gained_focus() -> void:
	_window_focused = true
	_sync_cursor_mode()


func _sync_cursor_mode() -> void:
	var show_reticle := (
		_window_focused
		and not get_tree().paused
		and hud.screen == MatchHud.Screen.GAME
		and not wheel.is_open
		and (dev_menu == null or not dev_menu.visible)
		and match_state.state != DemoMatch.State.RESULTS
	)
	crosshair.set_active(show_reticle)
	if DisplayServer.get_name() != "headless":
		var wanted := Input.MOUSE_MODE_HIDDEN if show_reticle else Input.MOUSE_MODE_VISIBLE
		if Input.get_mouse_mode() != wanted:
			Input.set_mouse_mode(wanted)


func _exit_tree() -> void:
	if DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _screen_changed(screen: int) -> void:
	if screen == MatchHud.Screen.LOBBY:
		web_round.leave()
	if _last_overlay == MatchHud.Screen.PAUSE and screen!=MatchHud.Screen.PAUSE:
		preferences.cancel()
	if screen==MatchHud.Screen.PAUSE:
		preferences.begin()
	match_state.scroll_queue.clear()
	_last_overlay = screen
	if screen not in [MatchHud.Screen.GAME, MatchHud.Screen.RESPAWN]:
		_show_map(false)
	_scoreboard_tick = 0.0
	_close_wheel()
	match_state.player.set_controls_enabled(screen == MatchHud.Screen.GAME and match_state.state != DemoMatch.State.RESULTS)
	get_tree().paused = not match_state.replica and screen in [MatchHud.Screen.PAUSE, MatchHud.Screen.LEAVE_CONFIRM, MatchHud.Screen.LOBBY, MatchHud.Screen.RESULTS]
	_sync_cursor_mode()


func _close_wheel() -> void:
	if wheel.is_open:
		wheel.close()
		match_state.wheel_open = false
		match_state.player._fire_blocked_until_release = Input.is_action_pressed(&"fire")


func _queue_drop(index: int, single: bool) -> void:
	match_state.request_stack_drop(index, single)


func website_language_changed() -> void:
	preferences.applied.language = ArenaText.current
	preferences.draft.language = ArenaText.current
	preferences._select(preferences.page)
	refresh_keys()
	language_changed()


func language_changed() -> void:
	preferences.refresh_match_info()
	_inventory_dirty = true
	_scoreboard_tick = 0.0
	if not match_state.replica and match_state.local_callsign.is_empty():
		match_state.player.callsign = ArenaText.t("Bạn")
	hud.reports.retranslate()
	for view in find_children("*","Control",true,false):
		view.queue_redraw()


func _inventory_updated() -> void:
	_inventory_dirty = true


func _start() -> void:
	if match_state.state == DemoMatch.State.COUNTDOWN and match_state.countdown == match_state.countdown_seconds:
		hud.show_screen(MatchHud.Screen.GAME)
	else:
		_restart()


func _enter_web() -> void:
	if web_round.is_online():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://game/network/local_session.tscn")
	else:
		match_state.local_callsign = web_round.local_name()
		if not match_state.local_callsign.is_empty():
			match_state.player.callsign = match_state.local_callsign
		hud.show_screen(MatchHud.Screen.GAME)


func _restart() -> void:
	if match_state.replica:
		match_state.rematch_requested.emit()
		return
	get_tree().set_meta(&"rematch", true)
	get_tree().paused = false
	get_tree().reload_current_scene()


func _back_to_lobby() -> void:
	hud.show_screen(MatchHud.Screen.LOBBY)


func _empty_notice() -> void:
	OutpostAudio.play_ui(self, &"ui_error_deny", 0.02, -2.5)
	var label := Label.new()
	label.text = ArenaText.t("Không có vật phẩm")
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", preload("res://game/ui/field_hud.gd").BOLD)
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_color_override("font_outline_color", Color("#061321db"))
	add_child(label)
	_notices.append(label)
	var tween := label.create_tween()
	tween.tween_method(func(age: float):
		var p := match_state.player.get_global_transform_with_canvas().origin
		var rank := _notices.size() - 1 - _notices.find(label)
		var canvas := get_viewport().get_visible_rect().size
		var inset := 98.0 * hud.instruments.get_global_transform_with_canvas().y.length()
		var pos := p - Vector2(label.size.x / 2, 48 + rank * 21)
		var rise := 26.0
		if absf(p.x - canvas.x * 0.5) < 205 + label.size.x * 0.5:
			# Shorten the rise near the scoreboard. Never jump sideways mid-fade.
			if pos.y >= inset + 6.0:
				rise = minf(rise, pos.y - inset)
			else:
				pos.x = p.x + 35 if p.x < canvas.x * 0.5 else p.x - 35 - label.size.x
				pos.y = p.y - 16 - rank * 21
				rise = clampf(pos.y - inset, 6, 26)
		pos.y -= rise * age / 0.9
		label.position = pos.clamp(Vector2(4, 4), canvas - label.size - Vector2(4,4)).round()
		label.modulate.a = (1.0 - smoothstep(0.3, 0.9, age)) if match_state.player.alive else 0.0
	, 0.0, 0.9, 0.9)
	tween.tween_callback(func():
		_notices.erase(label)
		label.queue_free()
	)
