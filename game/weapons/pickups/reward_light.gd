extends Node2D

var tint: Color
var elapsed := 0.0


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed > 1.6:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var alpha := 1.0 - smoothstep(0.6, 1.6, elapsed)
	for i in 3:
		var width := 12.0 + i * 17.0
		draw_polygon([Vector2(-width, -43), Vector2(width, -43), Vector2(width * 0.6, -285), Vector2(-width * 0.6, -285)],
			[Color(tint, alpha * 0.7), Color(tint, alpha * 0.7), Color(tint, 0), Color(tint, 0)])
	draw_arc(Vector2.ZERO, 70.0 + elapsed * 49.0, 0, TAU, 48, Color(tint, alpha), 4, true)
	for i in 12:
		var t := fmod(elapsed + i * 0.19, 1.0)
		draw_rect(Rect2(sin(i * 35.1) * 69, -52 - t * 158, 6, 8), Color(tint, alpha * sin(t * PI)))
