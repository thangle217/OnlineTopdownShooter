extends RefCounted

const EMPTY := Color("#91a6b9")
const INK := Color("#0b1620")
const PREFIXES := ["súng phóng lựu ", "súng phun lửa ", "súng tiểu liên ", "súng trường ", "súng ngắn ", "súng lục ", "súng tỉa ", "súng ", "grenade launcher ", "flamethrower ", "sniper ", "shotgun ", "rifle ", "pistol ", "smg "]


static func item_name(item: ItemDefinition) -> String:
	if item == null:
		return ""
	var label := item.display_name.strip_edges()
	if not item is GunDefinition:
		return label
	for prefix in PREFIXES:
		if label.to_lower().begins_with(prefix):
			label = label.substr(prefix.length()).strip_edges()
	return label.left(1).to_upper() + label.substr(1)


static func tint(item: ItemDefinition) -> Color:
	return ItemDrop.COLORS[clampi(item.drop_rank - 1, 0, 4)] if item else EMPTY


static func fill(item: ItemDefinition, active: bool) -> Color:
	var amount := 0.33 if active else 0.17
	return Color(INK.lerp(tint(item), amount if item else amount * 0.38), 0.83 if active else 0.71)


static func slot_style(item: ItemDefinition, active: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(8)
	box.set_content_margin_all(3)
	box.bg_color = fill(item, active)
	box.set_border_width_all(2 if active else 1)
	box.border_color = Color(tint(item), 1.0 if active else 0.73 if item else 0.36)
	box.shadow_size = 4 if active else 2
	box.shadow_color = Color(tint(item), 0.18) if active else Color(0.01, 0.03, 0.06, 0.24)
	return box


# Don't restart a transition on every HUD update. An interrupted fade reverses in place.
static func reveal(control: Control, enabled: bool) -> void:
	if enabled == control.get_meta(&"requested", control.visible):
		return
	control.set_meta(&"requested", enabled)
	var tween := _transition(control)
	if enabled:
		if not control.visible:
			control.modulate.a = 0.0
			control.show()
		tween.tween_property(control, "modulate:a", 1.0, 0.14)
	else:
		tween.tween_property(control, "modulate:a", 0.0, 0.10)
		tween.tween_callback(control.hide)


static func emphasize(control: Control) -> void:
	var tween := _transition(control)
	control.modulate.a = 0.35
	tween.tween_property(control, "modulate:a", 1.0, 0.22)


static func _transition(control: Control) -> Tween:
	var previous: Tween = control.get_meta(&"motion") if control.has_meta(&"motion") else null
	if previous != null and previous.is_valid():
		previous.kill()
	var tween := control.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	control.set_meta(&"motion", tween)
	return tween
