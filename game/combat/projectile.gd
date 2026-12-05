class_name Projectile
extends Sprite2D

var _direction := Vector2.RIGHT
var _remaining_range := 0.0
var _shooter: RID
var _collision_mask := 0
var _definition: GunDefinition
var _impact_scene: PackedScene


func launch(
	origin: Vector2,
	direction: Vector2,
	definition: GunDefinition,
	shooter: RID,
	collision_mask: int,
	impact_scene: PackedScene,
) -> void:
	global_position = origin
	global_rotation = direction.angle()
	texture = definition.projectile_texture
	scale = Vector2.ONE * definition.projectile_scale
	_direction = direction
	_remaining_range = definition.projectile_range
	_shooter = shooter
	_collision_mask = collision_mask
	_definition = definition
	_impact_scene = impact_scene
	set_physics_process(true)


func _ready() -> void:
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	var step := minf(_remaining_range, _definition.projectile_speed * delta)
	var destination := global_position + _direction * step
	var query := make_hit_query(global_position, destination, _collision_mask, _shooter)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		resolve_hit(get_parent(), _impact_scene, _definition, hit, _direction)
		queue_free()
		return

	global_position = destination
	_remaining_range -= step
	if _remaining_range <= 0.0:
		queue_free()


static func make_hit_query(from: Vector2, to: Vector2, mask: int, shooter: RID) -> PhysicsRayQueryParameters2D:
	var query := PhysicsRayQueryParameters2D.create(from, to, mask, [shooter])
	query.hit_from_inside = true
	return query


static func resolve_hit(
	world: Node,
	impact_scene: PackedScene,
	definition: GunDefinition,
	hit: Dictionary,
	direction: Vector2,
) -> void:
	var target: Object = hit["collider"]
	if target.has_method(&"apply_hit"):
		target.call(&"apply_hit", definition.damage)

	if impact_scene == null or definition.impact_frames == null:
		return
	var impact := impact_scene.instantiate() as AnimatedSprite2D
	world.add_child(impact)
	impact.global_position = hit["position"]
	var normal: Vector2 = hit["normal"]
	impact.global_rotation = normal.angle() if normal != Vector2.ZERO else (-direction).angle()
	impact.scale = Vector2.ONE * definition.impact_scale
	impact.sprite_frames = definition.impact_frames
	impact.animation_finished.connect(impact.queue_free)
	impact.play(&"impact")
