class_name ItemWheel
extends Control

signal chosen(index: int)
signal dropped(index: int, single: bool)

const Style := preload("res://game/ui/hud_style.gd")
const SlotArt := preload("res://game/ui/empty_slot_art.gd")
const INNER := 62.0
const HEAD := MatchHud.HEADING
const OUTER := 150.0
const DROP_EDGE := OUTER + 18.0

var box: ConsumableBox
var is_open := false
var _glyph := 2
var _grabbed := -1
var _shift := false
var _hover := -1
var _cursor := Vector2.ZERO


func open(items: ConsumableBox, slot := 3) -> void:
	is_open = true
	_glyph = 2 if slot == 3 else 3
	box = items
	_grabbed = -1
	_cursor = get_local_mouse_position()
	_hover = _slot_at(_cursor - size * 0.5)
	Style.reveal(self, true)
	queue_redraw()


func close() -> void:
	_grabbed = -1
	is_open = false
	Style.reveal(self, false)


func _input(event: InputEvent) -> void:
	if is_open and event is InputEventMouseMotion:
		_track(event.position)


func _track(viewport_position: Vector2) -> void:
	# Use the position belonging to this event, including on a rapid press/drag/release.
	_cursor = get_global_transform_with_canvas().affine_inverse() * viewport_position
	var hover := _slot_at(_cursor - size * 0.5)
	if hover != _hover or _grabbed >= 0:
		_hover = hover
		queue_redraw()


func handle_button(event: InputEventMouseButton) -> void:
	_track(event.position)
	var point := _cursor - size * 0.5
	if event.pressed:
		_grabbed = _slot_at(point)
		_shift = event.shift_pressed
	elif _grabbed >= 0:
		var from := _grabbed
		_grabbed = -1
		if event.canceled or box.item_at(from) == null:
			return
		if point.length() > DROP_EDGE:
			dropped.emit(from, _shift)
		elif _slot_at(point) == from:
			chosen.emit(from)
	queue_redraw()


func _slot_at(point: Vector2) -> int:
	if point.length() < INNER or point.length() > OUTER + 10.0:
		return -1
	var angle := fposmod(point.angle() + PI / 2.0, TAU)
	var step := TAU / box.slots.size()
	var nearest := roundi(angle / step)
	if absf(angle - nearest * step) > step * 0.44:
		return -1
	return posmod(nearest, box.slots.size())


# Preview the remaining quantity without mutating the real stack until release.
func _preview_count(index: int, outside: bool) -> int:
	var count := box.count_at(index)
	if outside and index == _grabbed:
		return maxi(0, count - 1) if _shift else 0
	return count


func _draw() -> void:
	if box == null:
		return
	var center := (size / 2.0).round()
	var dragging := is_open and box.item_at(_grabbed) != null
	var outside := dragging and _cursor.distance_to(center) > DROP_EDGE
	var step := TAU / box.slots.size()
	var font := preload("res://assets/Chosen assets from raw assets and gen assets/UI/BeVietnamPro/BeVietnamPro-Medium.ttf")
	draw_circle(center, INNER - 3.0, Color(Style.INK, 0.96), true, -1.0, true)
	for index in box.slots.size():
		var angle := -PI / 2.0 + index * step
		var remaining := _preview_count(index, outside)
		var item := box.item_at(index) if remaining else null
		var tint := Style.tint(item)
		var active := index == box.selected and item != null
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
		draw_colored_polygon(polygon, Style.fill(item, active or hovered))
		polygon.append(polygon[0])
		draw_polyline(polygon, Color(tint, 1.0 if active or hovered else 0.68 if item else 0.33), 2.0 if active else 1.2, true)
		if active:
			draw_arc(center, radius - 6.0, angle - 0.12, angle + 0.12, 12, Color.WHITE, 3.0, true)
		var icon_center := center + Vector2.from_angle(angle) * (INNER + radius) / 2.0
		if item == null:
			SlotArt.draw_on(self, _glyph, icon_center, 1.1 if hovered else 0.95)
		else:
			if item.inventory_icon != null:
				_draw_item(item, icon_center - Vector2(0, 6), 40.0 if hovered else 35.0)
			else:
				draw_string(font, icon_center + Vector2(-40, 0), item.display_name.get_slice(" ", 0), HORIZONTAL_ALIGNMENT_CENTER, 80, 14)
			draw_string(font, icon_center + Vector2(-25, 26), "×%d" % remaining, HORIZONTAL_ALIGNMENT_CENTER, 50, 14, tint)
	var selected := box.selected_item()
	var name_label := "ĐÃ CHỌN" if selected != null else "ĐÓNG"
	var detail := Style.item_name(selected).get_slice(" · ", 0).strip_edges() if selected != null else "Chuột phải"
	var accent := Style.tint(selected)
	if dragging:
		name_label = "THẢ ×%d" % (1 if _shift else box.count_at(_grabbed))
		detail = "Nhả chuột" if outside else "Kéo ra ngoài"
		accent = Color("#ffd280") if outside else Color("#bbd6ea")
		draw_arc(center, DROP_EDGE, 0, TAU, 96, Color(accent, 0.7), 1.5, true)
	draw_arc(center, INNER - 4, 0, TAU, 96, Color(accent, 0.54), 1.3, true)
	draw_line(center - Vector2(15, 1), center + Vector2(15, -1), Color(accent, 0.48), 1)
	_center_line(center + Vector2(0, -14), name_label, HEAD, 14, accent)
	_center_line(center + Vector2(0, 13), detail, font, 13, Color("#eff6ff"))
	var hovered_item := box.item_at(_hover)
	if not dragging and hovered_item == null and selected != null and font.get_string_size(detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x > 98:
		hovered_item = selected
	if not dragging and hovered_item != null:
		var baseline := center + Vector2(-170, OUTER + 39)
		draw_string_outline(font, baseline, hovered_item.display_name, HORIZONTAL_ALIGNMENT_CENTER, 340, 16, 5, Style.INK)
		draw_string(font, baseline, hovered_item.display_name, HORIZONTAL_ALIGNMENT_CENTER, 340, 16, Style.tint(hovered_item))
	if dragging:
		var mouse := _cursor
		var item := box.item_at(_grabbed)
		draw_circle(mouse, 22, Style.fill(item, true))
		if item.inventory_icon:
			_draw_item(item, mouse, 34.0)
		var count := 1 if _shift else box.count_at(_grabbed)
		draw_string_outline(font, mouse + Vector2(18, 10), "×%d" % count, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Style.INK)
		draw_string(font, mouse + Vector2(18, 10), "×%d" % count, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Style.tint(item))


func _draw_item(item: ItemDefinition, at: Vector2, limit: float) -> void:
	var tex := item.inventory_icon
	var extent := tex.get_size()
	extent *= limit / maxf(extent.x, extent.y)
	var tint := (item as GrenadeDefinition).art_tint if item is GrenadeDefinition else Color.WHITE
	draw_texture_rect(tex, Rect2((at - extent * 0.5).round(), extent), false, tint)


func _center_line(at: Vector2, text: String, font: Font, points: int, ink: Color) -> void:
	# Fit the actual accented glyphs along the chord, with room for ascenders.
	const WIDTH := 98
	while points > 12 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > WIDTH:
		points -= 1
	var line := TextLine.new()
	line.add_string(text, font, points)
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.width = WIDTH
	line.alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.draw(self.get_canvas_item(), (at - Vector2(WIDTH, line.get_size().y) * 0.5).round(), ink)
