@tool
class_name ItemDrop
extends Node2D

signal taken

const GROUP := &"demo_item_drops"
const PICKUP_DISTANCE := 145.0
const PLAYER_DROP_LIFETIME := 180.0
const COLORS := [
	Color("#a8e2a5"), Color("#86cbfa"), Color("#c6a0f6"), Color("#f8d66a"), Color("#ff8585"),
]

var definition: ItemDefinition
var gun: Gun
var quantity := 1
var highlighted := false:
	set(value):
		if highlighted != value:
			highlighted = value
			queue_redraw()


static func spawn(parent: Node2D, point: Vector2, item: ItemDefinition, count := 1, payload: Gun = null, lifetime := 0.0) -> ItemDrop:
	var drop := ItemDrop.new()
	drop.definition = item
	drop.quantity = count
	drop.gun = payload
	drop.position = parent.to_local(point)
	drop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	drop.z_index = 4
	drop.add_to_group(GROUP)
	parent.add_child(drop)
	if payload != null:
		payload.holster()
		payload.reparent(drop, false)
	if lifetime > 0.0:
		drop.get_tree().create_timer(lifetime, false).timeout.connect(drop.queue_free)
	return drop


func consume(count: int) -> void:
	if is_queued_for_deletion() or count <= 0 or quantity <= 0:
		return
	quantity = maxi(0, quantity - count)
	if quantity == 0:
		queue_free()
		taken.emit()
	queue_redraw()


func _draw() -> void:
	draw_icon(self, definition, highlighted, quantity)


static func draw_icon(canvas: Node2D, item: ItemDefinition, selected := false, count := 1) -> void:
	if item == null:
		return
	var tint: Color = COLORS[clampi(item.drop_rank - 1, 0, 4)]
	var fill := tint.darkened(0.78 if selected else 0.86)
	canvas.draw_circle(Vector2.ZERO, 68.0, fill, true, -1.0, true)
	canvas.draw_arc(Vector2.ZERO, 68.0, 0.0, TAU, 48, tint, 6.0 if selected else 3.0, true)
	if item.inventory_icon != null:
		var size := item.inventory_icon.get_size()
		size *= 96.0 / maxf(size.x, size.y)
		var art_tint := (item as GrenadeDefinition).art_tint if item is GrenadeDefinition else Color.WHITE
		canvas.draw_texture_rect(item.inventory_icon, Rect2(-size * 0.5, size), false, art_tint)
	else:
		var label := item.display_name.get_slice(" ", 0)
		canvas.draw_string(ThemeDB.fallback_font, Vector2(-56, 9), label, HORIZONTAL_ALIGNMENT_CENTER, 112, 25, tint)
	if count > 1:
		canvas.draw_string(ThemeDB.fallback_font, Vector2(26, 50), "×%d" % count, HORIZONTAL_ALIGNMENT_CENTER, 41, 22)
