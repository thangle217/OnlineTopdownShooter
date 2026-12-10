@tool
extends Control

@export var accent := Color("#54dcff")
var remaining_fraction := 1.0


func set_remaining(fraction: float) -> void:
	remaining_fraction = clampf(fraction, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var center := size / 2.0
	var radius := minf(size.x, size.y) / 2.0 - 5.0
	if radius <= 0.0:
		return
	draw_circle(center, radius + 3.0, Color(0.06, 0.13, 0.18, 0.88), true, -1.0, true)
	draw_arc(center, radius, -PI / 2.0, 1.5 * PI, 64, Color("#48616d"), 4.0, true)
	if remaining_fraction > 0.0:
		draw_arc(center, radius, -PI / 2.0, -PI / 2.0 + TAU * remaining_fraction, 64, accent, 4.0, true)
