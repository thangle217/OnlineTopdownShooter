@tool
extends Control

@export_enum("Pistol", "Melee", "Cards", "Grenade", "Flag", "Clock", "Tank", "Crate", "Arrow") var icon := 0:
	set(value):
		icon = value
		queue_redraw()
@export var ink := Color("#eff8fc"):
	set(value):
		ink = value
		queue_redraw()


var direction := Vector2.RIGHT:
	set(value):
		if not direction.is_equal_approx(value):
			direction = value
			queue_redraw()


func _draw() -> void:
	var factor := minf(size.x / 30.0, size.y / 24.0)
	if factor <= 0.0:
		return
	draw_set_transform((size - Vector2(30, 24) * factor) / 2.0, 0.0, Vector2.ONE * factor)
	match icon:
		0:
			_fill([Vector2(4, 6), Vector2(27, 6), Vector2(27, 12), Vector2(16, 12),
				Vector2(14, 16), Vector2(10, 16), Vector2(9, 20), Vector2(3, 20), Vector2(6, 11)])
		1:
			_fill([Vector2(4, 18), Vector2(9, 14), Vector2(12, 14), Vector2(20, 5),
				Vector2(27, 4), Vector2(24, 11), Vector2(15, 17), Vector2(11, 17), Vector2(6, 21)])
		2:
			draw_rect(Rect2(7, 4, 16, 13), ink, false, 1.5)
			draw_rect(Rect2(4, 7, 16, 13), Color("#1c303b"))
			draw_rect(Rect2(4, 7, 16, 13), ink, false, 1.5)
			_fill([Vector2(12, 9), Vector2(16, 13), Vector2(12, 17), Vector2(8, 13)])
		3:
			draw_circle(Vector2(15, 15), 6.5, ink, true, -1.0, true)
			draw_rect(Rect2(13, 5, 5, 5), ink)
			draw_line(Vector2(16, 5), Vector2(21, 5), ink, 2.0, true)
		4:
			draw_line(Vector2(7, 3), Vector2(7, 21), ink, 2.0, true)
			_fill([Vector2(8, 4), Vector2(15, 4), Vector2(19, 7), Vector2(25, 7),
				Vector2(25, 14), Vector2(18, 14), Vector2(14, 11), Vector2(8, 11)])
		5:
			draw_arc(Vector2(15, 12), 8.5, 0.0, TAU, 28, ink, 1.6, true)
			draw_polyline(PackedVector2Array([Vector2(15, 7), Vector2(15, 12), Vector2(19, 15)]), ink, 1.6, true)
		6:
			draw_rect(Rect2(3, 12, 24, 6), ink)
			draw_rect(Rect2(9, 7, 12, 6), ink)
			draw_line(Vector2(16, 8), Vector2(28, 5), ink, 2.0, true)
		7:
			draw_rect(Rect2(4, 6, 22, 13), ink, false, 1.7)
			draw_line(Vector2(4, 10), Vector2(26, 10), ink, 1.7, true)
			draw_line(Vector2(11, 8), Vector2(11, 13), ink, 1.7, true)
			draw_line(Vector2(19, 8), Vector2(19, 13), ink, 1.7, true)

		8:
			var middle := Vector2(15, 12)
			var along := direction.normalized()
			var normal := along.orthogonal()
			draw_line(middle - along * 7, middle + along * 7, ink, 2.0, true)
			draw_polyline(PackedVector2Array([middle + normal * 4, middle + along * 7, middle - normal * 4]), ink, 2.0, true)


func _fill(points: PackedVector2Array) -> void:
	draw_colored_polygon(points, ink)
