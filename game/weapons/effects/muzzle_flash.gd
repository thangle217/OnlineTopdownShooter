class_name MuzzleFlash
extends Node2D
## Tia lóe ngắn tại đầu nòng súng theo hướng +Y của sprite cầm tay.

var _flash_color := Color(1.0, 0.90, 0.55, 0.92)
var _duration := 0.045
var _remaining := 0.0
var _strip: Texture2D


func _ready() -> void:
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		stop_flash()
		return
	queue_redraw()


func trigger(flash_color: Color, flash_scale: float, duration: float, strip: Texture2D = null) -> void:
	_strip = strip
	_flash_color = flash_color
	_duration = maxf(duration, 0.01)
	_remaining = _duration
	scale = Vector2.ONE * maxf(flash_scale, 0.1)
	rotation = deg_to_rad(randf_range(-6.0, 6.0))
	visible = true
	set_process(true)
	queue_redraw()


func stop_flash() -> void:
	_remaining = 0.0
	visible = false
	set_process(false)


func _draw() -> void:
	if _remaining <= 0.0:
		return
	var ratio := clampf(_remaining / _duration, 0.0, 1.0)
	if _strip != null:
		var size := _strip.get_height()
		var count := maxi(1, floori(float(_strip.get_width()) / size))
		var index := mini(count - 1, floori((1.0 - ratio) * count))
		draw_set_transform(Vector2.ZERO, PI * 0.5)
		draw_texture_rect_region(_strip, Rect2(-4, -10, 20, 20),
				Rect2(size * index, 0, size, size), Color(Color.WHITE, minf(1.0, ratio * 3.0)))
		return
	var main_alpha := _flash_color.a * ratio
	var body_color := Color(_flash_color.r, _flash_color.g, _flash_color.b, main_alpha)
	var rim_color := Color(0.08, 0.10, 0.14, 0.65 * ratio)
	var core_color := Color(1.0, 1.0, 1.0, 0.95 * ratio)

	# Cánh tia lóe hướng +Y (trục bắn của gun.tscn).
	var outer_poly := PackedVector2Array([
		Vector2(-3.5, 0.0),
		Vector2(-5.5, 3.5),
		Vector2(-2.2, 4.0),
		Vector2(0.0, 11.5),
		Vector2(2.2, 4.0),
		Vector2(5.5, 3.5),
		Vector2(3.5, 0.0),
	])
	var rim_poly := PackedVector2Array([
		Vector2(-4.5, -0.5),
		Vector2(-6.5, 3.5),
		Vector2(-2.8, 4.5),
		Vector2(0.0, 12.8),
		Vector2(2.8, 4.5),
		Vector2(6.5, 3.5),
		Vector2(4.5, -0.5),
	])
	draw_colored_polygon(rim_poly, rim_color)
	draw_colored_polygon(outer_poly, body_color)
	draw_circle(Vector2(0.0, 2.2), 2.4 * (0.6 + 0.4 * ratio), core_color)
