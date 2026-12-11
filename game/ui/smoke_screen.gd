extends Control

var _center := Vector2.ZERO
var _radius := 0.0


func update_view(center: Vector2, radius: float) -> void:
	visible = radius > 0.0
	if not visible:
		return
	_center = center
	_radius = radius
	queue_redraw()


func _draw() -> void:
	var extent := size.length() + 64.0
	for index in 32:
		var a := Vector2.from_angle(TAU * index / 32.0)
		var b := Vector2.from_angle(TAU * (index + 1) / 32.0)
		var in_a := _center + a * _radius
		var in_b := _center + b * _radius
		var edge_a := _center + a * (_radius + 26.0)
		var edge_b := _center + b * (_radius + 26.0)
		var tint := Color(0.08, 0.14, 0.18, 0.53)
		var clear := Color(tint, 0.0)
		draw_polygon(PackedVector2Array([in_a, in_b, edge_b, edge_a]), PackedColorArray([clear, clear, tint, tint]))
		draw_colored_polygon(PackedVector2Array([edge_a, edge_b, _center + b * extent, _center + a * extent]), tint)
