class_name ThrownGrenade
extends Node2D

var definition: GrenadeDefinition
var combat: DemoCombat
var attack: Dictionary
var destination: Vector2
var _age := 0.0
var _art: Sprite2D


func _ready() -> void:
	z_index = 7
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art = Sprite2D.new()
	_art.self_modulate = definition.art_tint
	_art.texture = definition.thrown_texture if definition.thrown_texture != null else definition.inventory_icon
	if _art.texture != null:
		var size := _art.texture.get_size()
		_art.scale = Vector2.ONE * (38.0 / maxf(size.x, size.y))
	add_child(_art)


func _physics_process(delta: float) -> void:
	_age += delta
	var candidate := global_position.move_toward(destination, definition.throw_speed * delta)
	if candidate != global_position:
		var hit := combat.wall_hit(global_position, candidate, 5)
		if hit.is_empty():
			global_position = candidate
		else:
			destination = hit["position"] + hit["normal"] * 5.0
			global_position = destination
		_art.rotation += delta * 8.0
	_art.position.y = -minf(global_position.distance_to(destination) * 0.13, 43.0)
	queue_redraw()
	if _age >= definition.fuse:
		combat.detonate(self)
		queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 17.0, Color(0, 0, 0, 0.48))
	if _art.texture == null:
		draw_rect(Rect2(-11, -11 + _art.position.y, 22, 22), Color("#bca75d"))
