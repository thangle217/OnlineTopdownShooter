class_name MatchHud
extends Control

signal overlay_changed(screen: int)
signal reconnect_requested
signal spectate_requested(direction: int)
signal rematch_requested
signal results_back_requested
signal start_requested

enum Screen { GAME, SCOREBOARD, PAUSE, LEAVE_CONFIRM, LOBBY, RESPAWN, RESULTS }

const TEAM_COLORS := [Color("#54dcff"), Color("#ff817d")]
const TABLE_HEADERS := ["PLAYER", "K", "D", "CAPS", "RTT"]

@onready var minimap = %Minimap

var screen := Screen.GAME
var _tab_index := 0
var _disconnected := false
var _score_summary := ""
var _objective_summary := ""
var _clock := ""


func _ready() -> void:
	%Resume.pressed.connect(show_screen.bind(Screen.GAME))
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
	%Volume.value_changed.connect(_set_audio_volume)
	%Fullscreen.toggled.connect(_set_fullscreen)
	var volume_percent := AudioServer.get_bus_volume_linear(0) * 100.0
	%Volume.set_value_no_signal(volume_percent)
	%VolumeText.text = "%d%%" % roundi(volume_percent)
	_sync_fullscreen()
	set_scoreboard([], [])
	set_match(-1, -1, -1.0)
	_select_tab(0)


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
	if next == Screen.PAUSE:
		_sync_fullscreen()
	overlay_changed.emit(next)


func set_demo_label(is_demo: bool) -> void:
	%ModeLabel.text = "OUTPOST  /  UI DEMO" if is_demo else "OUTPOST  /  PLAYTEST"


func set_target(health: int, maximum: int) -> void:
	%Target.text = "Dummy  %d / %d HP" % [health, maximum] if health > 0 else "Dummy  ·  Recovering"


func set_match(blue_score: int, red_score: int, seconds_left: float) -> void:
	%Score.text = "—  :  —" if blue_score < 0 else "%d  –  %d" % [blue_score, red_score]
	_clock = format_seconds(seconds_left)
	%MatchClock.text = _clock
	_score_summary = "BLUE   %s   RED" % %Score.text
	_refresh_summary()


func set_health(value: int, maximum: int, effects: String = "") -> void:
	%Health.text = "HP  %d" % value if maximum > 0 else "HP  —"
	%HealthBar.max_value = maxi(maximum, 1)
	%HealthBar.value = maxi(value, 0)
	%Effects.text = effects
	%Effects.visible = not effects.is_empty()


func set_pickup_prompt(weapon_name: String, slot: int) -> void:
	%PickupPrompt.visible = not weapon_name.is_empty()
	if %PickupPrompt.visible:
		%PickupLabel.text = "F   ·   %s   ·   Ô %d" % [weapon_name, slot]


func set_gun_icon(slot: int, texture: Texture2D) -> void:
	var icon: TextureRect = %Slot1Icon if slot == 0 else %Slot2Icon
	icon.texture = texture


func set_gun_ammo(slot: int, magazine: int, reserve: int) -> void:
	var counter: Label = %Slot1Count if slot == 0 else %Slot2Count
	counter.text = "%d / %d" % [magazine, reserve] if magazine >= 0 else "— / —"


func set_equipped_slot(slot: int, display_name: String) -> void:
	var panels: Array[PanelContainer] = [%Slot1, %Slot2, %Slot3, %Slot4, %Slot5]
	for index in panels.size():
		panels[index].theme_type_variation = &"ActiveSlot" if index == slot else &"Slot"
	%EquippedName.text = display_name


func set_reload(remaining: float, duration: float) -> void:
	%Reload.visible = duration > 0.0 and remaining > 0.0
	if %Reload.visible:
		%Ring.set_remaining(remaining / duration)
		%ReloadTime.text = "%.1f s" % (ceilf(remaining * 10.0) / 10.0)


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
	_objective_summary = "\n".join(active) if not active.is_empty() else "No active match objectives"
	_refresh_summary()


func set_flag_direction(team: int, offset: Vector2) -> void:
	var chip: PanelContainer = %Blue if team == 0 else %Red
	var arrow: Control = %BlueArrow if team == 0 else %RedArrow
	chip.visible = offset.is_finite() and not offset.is_zero_approx()
	if chip.visible:
		arrow.set(&"direction", offset.normalized())


func set_capture(progress: float) -> void:
	%Capture.visible = progress >= 0.0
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
		cell.custom_minimum_size.x = 90.0 if column == 0 else 38.0
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cell.add_theme_font_size_override(&"font_size", 12 if header else 15)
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
	%SummaryTitle.text = _score_summary if _tab_index == 1 else "OBJECTIVES"
	%SummaryDetail.text = _clock if _tab_index == 1 else _objective_summary


func _set_audio_volume(value: float) -> void:
	AudioServer.set_bus_volume_linear(0, value / 100.0)
	%VolumeText.text = "%d%%" % roundi(value)


func _sync_fullscreen() -> void:
	%Fullscreen.set_pressed_no_signal(get_window().mode == Window.MODE_FULLSCREEN)


func _set_fullscreen(active: bool) -> void:
	get_window().mode = Window.MODE_FULLSCREEN if active else Window.MODE_WINDOWED


static func format_seconds(seconds: float) -> String:
	if seconds < 0.0:
		return "--:--"
	var whole := ceili(seconds)
	@warning_ignore("integer_division")
	return "%02d:%02d" % [whole / 60, whole % 60]


func set_interact_prompt(message: String) -> void:
	%PickupPrompt.visible = not message.is_empty()
	%PickupLabel.text = message


func set_extra_slot(slot: int, item: ItemDefinition, count: int) -> void:
	var container: Control = get_node("InGame/Loadout/Slots/Slot%d/Rows" % slot)
	var quantity: Label = container.get_node("Slot%dCount" % slot)
	quantity.text = "%d" % count if count > 0 else "—"
	var glyph := container.get_node("Icon") as Control
	var art := container.get_node_or_null("ItemArt") as TextureRect
	if art == null:
		art = TextureRect.new()
		art.name = "ItemArt"
		art.custom_minimum_size = glyph.custom_minimum_size
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		container.add_child(art)
		container.move_child(art, glyph.get_index())
	art.texture = item.inventory_icon if item != null else null
	art.modulate = (item as GrenadeDefinition).art_tint if item is GrenadeDefinition else Color.WHITE
	art.visible = art.texture != null
	glyph.visible = not art.visible
