class_name DemoBlast
extends Node2D

var extents := Vector2(40, 40)
var rectangular := false
var ice := false
var lifespan := 0.28
var warning := false
var _age := 0.0


func _ready() -> void:
	z_index = 8


func _process(delta: float) -> void:
	_age += delta
	if _age >= lifespan:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var progress := clampf(_age / lifespan, 0.0, 1.0)
	if rectangular:
		var area := Rect2(-extents, extents * 2.0)
		if warning:
			var color := Color("#64e9ff") if ice else Color("#fa9155")
			draw_rect(area, Color(color, 0.15))
			draw_rect(area, color, false, 5.0)
			draw_rect(Rect2(-extents * progress, area.size * progress), color.lightened(0.4), false, 3.0)
		else:
			draw_rect(area, Color(1, 0.65, 0.22, 0.6 * (1.0 - progress)))
		return
	var radius := extents.x
	if warning:
		draw_circle(Vector2.ZERO, radius, Color(1, 0.29, 0.08, 0.13))
		draw_arc(Vector2.ZERO, radius, 0, TAU, 64, Color("#fa9155"), 5.0)
		draw_arc(Vector2.ZERO, radius * progress, 0, TAU, 48, Color("#ffcb7b"), 3.0)
		return
	var size := radius * (0.35 + progress * 0.65)
	for index in 12:
		var angle := index * TAU / 12.0
		var point := (Vector2.from_angle(angle) * size).snapped(Vector2(5, 5))
		var edge := maxf(3.0, 14.0 * (1.0 - progress))
		var tint := Color("#ffab52") if index % 2 else Color("#fff0a0")
		tint.a *= 1.0 - progress
		draw_rect(Rect2(point - Vector2.ONE * edge / 2.0, Vector2.ONE * edge), tint)
