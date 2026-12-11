extends Node2D

@export var skin := Color("#c99160")
@export var sleeve := Color("#46505a")


func _draw() -> void:
	var shoulder := Vector2(-6, 5)
	var fist: Vector2 = Vector2(-4, 8) + get_parent().get_node("Hand").position
	draw_line(shoulder, fist, Color("#191d21"), 5.0)
	draw_line(shoulder, fist, sleeve, 3.2)
	draw_line(shoulder.lerp(fist, 0.59), fist, skin, 2.5)
