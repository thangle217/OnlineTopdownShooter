extends RefCounted
const NAMES := {
	"move_up":"Đi lên", "move_left":"Sang trái", "move_down":"Đi xuống", "move_right":"Sang phải",
	"fire":"Tấn công / dùng đồ", "reload":"Nạp đạn", "interact":"Nhặt / nộp cờ", "drop_flag":"Thả cờ",
	"claim_reward":"Nhận thưởng", "equip_primary":"Súng 1", "equip_secondary":"Súng 2", "equip_melee":"Cận chiến",
	"equip_cards":"Thẻ phép", "equip_grenades":"Lựu đạn", "open_wheel":"Vòng chọn", "rotate_ice_left":"Xoay băng trái",
	"rotate_ice_right":"Xoay băng phải", "toggle_minimap":"Bản đồ nhỏ", "toggle_full_map":"Bản đồ lớn",
	"show_scoreboard":"Bảng điểm", "menu_back":"Menu / quay lại"
}
const FILE := "user://settings.cfg"
const SLOTS := ["equip_primary","equip_secondary","equip_melee","equip_cards","equip_grenades"]

static func code(event: InputEvent) -> int:
	if event is InputEventMouseButton:
		return -event.button_index
	if event is InputEventKey:
		return event.physical_keycode if event.physical_keycode else event.keycode
	return 0

static func text(key: int) -> String:
	if key == 0: return "—"
	if key == KEY_ESCAPE: return "Esc"
	if key == KEY_TAB: return "Tab"
	if key < 0:
		return ["","Chuột trái","Chuột phải","Chuột giữa","Lăn ↑","Lăn ↓","Lăn ←","Lăn →","Chuột 4","Chuột 5"][clampi(-key,1,9)]
	return OS.get_keycode_string(key)

static func label(action: String) -> String:
	var events := InputMap.action_get_events(action)
	return text(code(events.front())) if not events.is_empty() else "—"

static func defaults() -> Dictionary:
	var result := {}
	for action in NAMES:
		var codes := [0,0]
		var events: Array = ProjectSettings.get_setting("input/"+action).events
		for i in mini(events.size(),2):
			codes[i] = code(events[i])
		result[action] = codes
	return result

static func apply(codes: Dictionary) -> void:
	for action in NAMES:
		Input.action_release(action)
		InputMap.action_erase_events(action)
		for value: int in codes[action]:
			if value == 0: continue
			if value < 0:
				var button := InputEventMouseButton.new()
				button.button_index = -value
				InputMap.action_add_event(action,button)
			else:
				var key := InputEventKey.new()
				key.physical_keycode = value
				InputMap.action_add_event(action,key)
