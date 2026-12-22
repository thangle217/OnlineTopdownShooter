extends ColorRect
## Local debugging only. No settings are persisted in the level or its resources.
const FONT := preload("res://assets/Chosen assets from raw assets and gen assets/UI/BeVietnamPro/BeVietnamPro-Medium.ttf")
const BOLD := preload("res://assets/Chosen assets from raw assets and gen assets/UI/BeVietnamPro/BeVietnamPro-Bold.ttf")
const CYAN := Color("#6ce2ff")
const GOLD := Color("#ffd58a")
const MUTED := Color("#99afc1")
const CATEGORIES := ["Tất cả", "Súng", "Thẻ", "Lựu đạn", "Cận chiến"]

var game: DemoMatch
var pawn: DemoPawn
var map := preload("res://game/dev/dev_map.gd").new()
var status := Label.new()
var clock := SpinBox.new()
var areas: Array[OptionButton] = []
var slot := OptionButton.new()
var items := VBoxContainer.new()
var _buttons: Array[Button] = []
var _playing := false
var _start_button: Button


func _panel(bg: Color, edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(7)
	box.set_content_margin_all(7)
	return box


func _label(parent: Control, value: String, ink := MUTED, points := 13) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_color_override("font_color", ink)
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_font_override("font", BOLD)
	parent.add_child(label)
	return label


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	parent.add_child(row)
	return row


func _button(parent: Control, value: String, action: Callable, ink := Color("#e2edf7")) -> Button:
	var button := Button.new()
	button.text = value
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_color_override("font_color", ink)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_stylebox_override("normal", _panel(Color("#14283a"), Color("#29445a")))
	button.add_theme_stylebox_override("hover", _panel(Color("#1b4356"), CYAN))
	button.add_theme_stylebox_override("pressed", _panel(Color("#215365"), CYAN))
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func setup(world: DemoMatch) -> void:
	hide()
	name = "Developer"
	process_mode = Node.PROCESS_MODE_ALWAYS
	game = world
	pawn = game.player
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	color = Color("#030813b8")
	theme = Theme.new()
	theme.default_font = FONT
	theme.default_font_size = 13
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	center.add_child(frame)
	var box := _panel(Color("#0a1522fa"), Color("#36556a"))
	box.set_content_margin_all(18)
	frame.add_theme_stylebox_override("panel", box)
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 10)
	frame.add_child(main)
	var top := _row(main)
	_label(top, "OUTPOST   /   DEV", CYAN, 19)
	_label(top, "    Trận đã tạm dừng    •    Chỉ áp dụng trong trận này").size_flags_horizontal = SIZE_EXPAND_FILL
	_button(top,"Tiếp tục    I / Esc",close,CYAN).size_flags_horizontal = SIZE_SHRINK_END
	var body := _row(main)
	body.add_theme_constant_override("separation",20)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation",8)
	body.add_child(left)
	_label(left,"01    DỊCH CHUYỂN     /     Bấm vào địa hình để tới đó", CYAN)
	left.add_child(map)
	map.setup(game)
	map.picked.connect(teleport)
	var quick := _row(left)
	_button(quick,"Cờ xanh",func(): teleport(game.flags[0].base_point),CYAN)
	_button(quick,"Cầu trên",func(): teleport(game.arena.get_node("Crossings/North").global_position))
	_button(quick,"Đảo boss",func(): teleport(game.arena.get_node("Objectives/BossSpawn").global_position + Vector2(0,520)),GOLD)
	_button(quick,"Cầu dưới",func(): teleport(game.arena.get_node("Crossings/South").global_position))
	_button(quick,"Cờ đỏ",func(): teleport(game.flags[1].base_point),Color.SALMON)
	_label(left,"02    TRẬN ĐẤU     /     Thời gian còn lại",CYAN)
	var time_row := _row(left)
	clock.min_value = 1
	clock.max_value = maxf(1,game.match_seconds)
	clock.suffix = "s"
	clock.custom_minimum_size.x = 110
	time_row.add_child(clock)
	_button(time_row,"Đặt giờ",func(): set_clock(clock.value))
	for sec in [300,120,10]:
		_button(time_row, MatchHud.format_seconds(sec), set_clock.bind(sec))
	_start_button = _button(time_row,"Bắt đầu ngay",_start,GOLD)
	var loot_row := _row(left)
	for i in 3:
		var option := OptionButton.new()
		areas.append(option)
		if i == 2:
			option.add_item("Giữa · Tự động")
		for j in (4 if i == 2 else 5):
			option.add_item("Giữa · %db" % j if i == 2 else "%s · Loot %d" % ["Xanh" if i == 0 else "Đỏ",j+1])
		option.item_selected.connect(_tier_changed.bind(i))
		option.size_flags_horizontal = SIZE_EXPAND_FILL
		loot_row.add_child(option)
	_button(loot_row,"Roll lại",reroll,GOLD)
	var tools := _row(left)
	_button(tools,"Hồi HP",heal)
	_button(tools,"Đầy đạn",refill)
	_button(tools,"Gọi lại Gorilla",spawn_boss,GOLD)
	_button(tools,"Boss 60%",_boss_health.bind(0.60))
	_button(tools,"Boss 30%",_boss_health.bind(0.30))
	var cheats := _row(left)
	for entry in [["Bất tử",_invincible],["Đóng băng bot",_freeze]]:
		var toggle := CheckBox.new()
		toggle.text = entry[0]
		toggle.toggled.connect(entry[1])
		cheats.add_child(toggle)
	_button(cheats,"Trả hai cờ",reset_flags)
	_button(cheats,"Xóa hiệu ứng khói",clear_smoke)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 370
	right.add_theme_constant_override("separation",8)
	body.add_child(right)
	_label(right,"03    TRANG BỊ     /     Chọn để dùng ngay",CYAN)
	var filters := _row(right)
	var category := OptionButton.new()
	for title in CATEGORIES:
		category.add_item(title)
	category.item_selected.connect(_filter)
	category.size_flags_horizontal = SIZE_EXPAND_FILL
	filters.add_child(category)
	slot.add_item("Súng · Ô 1")
	slot.add_item("Súng · Ô 2")
	slot.size_flags_horizontal = SIZE_EXPAND_FILL
	filters.add_child(slot)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	items.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(items)
	for item in game.loot_table.items:
		if not item: continue
		var button := _button(items, "  R%d    %s" % [item.drop_rank, item.display_name], grant.bind(item), ItemDrop.COLORS[item.drop_rank - 1])
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.icon = item.inventory_icon
		button.add_theme_constant_override("icon_max_width", 28)
		button.texture_filter = TEXTURE_FILTER_NEAREST
		button.custom_minimum_size.y = 44
		button.set_meta("category",game.loot_table.category(item)+1)
		button.tooltip_text = item.display_name
		_buttons.append(button)
	status.add_theme_color_override("font_color",GOLD)
	main.add_child(status)


func _filter(category: int) -> void:
	for button in _buttons:
		button.visible = category == 0 or button.get_meta("category") == category


func open() -> void:
	if not OS.is_debug_build() or game.state == DemoMatch.State.RESULTS:
		return
	_playing = game.state == DemoMatch.State.PLAYING
	_start_button.disabled = _playing
	get_tree().paused = true
	pawn.set_controls_enabled(false)
	clock.value = game.time_left
	slot.select(clampi(pawn.equipped_slot,0,1))
	_sync_areas()
	show()
	_note("Chọn vật phẩm để trang bị. Màu chữ biểu thị Drop Rank." if _playing else "Bấm Bắt đầu ngay để mở các công cụ trong trận.")


func close() -> void:
	hide()
	pawn._fire_blocked_until_release = Input.is_action_pressed(&"fire")
	pawn.set_controls_enabled(pawn.alive or game.state == DemoMatch.State.COUNTDOWN)
	get_tree().paused = false


func _note(value: String) -> void:
	status.text = value
	map.queue_redraw()


func _start() -> void:
	if game.state == DemoMatch.State.COUNTDOWN:
		game.countdown = 0
		game.start_round()
		_playing = true
		_start_button.disabled = true
		_note("Đã bắt đầu trận. Nhấn I để chơi tiếp.")


func _ready_for_edit() -> bool:
	if not _playing:
		_note("Bấm Bắt đầu ngay trước khi chỉnh trận.")
	return _playing


func teleport(point: Vector2) -> void:
	if not _ready_for_edit() or not pawn.alive:
		return
	var bounds := Rect2(Vector2.ZERO, map.arena_size).grow(-70.0)
	var chosen := Vector2.INF
	for radius in range(0, 601, 60):
		for i in (16 if radius > 0 else 1):
			var at := point + Vector2.from_angle(TAU*i/16.0)*radius
			if not bounds.has_point(game.arena.to_local(at)):
				continue
			if is_instance_valid(game.boss) and at.distance_to(game.boss.global_position) < 185:
				continue
			if game._spawn_is_clear(pawn,at):
				chosen = at
				break
		if chosen.is_finite(): break
	if not chosen.is_finite():
		_note("Điểm bị chặn. Chọn vị trí gần bờ hoặc lối đi.")
		return
	game._reset_capture(pawn.team_id,pawn)
	pawn.global_position = chosen
	pawn.velocity = Vector2.ZERO
	pawn._water_zones.clear()
	pawn.base_team = game._team_area_at(chosen)
	game._last_ground[pawn] = chosen
	for flag in game.flags:
		flag.sync_position()
	pawn.get_node("PreviewCamera").reset_smoothing()
	_note("Đã dịch chuyển đến (%d, %d)." % [chosen.x,chosen.y])


func _sync_areas() -> void:
	for team in 2:
		areas[team].select(game.phases[team])
	areas[2].select(game.dev_center_phase+1)


func _tier_changed(index: int, area: int) -> void:
	if not _ready_for_edit():
		_sync_areas()
		return
	if area == 2:
		game.dev_center_phase = index - 1
		game._update_center_phase()
	else:
		game.phases[area] = index
		game._report(&"loot",null,{"team":area,"tier":index+1,"manual":true})
	_note("Đã đổi phase. Bấm Roll lại nếu muốn thay ngay đồ trên bản đồ.")


func reroll() -> void:
	if not _ready_for_edit(): return
	if game.loot_mode == DemoMatch.LootMode.FIXED:
		_note("Đang dùng Fixed. Chọn Playtest hoặc Strict trên scene để roll đồ.")
		return
	for marker: ItemDropLocation in game.get_node("RandomLoot").find_children("*","Marker2D",true,false):
		if is_instance_valid(marker.current_drop):
			marker.current_drop.queue_free()
		marker._spawn()
	_note("Đã roll lại các điểm tự nhiên. Đồ người chơi và boss vẫn giữ nguyên.")


func set_clock(seconds: float) -> void:
	if not _ready_for_edit(): return
	clock.value = seconds
	game.time_left = clock.value
	game._update_center_phase()
	_note("Còn %s   •   Trung tâm phase %db" % [MatchHud.format_seconds(game.time_left),game.center_phase])


func spawn_boss() -> void:
	if not _ready_for_edit(): return
	if is_instance_valid(game.boss):
		game.boss.collision_layer = 0
		game.boss.queue_free()
		game.boss = null
		game.combat.boss = null
	game._spawn_boss()
	if not is_instance_valid(game.boss):
		_note("Tường băng chắn điểm xuất hiện. Gorilla sẽ ra khi băng tan." if game.boss_scene else "Cần gán Boss Scene trên scene trận đấu.")
		return
	_note("Gorilla đã xuất hiện ở đảo trung tâm.")


func _boss_health(fraction: float) -> void:
	if not _ready_for_edit(): return
	if not is_instance_valid(game.boss):
		spawn_boss()
		if not is_instance_valid(game.boss): return
	game.combat.boss.health = game.combat.boss.max_health * fraction
	_note("Gorilla còn %d%% máu." % roundi(fraction*100))


func grant(item: ItemDefinition) -> void:
	if not _ready_for_edit() or not pawn.alive: return
	if item is GunDefinition:
		var index := slot.selected
		var old := pawn.get_gun_in_slot(index)
		if old:
			old.holster()
			old.queue_free()
		pawn.guns[index] = pawn._make_gun(item)
		pawn.equip(index)
		pawn._refresh_equipment()
	else:
		var dest := pawn.pickup_slot(item)
		if dest < 0:
			_note("Hộp đã đầy. Hãy thả một stack trước.")
			return
		pawn.pick_up(ItemDrop.spawn(game.world_drops,pawn.global_position,item),game)
		pawn.equip(dest)
		var box := pawn.equipped_box()
		if box:
			for n in box.slots.size():
				if box.item_at(n) == item:
					pawn.select_stack(n)
					break
	_note("Đã trang bị %s   •   Ô %d" % [item.display_name,pawn.equipped_slot+1])


func heal() -> void:
	if not _ready_for_edit(): return
	if not pawn.alive:
		game._spawn(pawn,5.0)
	pawn.health = pawn.max_health
	_note("HP đầy.")


func refill() -> void:
	if not _ready_for_edit(): return
	for gun in pawn.guns:
		if gun:
			gun.reload_timer.stop()
			gun.magazine_ammo = gun.definition.magazine_size
			gun.reserve_ammo = gun.definition.starting_reserve
			gun._beam_ammo_fraction = 0
			gun.ammo_changed.emit()
	_note("Đã nạp đầy băng và đạn dự phòng.")


func _invincible(on: bool) -> void:
	pawn.dev_invincible = on
	_note("Bất tử đã " + ("bật" if on else "tắt"))


func _freeze(on: bool) -> void:
	game.dev_freeze_bots = on
	if on:
		for bot in game.bots:
			if is_instance_valid(bot.equipped_gun):
				bot.equipped_gun.holster()
				bot.equipped_gun.show()
	_note("Đóng băng bot đã " + ("bật" if on else "tắt"))


func reset_flags() -> void:
	for flag in game.flags:
		game._reset_capture(flag.team)
		flag.set_base()
	_note("Cả hai cờ đã về bia.")


func clear_smoke() -> void:
	for cloud in game.combat.smokes.duplicate():
		cloud.free()
	_note("Đã xóa khói.")
