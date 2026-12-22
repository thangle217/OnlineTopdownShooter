extends RefCounted
## Aim and cast use the same check. No actor moves until everyone has an exit.
const TERRAIN := 5
const PADDING := 8.0


static func plan(combat: DemoCombat, spell: SpellCardDefinition, point: Vector2, angle := 0.0) -> Dictionary:
	var space := combat.get_world_2d().direct_space_state
	var footprint := RectangleShape2D.new()
	footprint.size = spell.half_extents() * 2.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = footprint
	query.transform = Transform2D(angle, point)
	query.collision_mask = TERRAIN
	if not space.intersect_shape(query, 1).is_empty():
		return {}

	var moves: Array[Dictionary] = []
	var exclude: Array[RID] = []
	for body in combat.damage_targets():
		if body is PlaytestDummy or (body is DemoPawn and not body.alive):
			continue
		var collider: CollisionShape2D = body.get_node("Collider")
		var radius := (collider.shape as CircleShape2D).radius * collider.global_scale.x
		if spell.covers((body.global_position - point).rotated(-angle), radius):
			moves.append({"body": body, "radius": radius})
			exclude.append(body.get_rid())

	# Reserve the most constrained (largest) bodies first.
	moves.sort_custom(func(a, b): return a.radius > b.radius)
	query.exclude = exclude
	for move in moves:
		if not _reserve(space, query, moves, move, point, spell.half_extents(), angle):
			return {}
	return {"moves": moves}


static func _reserve(space: PhysicsDirectSpaceState2D, query: PhysicsShapeQueryParameters2D,
		moves: Array[Dictionary], move: Dictionary, center: Vector2, half: Vector2, angle: float) -> bool:
	var start: Vector2 = move.body.global_position
	var circle := CircleShape2D.new()
	circle.radius = move.radius
	query.shape = circle
	var edge := half + Vector2.ONE * (circle.radius + PADDING)
	# Generate exits along the four faces in wall coordinates. Sweep in world space.
	var local := (start - center).rotated(-angle)
	var options: Array[Vector2] = []
	for side in [-1.0, 1.0]:
		options.append(center + Vector2(side * edge.x, local.y).rotated(angle))
		for step in [0, -1, 1, -2, 2]:
			var x: float = local.x + step * (circle.radius + PADDING)
			if absf(x) <= edge.x:
				options.append(center + Vector2(x, side * edge.y).rotated(angle))
	options.sort_custom(func(a, b): return start.distance_squared_to(a) < start.distance_squared_to(b))
	for destination in options:
		if _reserved(moves, destination, circle.radius):
			continue
		query.collision_mask = TERRAIN | 2
		query.motion = Vector2.ZERO
		query.transform = Transform2D(0, destination)
		if not space.intersect_shape(query, 1).is_empty():
			continue
		query.collision_mask = TERRAIN
		query.transform = Transform2D(0, start)
		query.motion = destination - start
		if space.cast_motion(query)[0] >= 1.0:
			move.destination = destination
			return true
	return false


static func _reserved(moves: Array[Dictionary], point: Vector2, radius: float) -> bool:
	for move in moves:
		if move.has("destination") and point.distance_to(move.destination) < radius + move.radius + PADDING:
			return true
	return false
