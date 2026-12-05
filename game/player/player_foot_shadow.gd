@tool
class_name PlayerFootShadow
extends Node2D
## Bóng chân nhạt hình elip ngay dưới chân nhân vật để tách thân khỏi nền cỏ/sàn.

@export var enabled := true:
	set(value):
		enabled = value
		queue_redraw()
@export_range(4.0, 64.0, 0.5) var radius := 17.0:
	set(value):
		radius = value
		queue_redraw()
@export_range(0.4, 1.2, 0.02) var aspect_y := 0.88:
	set(value):
		aspect_y = value
		queue_redraw()
@export var offset := Vector2(0.0, 2.0):
	set(value):
		offset = value
		queue_redraw()
@export var inner_color := Color(0.0, 0.0, 0.0, 0.24):
	set(value):
		inner_color = value
		queue_redraw()
@export var outer_color := Color(0.0, 0.0, 0.0, 0.10):
	set(value):
		outer_color = value
		queue_redraw()
@export_range(1.0, 1.8, 0.02) var outer_scale := 1.28:
	set(value):
		outer_scale = value
		queue_redraw()


func _ready() -> void:
	set_process(false)
	set_physics_process(false)
	queue_redraw()


func _draw() -> void:
	if not enabled or radius <= 0.0:
		return
	draw_set_transform(offset, 0.0, Vector2(1.0, aspect_y))
	draw_circle(Vector2.ZERO, radius * outer_scale, outer_color)
	draw_circle(Vector2.ZERO, radius, inner_color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
