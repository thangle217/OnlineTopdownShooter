@tool
extends Control

const SlotArt := preload("res://game/ui/empty_slot_art.gd")
const EDGE := Color("#041022ef")
const RIFLE := 10

@export_enum("Pistol", "Melee", "Cards", "Grenade", "Flag", "Clock", "Tank", "Crate", "Arrow", "Objective", "Rifle") var icon := 0:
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
	if icon in [0, 1, 2, 3, RIFLE]:
		SlotArt.draw_on(self, icon, size * 0.5, minf(size.x / 36.0, size.y / 32.0))
		return
	var factor := minf(size.x / 30.0, size.y / 24.0)
	if factor <= 0.0:
		return
	draw_set_transform((size - Vector2(30, 24) * factor) / 2.0, 0.0, Vector2.ONE * factor)
	match icon:
		9:
			draw_arc(Vector2(15, 12), 9.2, 0, TAU, 32, ink, 2.2, true)
			draw_circle(Vector2(15, 12), 3, ink, true, -1.0, true)
			for dir in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
				draw_line(Vector2(15, 12) + dir * 7, Vector2(15, 12) + dir * 12, ink, 2.0, true)
		4:
			var flag := PackedVector2Array([Vector2(6, 3), Vector2(15, 3), Vector2(18, 5), Vector2(25, 5),
				Vector2(25, 15), Vector2(17, 15), Vector2(14, 13), Vector2(6, 13), Vector2(6, 3)])
			draw_polyline(flag, EDGE, 4.0, true)
			draw_line(Vector2(6, 1), Vector2(6, 24), EDGE, 6.0, true)
			draw_colored_polygon(flag, ink)
			draw_line(Vector2(6, 2), Vector2(6, 22), ink, 2.5, true)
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
			if direction.is_zero_approx():
				draw_circle(middle, 7, EDGE, true, -1.0, true)
				draw_circle(middle, 5, ink, false, 2.0, true)
				draw_circle(middle, 1.8, ink, true, -1.0, true)
				return
			var along := direction.normalized()
			var normal := along.orthogonal()
			var tip := middle + along * 8
			var chevron := PackedVector2Array([middle + normal * 5, tip, middle - normal * 5])
			for outline in [true, false]:
				var color := EDGE if outline else ink
				var width := 6.0 if outline else 2.5
				draw_line(middle - along * 8, tip, color, width, true)
				draw_polyline(chevron, color, width, true)
