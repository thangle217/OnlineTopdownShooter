class_name WaterRipple
extends Node2D
## Vòng sóng nước tỏa nhẹ khi nhân vật bước vào hoặc di chuyển trên vùng nước nông.

@export_group("Water Ripple")
@export_range(4.0, 120.0, 1.0, "suffix:px") var start_radius := 38.0
@export_range(16.0, 320.0, 2.0, "suffix:px") var end_radius := 120.0
@export_range(0.1, 2.0, 0.02, "suffix:s") var duration := 0.58
@export_range(1.0, 16.0, 0.5, "suffix:px") var ring_width := 5.0
@export_range(0.2, 0.9, 0.05) var inner_ring_ratio := 0.65
@export var ripple_color := Color(0.72, 0.95, 1.0, 0.48)

var _elapsed := 0.0


func _ready() -> void:
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := clampf(_elapsed / maxf(duration, 0.01), 0.0, 1.0)
	var ease_out := 1.0 - pow(1.0 - t, 2.0)
	var alpha := ripple_color.a * (1.0 - t)
	if alpha <= 0.005:
		return

	var outer_r := lerpf(start_radius, end_radius, ease_out)
	var outer_color := Color(ripple_color.r, ripple_color.g, ripple_color.b, alpha)
	draw_arc(Vector2.ZERO, outer_r, 0.0, TAU, 32, outer_color, maxf(ring_width * (1.0 - 0.35 * t), 1.5), false)

	var inner_r := lerpf(start_radius * inner_ring_ratio, end_radius * inner_ring_ratio, ease_out)
	var inner_color := Color(ripple_color.r, ripple_color.g, ripple_color.b, alpha * 0.65)
	draw_arc(Vector2.ZERO, inner_r, 0.0, TAU, 28, inner_color, maxf(ring_width * 0.65 * (1.0 - 0.35 * t), 1.0), false)
