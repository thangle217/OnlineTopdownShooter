class_name Projectile
extends Sprite2D

const SEGMENTS_PER_WAVE := 16.0
const MAX_TRAIL_SEGMENTS := 24

@onready var trail: Line2D = $Trail

var _flight_time := 0.0
var _origin := Vector2.ZERO
var _direction := Vector2.RIGHT
var _travelled := 0.0
var _remaining_range := 0.0
var _helix_amplitude := 0.0
var _helix_wavelength := 1.0
var _shooter: RID
var _excluded_target: RID
var _volley_hits: Dictionary
var _volley_hit_limit := 0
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
	helix_side := 0.0,
) -> void:
	global_position = origin
	global_rotation = direction.angle()
	texture = definition.projectile_texture
	hframes = definition.projectile_frame_count
	frame = 0
	_flight_time = 0.0
	scale = Vector2.ONE * definition.projectile_scale
	self_modulate = Color.WHITE
	_origin = origin
	_direction = direction
	_travelled = 0.0
	_remaining_range = definition.projectile_range
	_helix_amplitude = definition.helix_amplitude * helix_side
	_helix_wavelength = maxf(definition.helix_wavelength, 1.0)
	_shooter = shooter
	_attack = attack
	_collision_mask = collision_mask
	_definition = definition
	_impact_scene = impact_scene
	_flesh_impact_scene = flesh_impact_scene
	_surface_pixel_scene = surface_pixel_scene
	_linger_duration = 0.0
	_linger_remaining = 0.0
	configure_trail(trail, origin, definition)
	if trail != null and trail.visible and definition.trail_accent.a > 0.0 and is_zero_approx(_helix_amplitude):
		var ribbons := preload("res://game/weapons/effects/ribbon_trail.gd").new()
		trail.add_child(ribbons)
		ribbons.setup(trail, definition)
	set_process(false)
	set_physics_process(true)


func _ready() -> void:
	set_process(false)
	set_physics_process(false)


func share_volley(hits: Dictionary, limit: int, excluded_target: RID) -> void:
	_volley_hits = hits
	_volley_hit_limit = limit
	_excluded_target = excluded_target


func _process(delta: float) -> void:
	_linger_remaining -= delta
	if _linger_remaining <= 0.0:
		queue_free()
		return
	if trail != null:
		trail.modulate.a = clampf(_linger_remaining / maxf(_linger_duration, 0.001), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if hframes > 1:
		_flight_time += delta
		frame = floori(_flight_time * _definition.projectile_fps) % hframes
	var step := minf(_remaining_range, _definition.projectile_speed * delta)
	# Short chords follow the wave closely even at high projectile speeds.
	var segments := 1 if is_zero_approx(_helix_amplitude) else maxi(1, ceili(step * SEGMENTS_PER_WAVE / _helix_wavelength))
	var segment_step := step / segments
	var space := get_world_2d().direct_space_state
	for index in segments:
		var destination := _position_at(_travelled + segment_step)
		var segment := destination - global_position
		var query := make_hit_query(global_position, destination, _collision_mask, _shooter, _excluded_target)
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			var hit_pos: Vector2 = hit["position"]
			var fraction := clampf(global_position.distance_to(hit_pos) / maxf(segment.length(), 0.001), 0.0, 1.0)
			_travelled += segment_step * fraction
			_update_trail(hit_pos)
			var target_id: int = hit["collider_id"]
			var can_damage: bool = _volley_hit_limit == 0 or _volley_hits.get(target_id, 0) < _volley_hit_limit
			var applied := resolve_hit(get_parent(), _impact_scene, _definition, hit, segment.normalized(), _flesh_impact_scene, _surface_pixel_scene, _attack, can_damage)
			if applied and _volley_hit_limit > 0:
				_volley_hits[target_id] = _volley_hits.get(target_id, 0) + 1
			_finish_flight()
			return
		_travelled += segment_step
		global_position = destination
		if not is_zero_approx(_helix_amplitude):
			global_rotation = segment.angle()

	_update_trail(global_position)
	_remaining_range -= step
	if _remaining_range <= 0.0:
		_finish_flight()


func _position_at(distance: float) -> Vector2:
	var lateral := _helix_amplitude * sin(TAU * distance / _helix_wavelength)
	return _origin + _direction * distance + _direction.orthogonal() * lateral


static func configure_trail(trail: Line2D, origin: Vector2, definition: GunDefinition) -> void:
	if trail == null:
		return
	if not definition.trail_enabled or definition.trail_length <= 0.0:
		trail.visible = false
		trail.clear_points()
		return

	trail.visible = true
	trail.modulate = Color.WHITE
	style_trail(trail, definition.trail_width, definition.trail_color)
	trail.points = PackedVector2Array([origin, origin])


static func style_trail(trail: Line2D, width: float, c: Color) -> void:
	trail.width = width

	var width_curve := Curve.new()
	width_curve.add_point(Vector2(0.0, 0.25))
	width_curve.add_point(Vector2(1.0, 1.0))
	trail.width_curve = width_curve

	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(c.r, c.g, c.b, 0.0), c])
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	trail.gradient = gradient


func _update_trail(head_pos: Vector2) -> void:
	if trail == null or not trail.visible or _definition == null:
		return
	var length := minf(_travelled, _definition.trail_length)
	if is_zero_approx(_helix_amplitude):
		trail.points = PackedVector2Array([head_pos - _direction * length, head_pos])
		return
	var segments := clampi(ceili(length * SEGMENTS_PER_WAVE / _helix_wavelength), 1, MAX_TRAIL_SEGMENTS)
	var points := PackedVector2Array()
	points.resize(segments + 1)
	for index in segments:
		var distance := _travelled - length + length * float(index) / float(segments)
		points[index] = _position_at(distance)
	points[segments] = head_pos
	trail.points = points


func _finish_flight() -> void:
	if trail != null and trail.visible and _definition != null and _definition.trail_linger_duration > 0.0 and trail.get_point_count() >= 2:
		set_physics_process(false)
		self_modulate.a = 0.0
		_linger_duration = _definition.trail_linger_duration
		_linger_remaining = _linger_duration
		set_process(true)
		return
	queue_free()


static func make_hit_query(from: Vector2, to: Vector2, mask: int, shooter: RID, excluded_target := RID()) -> PhysicsRayQueryParameters2D:
	var exclusions: Array[RID] = [shooter]
	if excluded_target.is_valid():
		exclusions.append(excluded_target)
	var query := PhysicsRayQueryParameters2D.create(from, to, mask, exclusions)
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
	can_damage := true,
) -> bool:
	var target: Object = hit["collider"]
	var surface := &"wall"
	if target.has_method(&"get_hit_surface"):
		surface = target.call(&"get_hit_surface")

	var applied := false
	if can_damage:
		if not attack.is_empty():
			applied = HitDamage.apply(target, attack, definition.damage, hit["position"], direction)
		elif target.has_method(&"apply_hit"):
			target.call(&"apply_hit", definition.damage)
			applied = true

	var normal: Vector2 = hit["normal"]
	if surface == &"flesh" and flesh_impact_scene != null:
		if definition.impact_pixel_count > 0:
			var blood := flesh_impact_scene.instantiate() as BloodOoze
			if blood != null:
				world.add_child(blood)
				blood.trigger(hit["position"], direction, normal, definition.impact_pixel_count, definition.impact_pixel_scale)
		if not definition.impact_on_actors:
			return applied
	else:
		surface_debris(world, surface_pixel_scene, definition, hit, direction)

	show_impact(world, impact_scene, definition, hit["position"], normal if normal != Vector2.ZERO else -direction)
	return applied


static func show_impact(world: Node, impact_scene: PackedScene, definition: GunDefinition, point: Vector2, direction: Vector2) -> void:
	if impact_scene == null or definition.impact_frames == null:
		return
	var impact := impact_scene.instantiate() as AnimatedSprite2D
	world.add_child(impact)
	impact.global_position = point
	impact.global_rotation = direction.angle()
	impact.scale = Vector2.ONE * definition.impact_scale
	impact.sprite_frames = definition.impact_frames
	impact.animation_finished.connect(impact.queue_free)
	impact.play(&"impact")

static func surface_debris(world: Node, scene: PackedScene, definition: GunDefinition, hit: Dictionary, direction: Vector2) -> void:
	if scene == null or definition.impact_pixel_count <= 0 or definition.impact_pixel_distance <= 0:
		return
	if world.get_tree().get_node_count_in_group(&"surface_debris") >= 48:
		return
	var burst := scene.instantiate() as SurfacePixelBurst
	world.add_child(burst)
	burst.add_to_group(&"surface_debris")
	burst.trigger(hit.position, direction, hit.normal, SurfacePixelBurst.resolve_target_color(hit.collider),
		definition.impact_pixel_count, definition.impact_pixel_scale, definition.impact_pixel_distance, definition.impact_pixel_slide_seconds)
