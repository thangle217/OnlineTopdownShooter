class_name SmokeCloud
extends Node2D

var definition: GrenadeDefinition
var age := 0.0
var _puffs: Array[Vector2] = []
var _art := preload("res://assets/Chosen assets from raw assets and gen assets/Demo equipment/smoke_puff.png")


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1
	for index in 15:
		var angle := index * 2.39996
		_puffs.append(Vector2.from_angle(angle) * sqrt(index / 15.0))


func _process(delta: float) -> void:
	age += delta
	if age >= definition.duration:
		queue_free()
	else:
		queue_redraw()


func contains(point: Vector2) -> bool:
	return global_position.distance_squared_to(point) < (_expansion() * definition.radius) ** 2


func _expansion() -> float:
	return clampf(age / 0.38, 0.1, 1.0)


func blocks(viewer: Vector2, target: Vector2) -> bool:
	var radius_sq := (_expansion() * definition.radius) ** 2
	var inside := viewer.distance_squared_to(global_position) < radius_sq
	if inside:
		return target.distance_squared_to(global_position) >= radius_sq or viewer.distance_squared_to(target) > definition.inner_vision ** 2
	var closest := Geometry2D.get_closest_point_to_segment(global_position, viewer, target)
	return closest.distance_squared_to(global_position) < radius_sq


func _draw() -> void:
	var expansion := _expansion()
	var fade := clampf((definition.duration - age) / 0.8, 0.0, 1.0)
	for index in _puffs.size():
		var drift := _puffs[index] * definition.radius * 0.7 * expansion
		var size := definition.radius * (0.86 + 0.1 * sin(index * 1.71 + age)) * expansion
		var tint := Color(0.65, 0.74, 0.77, 0.65 * fade)
		draw_texture_rect(_art, Rect2(drift - Vector2.ONE * size * 0.5, Vector2.ONE * size), false, tint)
