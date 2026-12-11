class_name FragShard
extends Node2D

var _direction: Vector2
var _remaining: float
var _travelled := 0.0
var _definition: GrenadeDefinition
var _attack: Dictionary
var _target_hits: Dictionary


func setup(direction: Vector2, definition: GrenadeDefinition, attack: Dictionary, target_hits: Dictionary) -> void:
	_direction = direction
	_definition = definition
	_attack = attack
	_target_hits = target_hits
	_remaining = definition.shard_range
	rotation = direction.angle()
	z_index = 7


func _physics_process(delta: float) -> void:
	var step := minf(_definition.shard_speed * delta, _remaining)
	var destination := global_position + _direction * step
	var query := PhysicsRayQueryParameters2D.create(global_position, destination, 3)
	query.hit_from_inside = true
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var target: Object = hit["collider"]
		var id := target.get_instance_id()
		if _target_hits.get(id, 0) < _definition.max_hits_per_target:
			if HitDamage.apply(target, _attack, _definition.shard_damage, hit["position"]):
				_target_hits[id] = _target_hits.get(id, 0) + 1
		queue_free()
		return
	global_position = destination
	_remaining -= step
	_travelled += step
	queue_redraw()
	if _remaining <= 0.0:
		queue_free()


func _draw() -> void:
	draw_rect(Rect2(-5, -3, 12, 6), Color("#fff4b5"))
	var tail := minf(_travelled, _definition.trail_length)
	for i in 3:
		var length := tail / 3.0
		var tint := _definition.trail_color
		tint.a *= 0.72 - 0.19 * i
		draw_rect(Rect2(-length * (i + 1), -2, length, 4 - i), tint)
