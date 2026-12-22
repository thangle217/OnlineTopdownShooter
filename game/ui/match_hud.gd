class_name MatchHud
extends Control

signal overlay_changed(screen: int)
signal reconnect_requested
signal spectate_requested(direction: int)
signal rematch_requested
signal results_back_requested
signal start_requested

enum Screen { GAME, SCOREBOARD, PAUSE, LEAVE_CONFIRM, LOBBY, RESPAWN, RESULTS }

const Style := preload("res://game/ui/hud_style.gd")
const Glyph := preload("res://game/ui/hud_icon.gd")
const TEAM_COLORS := [Color("#54dcff"), Color("#ff817d")]
const TABLE_HEADERS := ["NGƯỜI CHƠI", "K", "D", "CỜ", "CHUỖI", "TRẠNG THÁI"]
const Keys := preload("res://game/ui/bindings.gd")
var strip := preload("res://game/ui/charge_strip.gd").new()
var board_score := preload("res://game/ui/score_line.gd").new()
var board_clock := Label.new()
var respawn := preload("res://game/ui/respawn_panel.gd").new()
const HEADING := preload("res://assets/Chosen assets from raw assets and gen assets/UI/BeVietnamPro/BeVietnamPro-Bold.ttf")
var full_map := preload("res://game/ui/hud_minimap.gd").new()
var instruments := preload("res://game/ui/field_hud.gd").new()
var reports := preload("res://game/ui/match_events.gd").new()

@onready var minimap = %Minimap

var screen := Screen.GAME
var _tab_index := 0
var _disconnected := false
var _score_summary := ""
var _objective_summary := ""
var _clock := ""
var _equipped := -1
var _items: Array[ItemDefinition] = [null, null, null, null, null]
var _flag_keys := ["", ""]
@onready var _slots: Array[PanelContainer] = [%Slot1, %Slot2, %Slot3, %Slot4, %Slot5]


func _ready() -> void:
	for state: Label in [%BlueState, %RedState]:
		state.add_theme_font_override(&"font", HEADING)
	_build_loadout()
	for widget in [instruments, reports]:
		widget.mouse_filter = Control.MOUSE_FILTER_IGNORE
		%InGame.add_child(widget)
		widget.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	%InGame.move_child(instruments, 0)
	full_map.name = "FullMap"
	full_map.overview = true
	full_map.clip_contents = true
	full_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full_map.hide()
	%InGame.add_child(full_map)
	%InGame.move_child(full_map, 0)
	%InGame.resized.connect(layout_map)
	instruments.name_label = %EquippedName
	%EquippedName.add_theme_font_override(&"font", HEADING)
	var prompt_style := StyleBoxFlat.new()
	prompt_style.set_corner_radius_all(6)
	prompt_style.set_content_margin_all(4)
	prompt_style.content_margin_right = 9
	prompt_style.bg_color = Color("#09162536")
	prompt_style.set_border_width_all(1)
	prompt_style.border_color = Color("#b2dcff26")
	%PickupPrompt.add_theme_stylebox_override("panel", prompt_style)
	%PickupLabel.add_theme_font_size_override("font_size", 12)
	%PickupLabel.add_theme_constant_override("outline_size", 3)
	%PickupLabel.add_theme_color_override("font_outline_color", Color("#041222bb"))
	var cap := StyleBoxFlat.new()
	cap.set_corner_radius_all(4)
	cap.bg_color = Color("#12344cc9")
	cap.border_color = Color("#8ee5ffb0")
	cap.set_border_width_all(1)
	%PromptKey.add_theme_stylebox_override("normal", cap)
	%PromptKey.add_theme_color_override("font_color", TEAM_COLORS[0].lightened(0.45))
	%PromptKey.add_theme_font_override("font", HEADING)
	%PromptKey.add_theme_font_size_override("font_size", 13)
	var north := Label.new()
	north.text = "N"
	north.add_theme_font_size_override("font_size", 10)
	north.add_theme_font_override("font", HEADING)
	north.position = Vector2(5, 2)
	north.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.add_child(north)
	var objective := StyleBoxFlat.new()
	objective.bg_color = Color("#0817238f")
	objective.set_content_margin_all(9)
	objective.border_width_left = 3
	objective.border_color = Color("#ffdb81")
	%FlagStatus.add_theme_stylebox_override("panel", objective)
	for line: Label in [%FlagStatusText, %FlagAlert]:
		line.add_theme_constant_override("outline_size", 2)
		line.add_theme_color_override("font_outline_color", Color("#041021cb"))
	var map_border := StyleBoxFlat.new()
	map_border.set_content_margin_all(5)
	map_border.set_corner_radius_all(9)
	map_border.bg_color = Color("#0918211c")
	map_border.border_color = Color("#b4dbea60")
	map_border.set_border_width_all(1)
	$InGame/MinimapPanel.add_theme_stylebox_override("panel", map_border)
	strip.name = "Reward"
	%InGame.add_child(strip)
	strip.set_anchors_preset(PRESET_CENTER_BOTTOM)
	strip.position = Vector2(size.x/2,size.y-125)
	var rows := $Overlays/Scoreboard/Rows
	board_score.mouse_filter = MOUSE_FILTER_IGNORE
	board_score.custom_minimum_size = Vector2(305,32)
	var header := HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation",18)
	header.add_child(board_score)
	board_clock.add_theme_font_override("font",HEADING)
	board_clock.add_theme_font_size_override("font_size",17)
	header.add_child(board_clock)
	rows.add_child(header)
	rows.move_child(header,0)
	for grid: GridContainer in [%BlueGrid,%RedGrid]:
		grid.columns = TABLE_HEADERS.size()
		grid.add_theme_constant_override("v_separation",10)
		grid.add_theme_constant_override("h_separation",5)
	%SummaryDetail.add_theme_font_size_override("font_size",14)
	%SummaryDetail.add_theme_constant_override("line_spacing",8)
	respawn.setup(%Respawn)
	for button in %Overlays.find_children("*","Button",true,false):
		button.focus_mode = Control.FOCUS_NONE
	%Resume.pressed.connect(func():show_screen(Screen.RESPAWN if is_instance_valid(instruments.subject) and not instruments.subject.alive and instruments.subject.deaths > 0 else Screen.GAME))
	%Leave.pressed.connect(show_screen.bind(Screen.LEAVE_CONFIRM))
	%Stay.pressed.connect(show_screen.bind(Screen.PAUSE))
	%ConfirmLeave.pressed.connect(show_screen.bind(Screen.LOBBY))
	%Settings.toggled.connect(%SettingsPanel.set_visible)
	%Reconnect.pressed.connect(func(): reconnect_requested.emit())
	%SpectatePrevious.pressed.connect(func(): spectate_requested.emit(-1))
	%SpectateNext.pressed.connect(func(): spectate_requested.emit(1))
	%Rematch.pressed.connect(func(): rematch_requested.emit())
	%Back.pressed.connect(func(): results_back_requested.emit())
	%PlayAgain.pressed.connect(func(): start_requested.emit())
	%TabScoreboard.pressed.connect(_select_tab.bind(0))
	%TabMatch.pressed.connect(_select_tab.bind(1))
	%TabObjectives.pressed.connect(_select_tab.bind(2))
	set_scoreboard([], [])
	set_match(-1, -1, -1.0)
	_select_tab(0)


func layout_map() -> void:
	var area: Vector2 = %InGame.size
	var world := full_map.arena_size
	full_map.visible_world_width = world.x
	full_map.size = world * minf(area.x * 0.94 / world.x, area.y * 0.88 / world.y)
	full_map.position = (area - full_map.size) * 0.5


func show_screen(next: Screen) -> void:
	screen = next
	%Overlays.visible = next != Screen.GAME
	%InGame.visible = next not in [Screen.RESULTS, Screen.LOBBY]
	%Scoreboard.visible = next == Screen.SCOREBOARD
	%Pause.visible = next == Screen.PAUSE
	%LeaveConfirm.visible = next == Screen.LEAVE_CONFIRM
	%Lobby.visible = next == Screen.LOBBY
	%Respawn.visible = next == Screen.RESPAWN
	%Results.visible = next == Screen.RESULTS
	%Connection.visible = next == Screen.RESPAWN and _disconnected
	$Overlays/Scrim.color.a = .23 if next == Screen.RESPAWN else .66
	if next == Screen.SCOREBOARD:
		_select_tab(0)
	if next != Screen.GAME and not reports.reduce_motion:
		var view: Control = [%InGame, %Scoreboard, %Pause, %LeaveConfirm, %Lobby, %Respawn, %Results][next]
		Style.emphasize(view)
	overlay_changed.emit(next)


func set_round_info(left: float, tier: int, pawn: DemoPawn) -> void:
	instruments.update_values(left, tier, pawn)
	strip.visible = pawn.alive and screen==Screen.GAME
	strip.position = Vector2(roundf(size.x*.5),$InGame/Loadout.position.y-13)
	strip.observe(pawn)



func report_event(event: Dictionary) -> void:
	if event.kind == &"reward" and event.local and event.id > reports.last_id:
		strip.spend()
	reports.report(event)
	if event.kind == &"score":
		instruments.score_flash[event.team] = 1.0


func set_target(health: int, maximum: int) -> void:
	%Target.show()
	%Target.text = "Dummy  %d / %d HP" % [health, maximum] if health > 0 else "Dummy  ·  Recovering"


func set_match(blue_score: int, red_score: int, seconds_left: float) -> void:
	$InGame/MatchBanner.set_points(blue_score, red_score)
	_clock = format_seconds(seconds_left)
	board_clock.text = _clock
	board_score.set_points(blue_score,red_score)
	_score_summary = "XANH   %d  –  %d   ĐỎ" % [blue_score, red_score] if blue_score >= 0 else "XANH   —  –  —   ĐỎ"
	_refresh_summary()


func set_health(value: int, maximum: int, effects: String = "") -> void:
	%Health.text = "HP  %d" % value if maximum > 0 else "HP  —"
	%HealthBar.max_value = maxi(maximum, 1)
	%HealthBar.value = maxi(value, 0)
	%Effects.text = effects
	%Effects.visible = not effects.is_empty()


func set_pickup_prompt(weapon_name: String, slot: int, replacing := false) -> void:
	var verb := "Đổi" if replacing else "Nhặt"
	set_interact_prompt("F  ·  %s %s  ·  Ô %d" % [verb, weapon_name, slot] if not weapon_name.is_empty() else "")


func _build_loadout() -> void:
	for index in _slots.size():
		var rows := _slots[index].get_node("Rows") as VBoxContainer
		if index >= 2:
			var art := TextureRect.new()
			art.name = "ItemArt"
			art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			art.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rows.add_child(art)
			rows.move_child(art, 1)
		rows.get_node("Slot%dCount" % (index + 1)).add_theme_font_size_override(&"font_size", 11)
		var marker := ColorRect.new()
		marker.name = "Selected"
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.color = Color.WHITE
		rows.get_node("Key").add_child(marker)
		marker.set_anchors_preset(Control.PRESET_CENTER_TOP)
		marker.offset_left = -11
		marker.offset_right = 11
		marker.offset_top = -5
		marker.offset_bottom = -2
		_style_slot(index)


func _style_slot(index: int) -> void:
	var active := index == _equipped
	var panel := _slots[index]
	var item := _items[index]
	var rows := panel.get_node("Rows")
	var tint := Style.tint(item)
	panel.add_theme_stylebox_override(&"panel", Style.slot_style(item, active))
	var marker: ColorRect = rows.get_node("Key/Selected")
	marker.visible = active
	var key: Label = rows.get_node("Key")
	key.add_theme_color_override(&"font_color", Color.WHITE if active else tint)
	var quantity: Label = rows.get_node("Slot%dCount" % (index + 1))
	quantity.add_theme_color_override(&"font_color", tint)
	var art: TextureRect = rows.get_node("Slot%dIcon" % (index + 1) if index < 2 else "ItemArt")
	art.texture = item.inventory_icon if item != null else null
	art.modulate = item.art_tint if item is GrenadeDefinition else Color.WHITE
	art.custom_minimum_size = Vector2(32, 32)
	art.visible = art.texture != null
	rows.get_node("Icon").visible = not art.visible
	if not item:
		quantity.text = ""


func set_slot(index: int, item: ItemDefinition, count := 0) -> void:
	if _items[index] != item:
		_items[index] = item
		_style_slot(index)
		Style.emphasize(_slots[index])
	if index >= 2:
		var quantity: Label = _slots[index].get_node("Rows/Slot%dCount" % (index + 1))
		quantity.text = "×%d" % count if count > 0 and index > 2 else ""


func set_gun_ammo(slot: int, magazine: int, reserve: int) -> void:
	var counter: Label = %Slot1Count if slot == 0 else %Slot2Count
	counter.text = str(magazine) if magazine >= 0 else ""
	if not is_instance_valid(instruments.subject) and magazine >= 0:
		counter.text += " / %d" % reserve


func set_equipped_slot(slot: int) -> void:
	var before := _equipped
	_equipped = slot
	if before != slot:
		if before >= 0:
			_style_slot(before)
		_style_slot(slot)
		Style.emphasize(_slots[slot])
	var item := _items[slot]
	var title := Style.item_name(item)
	if title != %EquippedName.text:
		%EquippedName.text = title
		Style.emphasize(%EquippedName)
	%EquippedName.add_theme_color_override(&"font_color", Style.tint(item))


func set_reload(remaining: float, duration: float, player_center := Vector2.INF) -> void:
	var active := duration > 0.0 and remaining > 0.0
	Style.reveal(%Reload, active)
	if active:
		if player_center.is_finite():
			var center := player_center - Vector2(0, 96)
			var flag_strip: Control = $InGame/FlagStrip
			var strip_bounds := flag_strip.get_rect().grow(29.0)
			strip_bounds = strip_bounds.merge(Rect2(size.x * 0.5 - 166, 0, 332, 135))
			var minimum_y := 30.0
			if center.x >= strip_bounds.position.x and center.x <= strip_bounds.end.x:
				minimum_y = strip_bounds.end.y
			center.y = maxf(center.y, minimum_y)
			if player_center.y - center.y < 58:
				# At the top limit keep the actor clear even when there is no space overhead.
				var side := -1.0 if player_center.x < size.x * 0.5 else 1.0
				if player_center.x < 120.0 or player_center.x > size.x - 120:
					side *= -1
				center = player_center + Vector2(side * 82, -78 if player_center.y > 115 else -32)
				if strip_bounds.has_point(center) or (absf(center.x - size.x * 0.5) < 135 and center.y < 80):
					center.x = strip_bounds.end.x if player_center.x >= size.x * 0.5 else strip_bounds.position.x
					if absf(center.x - player_center.x) < 58:
						center.x = strip_bounds.position.x if side > 0.0 else strip_bounds.end.x
			%Reload.position = center.clamp(Vector2(30, 30), size - Vector2(30, 30)) - %Reload.size / 2.0
		%Ring.set_remaining(remaining / duration)
		%ReloadTime.text = "%.1f s" % (ceilf(remaining * 10.0) / 10.0)


func set_mission(held: DemoFlag, local_team: int, stolen: bool) -> void:
	var message := "Hãy cướp cờ của đội bạn và mang về căn cứ!!"
	if held != null:
		message = "Mang cờ về căn cứ để bảo vệ!!" if held.team == local_team else "Hãy mang cờ kẻ địch về căn cứ!!"
	if %FlagStatusText.text != message:
		%FlagStatusText.text = message
		Style.emphasize(%FlagStatusText)
	Style.reveal(%FlagAlert, stolen)
	var details: String = message + ("\n" + %FlagAlert.text if stolen else "")
	if details != _objective_summary:
		_objective_summary = details
		_refresh_summary()


func show_flag(flag: DemoFlag, pawn: DemoPawn, capture_point: Vector2) -> void:
	var state_text := "Tại bia"
	var destination := flag.global_position
	var carrier_team := -1
	if flag.state == DemoFlag.State.DROPPED:
		state_text = "Đã rơi"
	elif flag.state == DemoFlag.State.CARRIED:
		carrier_team = flag.carrier.team_id
		if flag.carrier == pawn:
			state_text = "Bạn giữ"
			destination = flag.base_point if flag.team == pawn.team_id else capture_point
		else:
			state_text = "Thu hồi" if carrier_team == flag.team else "Bị cướp"
	minimap.set_flag_position(flag.team, flag.global_position, carrier_team, flag.carrier == pawn)
	if full_map.visible:
		full_map.set_flag_position(flag.team, flag.global_position, carrier_team, flag.carrier == pawn)
	set_flag_direction(flag.team, destination - pawn.global_position)
	var key := "%d/%s" % [flag.state, state_text]
	if _flag_keys[flag.team] != key:
		var label: Label = %BlueState if flag.team == 0 else %RedState
		label.text = state_text
		if not _flag_keys[flag.team].is_empty():
			instruments.flag_flash[flag.team] = 1.0
			if not instruments.reduce_motion:
				Style.emphasize(%Blue if flag.team == 0 else %Red)
		_flag_keys[flag.team] = key


func set_objectives(flag_status: String, boss_status: String, tank_status: String, loot_phase: String) -> void:
	%FlagStatusText.text = flag_status
	%FlagStatus.visible = not flag_status.is_empty()
	%BossStatusText.text = boss_status
	%BossStatus.visible = not boss_status.is_empty()
	%TankStatusText.text = tank_status
	%TankStatus.visible = not tank_status.is_empty()
	%LootText.text = loot_phase
	%LootPhase.visible = not loot_phase.is_empty()
	var active := PackedStringArray()
	for status in [flag_status, boss_status, tank_status, loot_phase]:
		if not status.is_empty():
			active.append(status)
	_objective_summary = "\n".join(active) if not active.is_empty() else "Chưa có mục tiêu"
	_refresh_summary()


func set_flag_direction(team: int, offset: Vector2) -> void:
	var chip: PanelContainer = %Blue if team == 0 else %Red
	var arrow: Control = %BlueArrow if team == 0 else %RedArrow
	# Reserve both slots, including when the pawn is exactly at the target.
	chip.visible = offset.is_finite()
	if chip.visible:
		arrow.set(&"direction", offset.normalized())


func set_capture(progress: float) -> void:
	%Capture.visible = progress >= 0.0
	reports.medal.position.x = 215. if %Capture.visible else 0.
	%CaptureText.text = "ĐANG NỘP CỜ    %.1f s" % ((1.0 - progress) * 5.0)
	%CaptureBar.value = clampf(progress, 0.0, 1.0) * 100.0


func set_kill_feed(entries: PackedStringArray) -> void:
	%Eliminations.visible = not entries.is_empty()
	%KillFeed.text = "\n".join(entries)


func set_scoreboard(blue_rows: Array, red_rows: Array) -> void:
	_fill_team(%BlueGrid, blue_rows)
	_fill_team(%RedGrid, red_rows)


func set_respawn(seconds_left: float, disconnected: bool, spectating: String) -> void:
	%RespawnTime.text = format_seconds(seconds_left)
	_disconnected = disconnected
	%Connection.visible = screen == Screen.RESPAWN and disconnected
	%SpectateLabel.text = spectating
	%SpectatePrevious.hide()
	%SpectateNext.hide()


func set_results(title: String, blue_score: int, red_score: int, blue_names: PackedStringArray, red_names: PackedStringArray) -> void:
	%ResultTitle.text = title
	var title_color: Color = {"Victory": TEAM_COLORS[0], "Defeat": TEAM_COLORS[1], "Đội xanh thắng": TEAM_COLORS[0], "Đội đỏ thắng": TEAM_COLORS[1]}.get(title, Color.WHITE)
	%ResultTitle.add_theme_color_override(&"font_color", title_color)
	%ResultScore.text = "%d  –  %d" % [blue_score, red_score]
	%ResultBlue.text = "▪  " + "\n▪  ".join(blue_names)
	%ResultRed.text = "▪  " + "\n▪  ".join(red_names)


func _fill_team(grid: GridContainer, rows: Array) -> void:
	for item in grid.get_children():
		grid.remove_child(item)
		item.queue_free()
	_add_table_row(grid, TABLE_HEADERS, true)
	for index in mini(rows.size(), 5):
		_add_table_row(grid, rows[index], false)


func _add_table_row(grid: GridContainer, values: Array, header: bool) -> void:
	for column in TABLE_HEADERS.size():
		var cell := Label.new()
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.text = str(values[column]) if column < values.size() else "—"
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if column == 0 else HORIZONTAL_ALIGNMENT_CENTER
		cell.custom_minimum_size.x = [98,28,28,33,51,103][column]
		if column == 0:
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cell.add_theme_font_size_override(&"font_size", 11 if header else 14)
		if not header and column == 5:
			cell.add_theme_color_override(&"font_color",Color("#f8ca87") if cell.text!="Đang chơi" else Color("#92b0c2"))
		if not header and values[0] == "Bạn":
			cell.add_theme_color_override(&"font_color", Color("#91eaff"))
		if header:
			cell.add_theme_color_override(&"font_color", Color("#a0b9c5"))
		grid.add_child(cell)


func _select_tab(index: int) -> void:
	_tab_index = index
	%TabScoreboard.set_pressed_no_signal(index == 0)
	%TabMatch.set_pressed_no_signal(index == 1)
	%TabObjectives.set_pressed_no_signal(index == 2)
	%Tables.visible = index == 0
	%Summary.visible = index != 0
	_refresh_summary()


func _refresh_summary() -> void:
	%SummaryTitle.text = _score_summary if _tab_index == 1 else "MỤC TIÊU"
	if _tab_index == 1:
		%SummaryDetail.text = "DIỄN BIẾN GẦN ĐÂY\n\n" + ("\n".join(reports.history) if reports.history.size() else "Chưa có sự kiện.")
	else:
		%SummaryDetail.text = _objective_summary + "\n\nĐội đầu tiên ghi 5 điểm sẽ thắng. Hết giờ, đội nhiều điểm hơn thắng.\nLấy cờ địch, đứng yên ở vòng tròn đội mình và giữ %s trong 5 giây.\nMang cờ nhà bị rơi về chạm bia để bảo vệ.\n\n%s   Bản đồ      ·      %s   Thả cờ      ·      %s   Nhận thưởng khi đủ 5 nấc" % [Keys.label("interact"),Keys.label("toggle_full_map"),Keys.label("drop_flag"),Keys.label("claim_reward")]


static func format_seconds(seconds: float) -> String:
	if seconds < 0.0:
		return "--:--"
	var whole := ceili(seconds)
	@warning_ignore("integer_division")
	return "%02d:%02d" % [whole / 60, whole % 60]


func set_interact_prompt(message: String) -> void:
	%PickupPrompt.visible = not message.is_empty()
	if message.is_empty() or message == %PickupPrompt.get_meta(&"last", ""):
		return
	%PickupPrompt.set_meta(&"last", message)
	var parts := message.split("  ·  ", true, 1)
	var keyed := parts.size() > 1 and parts[0] in ["F", "G", "GIỮ F"]
	%PromptKey.visible = keyed
	var binding := Keys.label("drop_flag" if parts[0] == "G" else "interact")
	%PromptKey.text = ("GIỮ " if parts[0] == "GIỮ F" else "") + binding if keyed else ""
	%PromptKey.custom_minimum_size.x = 48 if parts[0] == "GIỮ F" else 20
	%PickupLabel.text = parts[1] if keyed else message
	_center_prompt.call_deferred()


func _center_prompt() -> void:
	var half_width := ceilf(%PickupPrompt.get_combined_minimum_size().x / 2.0)
	%PickupPrompt.offset_left = -half_width
	%PickupPrompt.offset_right = half_width
