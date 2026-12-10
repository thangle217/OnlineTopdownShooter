@tool
extends Control

const TEAM_COLORS := [Color("#54dcff"), Color("#ff817d")]
const TEAM_GROUND := [Color("#25404d"), Color("#493439")]
const COVER := Color("#586d77")
const WATER := Color("#174e61")
const GROUND := Color("#283f3c")
const GRID := Color(0.64, 0.84, 0.84, 0.13)

@export_range(1500.0, 18000.0, 100.0) var visible_world_width := 4900.0:
	set(value):
		visible_world_width = value
		queue_redraw()
@export var arena_size := Vector2(17370, 7335)

var _arena: Node2D
var _cover: Array[PackedVector2Array] = []
var _water: Array[PackedVector2Array] = []
var _flags: Array[Vector2] = []
var _team_areas: Array[PackedVector2Array] = []
var _capture_zones: Array[Vector2] = []
var _heading := 0.0
var _position := Vector2.ZERO


func bind_arena(arena: Node2D) -> void:
	_arena = arena
	_cover.clear()
	_water.clear()
	_flags.clear()
	_team_areas.clear()
	_capture_zones.clear()
	for group_name in ["Walls", "CoverCrates", "Furniture"]:
		var group := arena.get_node_or_null(group_name)
		if group == null:
			continue
		for child in group.find_children("*", "CollisionShape2D", true, false):
			var collider := child as CollisionShape2D
			var rect := collider.shape as RectangleShape2D
			if rect != null and not collider.disabled:
				_cover.append(_to_arena(collider, _corners(Rect2(-rect.size / 2.0, rect.size))))
	var river := arena.get_node_or_null("River")
	if river != null:
		for collider in river.find_children("*", "CollisionPolygon2D", true, false):
			var polygon := collider as CollisionPolygon2D
			if not polygon.disabled:
				_water.append(_to_arena(polygon, polygon.polygon))
	for team_path in ["Objectives/Blue", "Objectives/Red"]:
		var flag := arena.get_node_or_null(team_path + "/FlagBase") as Node2D
		var capture := arena.get_node_or_null(team_path + "/CaptureZone") as Node2D
		var collider := arena.get_node_or_null(team_path + "/TeamArea/Collider") as CollisionShape2D
		var area := PackedVector2Array()
		if collider != null and collider.shape is RectangleShape2D:
			var area_size: Vector2 = collider.shape.size
			area = _to_arena(collider, _corners(Rect2(-area_size / 2.0, area_size)))
		_team_areas.append(area)
		_flags.append(arena.to_local(flag.global_position) if flag != null else Vector2.INF)
		_capture_zones.append(arena.to_local(capture.global_position) if capture != null else Vector2.INF)
	queue_redraw()


func set_player_pose(world_position: Vector2, heading: float) -> void:
	if _arena == null:
		return
	var point := _arena.to_local(world_position)
	if point.is_equal_approx(_position) and is_equal_approx(heading, _heading):
		return
	_position = point
	_heading = heading
	queue_redraw()


func set_flag_position(team: int, world_position: Vector2) -> void:
	if _arena != null and team >= 0 and team < _flags.size():
		_flags[team] = _arena.to_local(world_position) if world_position.is_finite() else Vector2.INF
		queue_redraw()


func _draw() -> void:
	if size.x < 1.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#101d25"))
	var pixels_per_unit := size.x / visible_world_width
	var origin := (size * 0.5) - (_position * pixels_per_unit)
	var region := Rect2(-origin / pixels_per_unit, size / pixels_per_unit)
	if _arena != null:
		draw_rect(Rect2(origin, arena_size * pixels_per_unit), GROUND)
		draw_set_transform(origin, 0.0, Vector2.ONE * pixels_per_unit)
		for team in _team_areas.size():
			var area := _team_areas[team]
			if not area.is_empty():
				draw_colored_polygon(area, TEAM_GROUND[team])
		_draw_shapes(_water, WATER, region)
		draw_set_transform(Vector2.ZERO)
	_draw_grid(origin, pixels_per_unit * 650.0)
	draw_set_transform(origin, 0.0, Vector2.ONE * pixels_per_unit)
	_draw_shapes(_cover, COVER, region)
	draw_set_transform(Vector2.ZERO)
	for team in _flags.size():
		if _capture_zones[team].is_finite():
			var capture := origin + _capture_zones[team] * pixels_per_unit
			draw_arc(capture, 5.0, 0.0, TAU, 16, TEAM_COLORS[team], 1.2, true)
		if _flags[team].is_finite():
			var point := origin + _flags[team] * pixels_per_unit
			draw_line(point + Vector2(-4, -6), point + Vector2(-4, 6), TEAM_COLORS[team], 1.5, true)
			draw_colored_polygon(PackedVector2Array([
				point + Vector2(-3, -6), point + Vector2(6, -4), point + Vector2(-3, 0)
			]), TEAM_COLORS[team])
	var center := size * 0.5
	draw_circle(center, 11.0, Color(0.08, 0.18, 0.24, 0.95), true, -1.0, true)
	draw_arc(center, 10.0, 0.0, TAU, 24, TEAM_COLORS[0], 1.0, true)
	draw_set_transform(center, _heading)
	draw_colored_polygon(PackedVector2Array([Vector2(7, 0), Vector2(-4, 4), Vector2(-2, 0), Vector2(-4, -4)]), Color.WHITE)
	draw_set_transform(Vector2.ZERO)


func _draw_shapes(shapes: Array[PackedVector2Array], color: Color, region: Rect2) -> void:
	for polygon in shapes:
		var bounds := Rect2(polygon[0], Vector2.ZERO)
		for point in polygon:
			bounds = bounds.expand(point)
		if region.intersects(bounds):
			draw_colored_polygon(polygon, color)


func _draw_grid(origin: Vector2, step: float) -> void:
	for column in ceili(size.x / step):
		var x := fposmod(origin.x, step) + column * step
		draw_line(Vector2(x, 0), Vector2(x, size.y), GRID)
	for row in ceili(size.y / step):
		var y := fposmod(origin.y, step) + row * step
		draw_line(Vector2(0, y), Vector2(size.x, y), GRID)


func _to_arena(node: Node2D, points: PackedVector2Array) -> PackedVector2Array:
	var transformed := PackedVector2Array()
	for point in points:
		transformed.append(_arena.to_local(node.to_global(point)))
	return transformed


func _corners(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
