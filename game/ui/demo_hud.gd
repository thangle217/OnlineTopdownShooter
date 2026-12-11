extends CanvasLayer

@onready var match_state: DemoMatch = get_parent()
@onready var hud: MatchHud = $MatchHUD
@onready var wheel: ItemWheel = $ItemWheel
@onready var countdown_label: Label = $Countdown

var _last_screen_state := -1
var _inventory_dirty := true
var _scoreboard_tick := 0.0


func _ready() -> void:
	call_deferred(&"_bind_match")


func _bind_match() -> void:
	hud.minimap.bind_arena(match_state.arena)
	hud.set_demo_label(false)
	hud.get_node("%Target").hide()
	_set_topline()
	match_state.player.inventory_changed.connect(_inventory_updated)
	hud.overlay_changed.connect(_screen_changed)
	hud.rematch_requested.connect(_restart)
	hud.start_requested.connect(_restart)
	hud.results_back_requested.connect(_back_to_lobby)
	wheel.chosen.connect(match_state.player.select_stack)
	wheel.dropped.connect(_queue_drop)


func _process(delta: float) -> void:
	var pawn := match_state.player
	countdown_label.visible = match_state.state == DemoMatch.State.COUNTDOWN and hud.screen == MatchHud.Screen.GAME
	countdown_label.text = "TRẬN BẮT ĐẦU SAU  %d" % ceili(match_state.countdown)
	if match_state.state != _last_screen_state:
		_last_screen_state = match_state.state
		if match_state.state == DemoMatch.State.RESULTS:
			var title := "Hòa" if match_state.winner == -1 else ("Đội xanh thắng" if match_state.winner == 0 else "Đội đỏ thắng")
			hud.set_results(title, match_state.scores[0], match_state.scores[1], ["Bạn"], ["Bot đỏ"])
			hud.show_screen(MatchHud.Screen.RESULTS)
	if match_state.state == DemoMatch.State.PLAYING:
		if not pawn.alive:
			_close_wheel()
			if hud.screen == MatchHud.Screen.GAME:
				hud.show_screen(MatchHud.Screen.RESPAWN)
			hud.set_respawn(pawn.respawn_remaining, false, "Đội xanh")
		elif hud.screen == MatchHud.Screen.RESPAWN:
			hud.show_screen(MatchHud.Screen.GAME)
	if wheel.visible and pawn.equipped_box() != wheel.box:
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
	if _scoreboard_tick <= 0.0:
		_scoreboard_tick = 0.35
		var red := match_state.bot
		hud.set_scoreboard([["Bạn", pawn.kills, pawn.deaths, pawn.captures, "Local"]], [["Bot đỏ", red.kills, red.deaths, red.captures, "Local"]])


func _update_status(pawn: DemoPawn) -> void:
	hud.set_match(match_state.scores[0], match_state.scores[1], match_state.time_left)
	var effect := ""
	if pawn.spawn_protection > 0.0:
		effect = "BẢO HỘ  %.1f s" % pawn.spawn_protection
	elif pawn.base_team == pawn.team_id:
		effect = "KHÁNG SÁT THƯƠNG 20%"
	elif pawn.base_team >= 0:
		effect = "TỐC CHẠY −15%"
	hud.set_health(ceili(pawn.health), ceili(pawn.max_health), effect)
	hud.set_kill_feed(match_state._kills)
	var capture := match_state.capture_time[0]
	hud.set_capture(capture / DemoMatch.CAPTURE_SECONDS if capture > 0.0 else -1.0)
	hud.minimap.set_player_pose(pawn.global_position, pawn.visual.global_rotation + PI / 2.0)
	var status := PackedStringArray()
	for flag in match_state.flags:
		hud.minimap.set_flag_position(flag.team, flag.global_position)
		hud.set_flag_direction(flag.team, flag.global_position - pawn.global_position)
		var text := ["ở bia", "đang được mang", "đã rơi"][flag.state] as String
		status.append("%s %s" % ["Cờ xanh" if flag.team == 0 else "Cờ đỏ", text])
	hud.set_objectives("  ·  ".join(status), "", "", "Loot đặt sẵn  ·  %dA / %dA / %dB" % [match_state.phases[0], match_state.phases[1], match_state.center_phase])
	_update_prompt(pawn)


func _update_prompt(pawn: DemoPawn) -> void:
	if not pawn.alive or wheel.visible:
		hud.set_pickup_prompt("", 0)
		return
	var flag := match_state.carried_flag(pawn)
	if flag != null and flag.team != 0 and match_state.inside_capture(pawn):
		hud.set_interact_prompt("GIỮ F  ·  NỘP CỜ 5 s")
	elif is_instance_valid(match_state.player_flag_target):
		hud.set_interact_prompt("F  ·  NHẶT CỜ")
	elif is_instance_valid(match_state.player_drop_target):
		var item := match_state.player_drop_target.definition
		var slot := pawn.pickup_slot(item)
		if slot >= 0:
			hud.set_pickup_prompt(item.display_name, slot + 1)
		elif item is GunDefinition:
			hud.set_interact_prompt("%s  ·  CHỌN Ô 1 HOẶC 2 ĐỂ ĐỔI SÚNG" % item.display_name)
		else:
			hud.set_interact_prompt("%s  ·  HỘP ĐÃ ĐẦY" % item.display_name)
	elif flag != null:
		hud.set_interact_prompt("G  ·  THẢ CỜ")
	else:
		hud.set_pickup_prompt("", 0)


func _update_inventory(pawn: DemoPawn) -> void:
	var item := pawn.active_item()
	hud.set_equipped_slot(pawn.equipped_slot, item.display_name if item != null else "")
	for slot in 2:
		var gun := pawn.get_gun_in_slot(slot)
		hud.set_gun_icon(slot, gun.definition.inventory_icon if gun != null else null)
	hud.set_extra_slot(3, pawn.melee, 1 if pawn.melee != null else 0)
	hud.set_extra_slot(4, pawn.cards.selected_item(), pawn.cards.total())
	hud.set_extra_slot(5, pawn.grenades.selected_item(), pawn.grenades.total())
	wheel.queue_redraw()


func _update_guns(pawn: DemoPawn) -> void:
	for slot in 2:
		var gun := pawn.get_gun_in_slot(slot)
		hud.set_gun_ammo(slot, gun.magazine_ammo if gun != null else -1, gun.reserve_ammo if gun != null else -1)
	var equipped := pawn.equipped_gun
	if equipped != null and equipped.is_reloading():
		hud.set_reload(equipped.reload_timer.time_left, equipped.reload_timer.wait_time)
	else:
		hud.set_reload(0.0, 0.0)


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if wheel.visible and (key.keycode == KEY_ESCAPE or key.physical_keycode in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5]):
			_close_wheel()
			if key.keycode == KEY_ESCAPE:
				get_viewport().set_input_as_handled()
			return
		if key.keycode == KEY_ESCAPE:
			match hud.screen:
				MatchHud.Screen.GAME: hud.show_screen(MatchHud.Screen.PAUSE)
				MatchHud.Screen.PAUSE, MatchHud.Screen.SCOREBOARD: hud.show_screen(MatchHud.Screen.GAME)
				MatchHud.Screen.LEAVE_CONFIRM: hud.show_screen(MatchHud.Screen.PAUSE)
				_: return
			get_viewport().set_input_as_handled()
		elif key.keycode == KEY_TAB and hud.screen in [MatchHud.Screen.GAME, MatchHud.Screen.SCOREBOARD]:
			hud.show_screen(MatchHud.Screen.SCOREBOARD if hud.screen == MatchHud.Screen.GAME else MatchHud.Screen.GAME)
			get_viewport().set_input_as_handled()
		return

	var mouse := event as InputEventMouseButton
	if mouse == null:
		return
	if mouse.button_index == MOUSE_BUTTON_RIGHT and mouse.pressed and hud.screen == MatchHud.Screen.GAME and match_state.player.alive:
		var items := match_state.player.equipped_box()
		if wheel.visible:
			_close_wheel()
		elif items != null:
			wheel.open(items)
			match_state.wheel_open = true
			match_state.player.cancel_cast()
		get_viewport().set_input_as_handled()
	elif mouse.button_index == MOUSE_BUTTON_LEFT and wheel.visible:
		wheel.handle_button(mouse)
		get_viewport().set_input_as_handled()


func _screen_changed(screen: int) -> void:
	_close_wheel()
	match_state.player.set_controls_enabled(screen == MatchHud.Screen.GAME)
	get_tree().paused = screen in [MatchHud.Screen.PAUSE, MatchHud.Screen.LEAVE_CONFIRM, MatchHud.Screen.LOBBY, MatchHud.Screen.RESULTS]


func _close_wheel() -> void:
	if wheel.visible:
		wheel.close()
		match_state.wheel_open = false
		match_state.player._fire_blocked_until_release = Input.is_action_pressed(&"fire")


func _queue_drop(index: int, single: bool) -> void:
	match_state.request_stack_drop(index, single)


func _inventory_updated() -> void:
	_inventory_dirty = true


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _back_to_lobby() -> void:
	hud.show_screen(MatchHud.Screen.LOBBY)


func _set_topline() -> void:
	var banner: PanelContainer = hud.get_node("InGame/MatchBanner")
	banner.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	banner.get_node("Rows/MatchClock").hide()
	for team in ["Blue", "Red"]:
		var column: VBoxContainer = banner.get_node("Rows/Scoreline/" + team + "Team")
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		column.get_node("Rule").hide()
	banner.get_node("Rows/Scoreline/BlueTeam/Blue").text = "XANH"
	banner.get_node("Rows/Scoreline/RedTeam/Red").text = "ĐỎ"
