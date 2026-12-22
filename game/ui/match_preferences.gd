extends RefCounted
const Keys := preload("res://game/ui/bindings.gd")
const FIELDS := {
	"minimap":"Bản đồ nhỏ", "objectives":"Mục tiêu", "full_map":"Bản đồ lớn",
	"score_flags":"Tỉ số và cờ", "health_ammo_clock":"Máu, đạn và giờ", "notifications":"Thông báo",
	"loadout":"Trang bị và thưởng", "wheel":"Vòng chọn", "interactions":"Tương tác", "spell_preview":"Vùng phép",
	"reload":"Nạp đạn", "countdown":"Đếm ngược", "menus":"Bảng và menu"
}
const BUSES := ["Master","OutpostFX","OutpostUI"]
const CYAN := Color("#79e1ff")
var layer: CanvasLayer
var panel: PanelContainer
var body: VBoxContainer
var status: Label
var tabs: Array[Button] = []
var page := 0
var applied := {}
var draft := {}
var initial := {}
var capture := ""
var secondary := 0
var swap := ""
var swap_slot := 0
var scroll: ScrollContainer
var swapping: Button
var cancel_bind: Button
var persist_error := false
var match_info := Label.new()

func setup(owner: CanvasLayer) -> void:
	layer = owner
	panel = layer.hud.get_node("%SettingsPanel")
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,bus)
	initial = {"keys":Keys.defaults(),"volumes":[100,100,100],"quiet":false,"fullscreen":false,"alpha":{}}
	for id in FIELDS:
		initial.alpha[id] = layer.get("opacity_"+id)
	applied = initial.duplicate(true)
	var config := ConfigFile.new()
	if config.load(Keys.FILE)==OK:
		for id in FIELDS:
			applied.alpha[id] = clampf(config.get_value("hud",id,initial.alpha[id]),.25 if id=="menus" else 0.,1.)
		for i in BUSES.size():
			applied.volumes[i] = clampi(config.get_value("audio",BUSES[i],100),0,100)
		applied.quiet = config.get_value("display","quiet",false)
		applied.fullscreen = config.get_value("display","fullscreen",false)
		var stored: Variant = config.get_value("input","keys",{})
		if _valid(stored):
			applied.keys = stored
	Keys.apply(applied.keys)
	_preview(applied)
	if not OS.has_feature("web") and DisplayServer.get_name()!="headless" and applied.fullscreen:
		layer.get_window().mode = Window.MODE_FULLSCREEN
	var side := layer.hud.get_node("Overlays/Pause/Menu") as PanelContainer
	var menu := side.get_node("Rows")
	for card: PanelContainer in [side,panel,layer.hud.get_node("%Scoreboard")]:
		var skin := StyleBoxFlat.new()
		skin.set_corner_radius_all(9)
		skin.set_content_margin_all(20)
		skin.bg_color = Color("#0a1b2af5")
		skin.border_width_top = 2
		skin.border_color = Color("#68d8ff") if card!=panel else Color("#365b74")
		skin.shadow_color = Color("#01081260")
		skin.shadow_size = 10
		card.add_theme_stylebox_override("panel",skin)
	var scene := _label(menu,"OUTPOST     /     CƯỚP CỜ",CYAN,11)
	menu.move_child(scene,0)
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu.add_child(space)
	menu.add_child(HSeparator.new())
	_label(menu,"TRẬN HIỆN TẠI",CYAN,11)
	match_info.add_theme_font_size_override("font_size",14)
	match_info.add_theme_constant_override("line_spacing",6)
	menu.add_child(match_info)
	var rows := VBoxContainer.new()
	panel.add_child(rows)
	rows.add_theme_constant_override("separation",11)
	var nav := HBoxContainer.new()
	rows.add_child(nav)
	for tab in ["Âm thanh","Hiển thị","HUD","Điều khiển","Hướng dẫn"]:
		var b := _button(nav,tab,_select.bind(tabs.size()))
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.append(b)
	scroll = ScrollContainer.new()
	rows.add_child(scroll)
	scroll.custom_minimum_size = Vector2(620,322)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",8)
	scroll.add_child(body)
	var info := HBoxContainer.new()
	rows.add_child(info)
	status = _label(info,"",CYAN,12)
	swapping = _button(info,"Đổi chỗ",_accept_swap)
	cancel_bind = _button(info,"Hủy gán",_stop_capture)
	var actions := HBoxContainer.new()
	rows.add_child(actions)
	_button(actions,"Mặc định",_restore)
	_label(actions,"")
	_button(actions,"Hủy",cancel)
	_button(actions,"Áp dụng",commit).add_theme_color_override("font_color",CYAN)
	draft = applied.duplicate(true)
	_select(0)

func _valid(stored: Variant) -> bool:
	if not stored is Dictionary: return false
	var used := []
	for action in Keys.NAMES:
		var pair: Variant = stored.get(action)
		if not pair is Array or pair.size()!=2 or not pair[0]:return false
		for k in pair:
			if not k is int or k < -9 or (k!=0 and k in used):return false
			if k: used.append(k)
	return true

func begin() -> void:
	var game: DemoMatch = layer.match_state
	match_info.text = "%s     ·     %d – %d\n%d hạ gục    %d cờ" % [MatchHud.format_seconds(game.time_left),game.scores[0],game.scores[1],game.player.kills,game.player.captures]
	draft = applied.duplicate(true)
	draft.fullscreen = layer.get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
	_select(page)

func _button(parent: Node, title: String, fn: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 34
	button.add_theme_font_size_override("font_size",14)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(fn)
	parent.add_child(button)
	return button

func _label(parent: Node, text: String, color := Color("#e0effa"), font_size := 14) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color",color)
	label.add_theme_font_size_override("font_size",font_size)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(label)
	return label

func _row(title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 34
	row.add_theme_constant_override("separation",12)
	body.add_child(row)
	_label(row,title)
	return row

func _slider(title: String, value: float, update: Callable, minimum := 0) -> void:
	var row := _row(title)
	var bar := HSlider.new()
	bar.min_value = minimum
	bar.value = value
	for part in ["slider","grabber_area","grabber_area_highlight"]:
		var skin := StyleBoxFlat.new()
		skin.bg_color = Color("#30475a") if part=="slider" else Color("#60d8fc")
		skin.set_corner_radius_all(3)
		skin.content_margin_top = 3
		skin.content_margin_bottom = 3
		bar.add_theme_stylebox_override(part,skin)
	bar.custom_minimum_size.x = 284
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	var number := _label(row,"%d%%" % value,CYAN)
	number.custom_minimum_size.x = 52
	number.size_flags_horizontal = Control.SIZE_SHRINK_END
	bar.value_changed.connect(func(v):
		number.text = "%d%%" % v
		update.call(v)
		_preview(draft))

func _select(index: int) -> void:
	page = index
	capture = ""
	swap = ""
	swapping.hide()
	cancel_bind.hide()
	status.text = "Thay đổi chỉ được lưu khi bấm Áp dụng."
	for i in tabs.size():
		tabs[i].set_pressed_no_signal(page==i)
		tabs[i].add_theme_color_override("font_pressed_color",CYAN)
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical = 0
	match page:
		0:
			_label(body,"ÂM LƯỢNG",CYAN,12)
			var names := ["Tổng","Hiệu ứng trong trận","Giao diện"]
			for i in 3:
				_slider(names[i],draft.volumes[i],func(v): draft.volumes[i]=int(v))
			_button(body,"Nghe thử huy hiệu",layer.hud.reports._ring.bind(3))
		1:
			_label(body,"MÀN HÌNH",CYAN,12)
			for key in ["fullscreen","quiet"]:
				var option := CheckButton.new()
				option.text = "Toàn màn hình" if key=="fullscreen" else "Giảm chuyển động"
				option.button_pressed = draft[key]
				option.toggled.connect(func(on):draft[key]=on; _preview(draft))
				body.add_child(option)
			_label(body,"Toàn màn hình có hiệu lực khi bấm Áp dụng.",Color("#b5cadd"),13)
		2:
			_label(body,"ĐỘ HIỂN THỊ   /   100% LÀ RÕ NHẤT",CYAN,12)
			for id in FIELDS:
				_slider(FIELDS[id],roundf(draft.alpha[id]*100),func(v):draft.alpha[id]=v*.01,25 if id=="menus" else 0)
		3:
			_label(body,"CHỌN Ô ĐỂ ĐỔI PHÍM     /     PHÍM CHÍNH      +      PHÍM PHỤ",CYAN,12)
			for action in Keys.NAMES:
				var row := _row(Keys.NAMES[action])
				for slot in 2:
					var b := _button(row,Keys.text(draft.keys[action][slot]),_capture.bind(action,slot))
					b.custom_minimum_size.x = 130
					b.tooltip_text = "Nhấn phím mới. Esc để hủy. Delete để bỏ phím phụ."
		4:
			for group in ["Di chuyển","Chiến đấu","Trang bị","Cờ và thưởng","Bản đồ và menu"]:
				_label(body,group.to_upper(),CYAN,12)
				var keys: Array = {
					"Di chuyển":["move_up","move_left","move_down","move_right"],
					"Chiến đấu":["fire","reload","rotate_ice_left","rotate_ice_right"],
					"Trang bị":Keys.SLOTS+["open_wheel"],
					"Cờ và thưởng":["interact","drop_flag","claim_reward"],
					"Bản đồ và menu":["toggle_minimap","toggle_full_map","show_scoreboard","menu_back"]}[group]
				for action in keys:
					var code: int = applied.keys[action][0]
					var title := Keys.text(code)
					if applied.keys[action][1]:title += "  /  "+Keys.text(applied.keys[action][1])
					_label(_row(Keys.NAMES[action]),title,CYAN)
			for tip in ["Chọn thẻ hoặc lựu đạn rồi mở vòng chọn. Nhấp trái để chọn.","Kéo ra ngoài để thả cả chồng. Giữ Shift khi kéo để thả một món.","Giữ nút tấn công để lấy đà ném. Nhả để ném trước khi hết giờ.","Đứng yên trong vòng ghi điểm và giữ tương tác để nộp cờ."]:
				_label(body,tip,Color("#c2d7eb"),13)
			status.text = "Hướng dẫn hiển thị các phím đã áp dụng."

func _capture(action: String, slot: int) -> void:
	capture = action
	secondary = slot
	swap = ""
	swapping.hide()
	cancel_bind.show()
	status.text = Keys.NAMES[action]+"   ·   Nhấn phím mới hoặc Esc để hủy"

func _stop_capture() -> void:
	var old := scroll.scroll_vertical
	_select(3)
	scroll.set_deferred("scroll_vertical",old)

func listen(event: InputEvent) -> bool:
	if capture.is_empty():return false
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		for button in [swapping,cancel_bind]:
			if button.visible and button.get_global_rect().has_point(event.position):return false
	if not event is InputEventKey and not event is InputEventMouseButton:return false
	if not event.is_pressed() or event.is_echo():return true
	var code := Keys.code(event)
	if code==KEY_ESCAPE:
		_stop_capture()
		return true
	if code==KEY_DELETE and secondary==1:
		draft.keys[capture][1]=0
		_stop_capture()
		return true
	if code in [0,KEY_CTRL,KEY_ALT,KEY_SHIFT,KEY_META,KEY_I,KEY_DELETE] or event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		status.text = "Phím dành riêng. Hãy chọn phím khác."
		return true
	if code in [-1,-2,-3] and capture in ["menu_back","show_scoreboard"]:
		status.text = "Chọn phím bàn phím cho thao tác mở bảng."
		return true
	if code in [-4,-5,-6,-7] and capture not in ["rotate_ice_left","rotate_ice_right"]:
		status.text = "Con lăn chỉ dùng để xoay băng."
		return true
	swap = ""
	swapping.hide()
	for action in Keys.NAMES:
		var other: int = draft.keys[action].find(code)
		if other<0:continue
		if action==capture:
			_stop_capture()
			return true
		var prior: int = draft.keys[capture][secondary]
		if (prior<0 and action in ["menu_back","show_scoreboard"]) or (prior==0 and other==0) or (prior in [-4,-5,-6,-7] and action not in ["rotate_ice_left","rotate_ice_right"]) or prior==KEY_ESCAPE:
			status.text = "Đã dùng cho "+Keys.NAMES[action]+". Chọn phím khác."
			return true
		swap = action
		swap_slot = other
		status.text = "Trùng với "+Keys.NAMES[action]+". Đổi chỗ?"
		swapping.show()
		return true
	draft.keys[capture][secondary] = code
	_stop_capture()
	return true

func _accept_swap() -> void:
	if capture.is_empty() or swap.is_empty():return
	var old: int = draft.keys[capture][secondary]
	draft.keys[capture][secondary] = draft.keys[swap][swap_slot]
	draft.keys[swap][swap_slot] = old
	_stop_capture()

func _restore() -> void:
	draft = initial.duplicate(true)
	_preview(draft)
	_select(page)

func cancel() -> void:
	_preview(applied)
	begin()
	status.text = "Đã hủy thay đổi."

func _preview(values: Dictionary) -> void:
	for i in BUSES.size():
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(BUSES[i]),values.volumes[i]*.01)
	for id in FIELDS:
		layer.set("opacity_"+id,values.alpha[id])
	layer.apply_opacity()
	layer.hud.reports.reduce_motion = values.quiet
	layer.hud.instruments.reduce_motion = values.quiet
	layer.hud.strip.reduce_motion = values.quiet
	layer.hud.get_node("InGame/MatchBanner").reduce_motion = values.quiet

func commit() -> void:
	if not _valid(draft.keys):return
	applied = draft.duplicate(true)
	Keys.apply(applied.keys)
	layer.refresh_keys()
	_preview(applied)
	var config := ConfigFile.new()
	for i in BUSES.size():config.set_value("audio",BUSES[i],applied.volumes[i])
	for id in FIELDS:config.set_value("hud",id,applied.alpha[id])
	config.set_value("input","keys",applied.keys)
	config.set_value("display","quiet",applied.quiet)
	config.set_value("display","fullscreen",applied.fullscreen)
	persist_error = config.save(Keys.FILE)!=OK or (OS.has_feature("web") and not OS.is_userfs_persistent())
	status.text = "Đã áp dụng cho phiên này. Không thể lưu lâu dài." if persist_error else "Đã lưu cài đặt."
	if DisplayServer.get_name()!="headless":
		var window := layer.get_window()
		if bool(applied.fullscreen)!=(window.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]):
			window.mode = Window.MODE_FULLSCREEN if applied.fullscreen else Window.MODE_WINDOWED
			await layer.get_tree().process_frame
			if is_instance_valid(window) and applied.fullscreen and window.mode not in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]:
				status.text = "Trình duyệt hoặc hệ thống đã chặn toàn màn hình."
