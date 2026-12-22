extends Node2D
## Local to the pawn so the rays follow the caster during movement.
const LIFETIME := 0.92
var _age := 0.0


func _ready() -> void:
	z_index = 8


func _process(delta: float) -> void:
	visible = get_parent().visual.visible
	_age += delta
	if _age >= LIFETIME or not get_parent().alive:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var t := _age / LIFETIME
	draw_arc(Vector2.ZERO, 12 + t * 8, 0, TAU, 32, Color(0.32, 1, 0.65, 0.7 * (1 - t)), 0.7)
	for i in 16:
		var phase := clampf((t - (i * 7 % 11) * 0.034) / 0.65, 0.0, 1.0)
		var alpha := sin(phase * PI)
		var x := -17 + (i * 13 % 35)
		var y := roundf(10 + i * 5 % 8 - phase * (28 + i * 7 % 12))
		var p := Vector2(x, y)
		var light := Color(0.79, 1.0, 0.86, alpha)
		var mint := Color(0.17, 1.0, 0.54, alpha * 0.8)
		if i % 5 == 1:
			draw_rect(Rect2(p - Vector2(0, 2), Vector2(1, 5)), mint)
			draw_rect(Rect2(p - Vector2(2, 0), Vector2(5, 1)), mint)
			draw_rect(Rect2(p, Vector2.ONE), light)
		else:
			draw_rect(Rect2(p - Vector2.RIGHT, Vector2(3, 8)), Color(0.13, 1, 0.53, alpha * 0.19))
			draw_rect(Rect2(p, Vector2(1, 5)), mint)
			draw_rect(Rect2(p, Vector2(1, 2)), light)
