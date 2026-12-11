class_name ItemWheel
extends Control

signal chosen(index: int)
signal dropped(index: int, single: bool)

const INNER := 55.0
const OUTER := 150.0

var box: ConsumableBox
var _grabbed := -1
var _shift := false
var _hover := -1


func open(items: ConsumableBox) -> void:
	box = items
	_grabbed = -1
	_hover = -1
	show()
	queue_redraw()


func close() -> void:
	_grabbed = -1
	box = null
	hide()


func _process(_delta: float) -> void:
	if visible and box != null:
		var hover := _slot_at(get_local_mouse_position() - size / 2.0)
		if hover != _hover or _grabbed >= 0:
			_hover = hover
			queue_redraw()


func handle_button(event: InputEventMouseButton) -> void:
	var point := get_local_mouse_position() - size / 2.0
	if event.pressed:
		_grabbed = _slot_at(point)
		_shift = event.shift_pressed
	elif _grabbed >= 0:
		var from := _grabbed
		_grabbed = -1
		if event.canceled or box.item_at(from) == null:
			return
		if point.length() > OUTER + 18.0:
			dropped.emit(from, _shift)
		elif _slot_at(point) == from:
			chosen.emit(from)
	queue_redraw()


func _slot_at(point: Vector2) -> int:
	if point.length() < INNER or point.length() > OUTER + 10.0:
		return -1
	var angle := fposmod(point.angle() + PI / 2.0, TAU)
	return posmod(roundi(angle * box.slots.size() / TAU), box.slots.size())


func _draw() -> void:
	if box == null:
		return
	var center := size / 2.0
	var step := TAU / box.slots.size()
	var font := ThemeDB.fallback_font
	draw_circle(center, INNER - 3.0, Color("#15222a"))
	for index in box.slots.size():
		var angle := -PI / 2.0 + index * step
		var active := index == box.selected
		var hovered := index == _hover
		var radius := OUTER + (9.0 if hovered else 0.0)
		var polygon := PackedVector2Array()
		for side in 2:
			for point in 13:
				var factor := point / 12.0
				if side == 1:
					factor = 1.0 - factor
				var dir := Vector2.from_angle(angle + (step * 0.44) * (2.0 * factor - 1.0))
				polygon.append(center + dir * (radius if side == 0 else INNER))
		draw_colored_polygon(polygon, Color("#396378") if hovered else Color("#284f63") if active else Color("#1f303d"))
		polygon.append(polygon[0])
		draw_polyline(polygon, Color("#b4f0fb") if active else Color("#507786"), 2.0, true)
		var icon_center := center + Vector2.from_angle(angle) * (INNER + radius) / 2.0
		var item := box.item_at(index)
		if item == null:
			draw_string(font, icon_center + Vector2(-17, 6), "—", HORIZONTAL_ALIGNMENT_CENTER, 34, 18, Color("#71838b"))
		else:
			if item.inventory_icon != null:
				var icon_size := item.inventory_icon.get_size()
				icon_size *= (41.0 if hovered else 35.0) / maxf(icon_size.x, icon_size.y)
				var tint := (item as GrenadeDefinition).art_tint if item is GrenadeDefinition else Color.WHITE
				draw_texture_rect(item.inventory_icon, Rect2(icon_center - icon_size / 2.0 - Vector2(0, 5), icon_size), false, tint)
			else:
				draw_string(font, icon_center + Vector2(-40, 0), item.display_name.get_slice(" ", 0), HORIZONTAL_ALIGNMENT_CENTER, 80, 14)
			draw_string(font, icon_center + Vector2(-25, 26), "×%d" % box.count_at(index), HORIZONTAL_ALIGNMENT_CENTER, 50, 14)
	var name_label := "RMB · ĐÓNG"
	draw_string(font, center + Vector2(-50, 5), name_label, HORIZONTAL_ALIGNMENT_CENTER, 100, 13, Color("#d2e7ef"))
	var hovered_item := box.item_at(_hover)
	if hovered_item != null:
		draw_string(font, center + Vector2(-150, OUTER + 39), hovered_item.display_name, HORIZONTAL_ALIGNMENT_CENTER, 300, 18, Color("#e0f6ff"))
	if _grabbed >= 0 and box.item_at(_grabbed) != null:
		draw_circle(get_local_mouse_position(), 9.0, Color("#7ccee9"))
