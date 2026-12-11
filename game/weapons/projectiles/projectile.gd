class_name Projectile
extends Sprite2D

@onready var trail: Line2D = $Trail

var _origin := Vector2.ZERO
var _direction := Vector2.RIGHT
var _remaining_range := 0.0
var _shooter: RID
var _attack: Dictionary
var _collision_mask := 0
var _definition: GunDefinition
var _impact_scene: PackedScene
var _flesh_impact_scene: PackedScene
var _surface_pixel_scene: PackedScene
var _linger_duration := 0.0
var _linger_remaining := 0.0


func launch(
	origin: Vector2,
	direction: Vector2,
	definition: GunDefinition,
	shooter: RID,
	collision_mask: int,
	impact_scene: PackedScene,
	flesh_impact_scene: PackedScene = null,
	surface_pixel_scene: PackedScene = null,
	attack: Dictionary = {},
) -> void:
	global_position = origin
	global_rotation = direction.angle()
	texture = definition.projectile_texture
	scale = Vector2.ONE * definition.projectile_scale
	self_modulate = Color.WHITE
	_origin = origin
	_direction = direction
	_remaining_range = definition.projectile_range
	_shooter = shooter
	_attack = attack
	_collision_mask = collision_mask
	_definition = definition
	_impact_scene = impact_scene
	_flesh_impact_scene = flesh_impact_scene
	_surface_pixel_scene = surface_pixel_scene
	_linger_duration = 0.0
	_linger_remaining = 0.0
	_setup_trail(origin, definition)
	set_process(false)
	set_physics_process(true)


func _ready() -> void:
	set_process(false)
	set_physics_process(false)


func _process(delta: float) -> void:
	_linger_remaining -= delta
	if _linger_remaining <= 0.0:
		queue_free()
		return
	if trail != null:
		trail.modulate.a = clampf(_linger_remaining / maxf(_linger_duration, 0.001), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	var step := minf(_remaining_range, _definition.projectile_speed * delta)
	var destination := global_position + _direction * step
	var query := make_hit_query(global_position, destination, _collision_mask, _shooter)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var hit_pos: Vector2 = hit["position"]
		_update_trail(hit_pos)
		resolve_hit(get_parent(), _impact_scene, _definition, hit, _direction, _flesh_impact_scene, _surface_pixel_scene, _attack)
		_finish_flight()
		return

	global_position = destination
	_update_trail(destination)
	_remaining_range -= step
	if _remaining_range <= 0.0:
		_finish_flight()


func _setup_trail(origin: Vector2, definition: GunDefinition) -> void:
	if trail == null:
		return
	if not definition.trail_enabled or definition.trail_length <= 0.0:
		trail.visible = false
		trail.clear_points()
		return

	trail.visible = true
	trail.modulate = Color.WHITE
	trail.width = definition.trail_width

	var width_curve := Curve.new()
	width_curve.add_point(Vector2(0.0, 0.25))
	width_curve.add_point(Vector2(1.0, 1.0))
	trail.width_curve = width_curve

	var c := definition.trail_color
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(c.r, c.g, c.b, 0.0), c])
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	trail.gradient = gradient
	trail.points = PackedVector2Array([origin, origin])


func _update_trail(head_pos: Vector2) -> void:
	if trail == null or not trail.visible or _definition == null:
		return
	var flown := head_pos.distance_to(_origin)
	var len_px := minf(flown, _definition.trail_length)
	var tail_pos := head_pos - _direction * len_px
	trail.points = PackedVector2Array([tail_pos, head_pos])


func _finish_flight() -> void:
	if trail != null and trail.visible and _definition != null and _definition.trail_linger_duration > 0.0 and trail.get_point_count() == 2:
		set_physics_process(false)
		self_modulate.a = 0.0
		_linger_duration = _definition.trail_linger_duration
		_linger_remaining = _linger_duration
		set_process(true)
		return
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
	flesh_impact_scene: PackedScene = null,
	surface_pixel_scene: PackedScene = null,
	attack: Dictionary = {},
) -> void:
	var target: Object = hit["collider"]
	var surface := &"wall"
	if target.has_method(&"get_hit_surface"):
		surface = target.call(&"get_hit_surface")

	if not attack.is_empty():
		HitDamage.apply(target, attack, definition.damage, hit["position"])
	elif target.has_method(&"apply_hit"):
		target.call(&"apply_hit", definition.damage)

	var normal: Vector2 = hit["normal"]
	if surface == &"flesh" and flesh_impact_scene != null:
		if definition.impact_pixel_count > 0:
			var blood := flesh_impact_scene.instantiate() as BloodOoze
			if blood != null:
				world.add_child(blood)
				blood.trigger(hit["position"], direction, normal, definition.impact_pixel_count, definition.impact_pixel_scale)
		return

	if surface_pixel_scene != null and definition.impact_pixel_count > 0:
		var burst := surface_pixel_scene.instantiate() as SurfacePixelBurst
		if burst != null:
			var hit_color := SurfacePixelBurst.resolve_target_color(target)
			world.add_child(burst)
			burst.trigger(
				hit["position"],
				direction,
				normal,
				hit_color,
				definition.impact_pixel_count,
				definition.impact_pixel_scale
			)

	if impact_scene == null or definition.impact_frames == null:
		return
	var impact := impact_scene.instantiate() as AnimatedSprite2D
	world.add_child(impact)
	impact.global_position = hit["position"]
	impact.global_rotation = normal.angle() if normal != Vector2.ZERO else (-direction).angle()
	impact.scale = Vector2.ONE * definition.impact_scale
	impact.sprite_frames = definition.impact_frames
	impact.animation_finished.connect(impact.queue_free)
	impact.play(&"impact")
