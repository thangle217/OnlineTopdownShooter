class_name DemoNavigation
extends RefCounted

const STEP := 216
const MASK := 5
const SEARCH_RADIUS := 1150.0
const LINKS := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1)]

var _space: PhysicsDirectSpaceState2D
var _graph := AStar2D.new()
var _query := PhysicsShapeQueryParameters2D.new()
var _points := PackedVector2Array()


func build(arena: Node2D, bounds: Vector2, actor_radius: float) -> void:
	_space = arena.get_world_2d().direct_space_state
	var circle := CircleShape2D.new()
	circle.radius = actor_radius + 6.0
	_query.shape = circle
	_query.collision_mask = MASK
	var nodes := {}
	for y in range(STEP / 2, int(bounds.y), STEP):
		for x in range(STEP / 2, int(bounds.x), STEP):
			var world := arena.to_global(Vector2(x, y))
			if point_is_clear(world):
				var index := _points.size()
				_points.append(world)
				_graph.add_point(index, world)
				nodes[Vector2i(x, y)] = index
	for cell: Vector2i in nodes:
		var from: int = nodes[cell]
		for offset: Vector2i in LINKS:
			var key := cell + offset * STEP
			if nodes.has(key):
				var to: int = nodes[key]
				if can_travel(_points[from], _points[to]):
					_graph.connect_points(from, to)
	_add_landmarks(arena)


func point_is_clear(point: Vector2) -> bool:
	_query.motion = Vector2.ZERO
	_query.transform = Transform2D(0.0, point)
	return _space.intersect_shape(_query, 1).is_empty()


func can_travel(start: Vector2, end: Vector2) -> bool:
	_query.transform = Transform2D(0.0, start)
	_query.motion = end - start
	var result := _space.cast_motion(_query)
	return result.size() >= 2 and result[0] >= 0.999


func destination_path(start: Vector2, target: Vector2) -> PackedVector2Array:
	if point_is_clear(target) and can_travel(start, target):
		return PackedVector2Array([target])
	var from := _connection(start)
	var to := _connection(target)
	if from < 0 or to < 0:
		return PackedVector2Array()
	var route := _graph.get_point_path(from, to)
	if not route.is_empty() and point_is_clear(target) and can_travel(route[-1], target):
		route.append(target)
	return route


func _connection(position: Vector2) -> int:
	var best := -1
	var distance := SEARCH_RADIUS ** 2
	for index in _points.size():
		var d := _points[index].distance_squared_to(position)
		if d < distance and can_travel(position, _points[index]):
			best = index
			distance = d
	return best


func _add_landmarks(arena: Node2D) -> void:
	var landmarks: Array[Node] = arena.get_node("Crossings").get_children()
	for team in ["Blue", "Red"]:
		var objective := arena.get_node("Objectives/" + team)
		landmarks.append_array(objective.get_node("GateMarkers").get_children())
		landmarks.append_array(objective.get_node("Spawns").get_children())
		landmarks.append(objective.get_node("CaptureZone"))
		landmarks.append(objective.get_node("FlagBase"))
	for landmark: Node2D in landmarks:
		var point := landmark.global_position
		if not point_is_clear(point):
			continue
		var index := _points.size()
		_graph.add_point(index, point)
		for nearby in _points.size():
			if point.distance_squared_to(_points[nearby]) <= (STEP * 2.5) ** 2 and can_travel(point, _points[nearby]):
				_graph.connect_points(index, nearby)
		_points.append(point)
