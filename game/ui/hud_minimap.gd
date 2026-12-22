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

var overview := false
var _arena: Node2D
var _bridges: Array[Rect2] = []
var _island: Array[Rect2] = []
var _cover: Array[PackedVector2Array] = []
var _water: Array[PackedVector2Array] = []
var _flags: Array[Vector2] = []
var _team_areas: Array[PackedVector2Array] = []
var _capture_zones: Array[Vector2] = []
const SONAR_PERIOD := 3.0
const SONAR_DURATION := 0.95
var _carrier_teams := [-1, -1]
var _carried_here := [false, false]
var _pings := [0.0, 0.0]
var _local_team := 0
var _heading := 0.0
var _position := Vector2.ZERO
var _contacts := PackedVector3Array()
var _boss_point := Vector2.INF
const GOLD := Color("#ffd45a")


func set_contacts(viewer: DemoPawn, pawns: Array[DemoPawn], boss: Node2D) -> void:
	if _arena == null:
		return
	var points := PackedVector3Array()
	for unit in pawns:
		if unit == viewer or not unit.alive:
			continue
		if unit.team_id != viewer.team_id and unit.revealed_for <= 0.0:
			continue
		var p := _arena.to_local(unit.global_position)
		var d := (p - _focus()).abs() * size.x / visible_world_width
		if d.x <= size.x * 0.5 and d.y <= size.y * 0.5:
			points.append(Vector3(p.x, p.y, unit.team_id))
	var marker := _arena.to_local(boss.global_position) if is_instance_valid(boss) and not boss.is_queued_for_deletion() else Vector2.INF
	if points != _contacts or marker != _boss_point:
		_contacts = points
		_boss_point = marker
		queue_redraw()


func _draw_boss() -> void:
	var offset := (_boss_point - _focus()) * size.x / visible_world_width
	var outside := offset.abs().x > size.x * 0.5 or offset.abs().y > size.y * 0.5
	var p := _edge_point(offset) if outside else (size * 0.5 + offset).clamp(Vector2(8, 8), size - Vector2(8, 8))
	if outside:
		var dir := offset.normalized()
		for team in _flags.size():
			if _carrier_teams[team] >= 0 and _offscreen(team) and _edge_point(_relative(team)).distance_to(p) < 19:
				p -= dir * 19
		var side := dir.orthogonal()
		draw_colored_polygon(PackedVector2Array([p + dir * 13, p + dir * 6 - side * 4, p + dir * 6 + side * 4]), GOLD)
	draw_circle(p, 8.0, Color("#111925"))
	draw_circle(p, 7.0, GOLD, false, 1.4, true)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-5,-3), p + Vector2(-2,0), p + Vector2(0,-4), p + Vector2(2,0), p + Vector2(5,-3), p + Vector2(3,3), p + Vector2(-3,3)]), GOLD)


func bind_arena(arena: Node2D) -> void:
	_arena = arena
	_bridges.clear()
	_island.clear()
	var art := arena.get_node_or_null("MinimalVisuals")
	if art != null:
		arena_size = art.map_size
		if art.has_method("bridge_decks"):
			_bridges = art.bridge_decks()
		if art.has_method("boss_footprint"):
			_island = art.boss_footprint()
	_carrier_teams.fill(-1)
	_carried_here.fill(false)
	_pings.fill(0.0)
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


func set_player_pose(world_position: Vector2, heading: float, team := 0) -> void:
	if _arena == null:
		return
	var point := _arena.to_local(world_position)
	if point.is_equal_approx(_position) and is_equal_approx(heading, _heading) and _local_team == team:
		return
	_local_team = team
	_position = point
	_heading = heading
	queue_redraw()


func set_flag_position(team: int, world_position: Vector2, carrier_team := -1, here := false) -> void:
	if _arena == null or team < 0 or team >= _flags.size():
		return
	var point := _arena.to_local(world_position) if world_position.is_finite() else Vector2.INF
	if _flags[team] == point and _carrier_teams[team] == carrier_team and _carried_here[team] == here:
		return
	if _carrier_teams[team] != carrier_team:
		_pings[team] = 0.0
	_flags[team] = point
	_carrier_teams[team] = carrier_team
	_carried_here[team] = here
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or get_tree().paused:
		return
	for team in _flags.size():
		if _carrier_teams[team] < 0 or _carrier_teams[team] == _local_team or not _offscreen(team):
			_pings[team] = 0.0
			continue
		var before: float = _pings[team]
		_pings[team] = fmod(before + delta, SONAR_PERIOD)
		if before <= SONAR_DURATION or _pings[team] <= SONAR_DURATION:
			queue_redraw()


func _focus() -> Vector2:
	return arena_size * 0.5 if overview else _position


func _relative(team: int) -> Vector2:
	return (_flags[team] - _focus()) * size.x / visible_world_width


func _offscreen(team: int) -> bool:
	var p := _relative(team).abs()
	return p.x > size.x * 0.5 or p.y > size.y * 0.5


func _edge_point(offset: Vector2) -> Vector2:
	# Intersect the actual bearing with the inset rectangle, including its corners.
	var bounds := (size * 0.5 - Vector2(14, 14)).max(Vector2.ONE)
	var ratio := (offset.abs() / bounds)
	return size * 0.5 + offset / maxf(1.0, maxf(ratio.x, ratio.y))


func _draw() -> void:
	if size.x < 1.0:
		return
	if not overview:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#101d25"))
	var pixels_per_unit := size.x / visible_world_width
	var origin := (size * 0.5) - (_focus() * pixels_per_unit)
	var region := Rect2(-origin / pixels_per_unit, size / pixels_per_unit)
	if _arena != null:
		draw_rect(Rect2(origin, arena_size * pixels_per_unit), GROUND)
		draw_set_transform(origin, 0.0, Vector2.ONE * pixels_per_unit)
		for team in _team_areas.size():
			var area := _team_areas[team]
			if not area.is_empty():
				draw_colored_polygon(area, TEAM_GROUND[team])
		_draw_shapes(_water, Color("#086080") if overview else WATER, region)
		for deck in _bridges:
			draw_rect(deck, Color("#243246"))
		for part in _island:
			draw_rect(part, Color("#756447"))
		if not _island.is_empty():
			draw_circle(_island[0].get_center(), 560, Color("#e7bd7244"), false, 22)
		draw_set_transform(Vector2.ZERO)
	_draw_grid(origin, pixels_per_unit * 650.0)
	draw_set_transform(origin, 0.0, Vector2.ONE * pixels_per_unit)
	_draw_shapes(_cover, Color("#8196a3") if overview else COVER, region)
	draw_set_transform(Vector2.ZERO)
	for team in _flags.size():
		if _capture_zones[team].is_finite():
			var capture := origin + _capture_zones[team] * pixels_per_unit
			var radius := 14.0 if overview else 5.0
			draw_circle(capture, radius, Color(TEAM_COLORS[team], 0.20))
			draw_arc(capture, radius, 0.0, TAU, 32, TEAM_COLORS[team], 2.2 if overview else 1.2, true)
	for contact in _contacts:
		var dot := origin + Vector2(contact.x, contact.y) * pixels_per_unit
		draw_circle(dot, 4.7, Color("#091424"), true, -1, true)
		draw_circle(dot, 3.3, TEAM_COLORS[int(contact.z)], true, -1, true)
	var center := origin + _position * pixels_per_unit
	if overview:
		draw_circle(center, 16, Color(TEAM_COLORS[_local_team], 0.3))
		draw_circle(center, 13, Color.WHITE, false, 1.5, true)
	draw_circle(center, 11.0, Color(0.08, 0.18, 0.24, 0.95), true, -1.0, true)
	draw_arc(center, 10.0, 0.0, TAU, 24, TEAM_COLORS[_local_team], 1.0, true)
	draw_set_transform(center, _heading)
	draw_colored_polygon(PackedVector2Array([Vector2(7, 0), Vector2(-4, 4), Vector2(-2, 0), Vector2(-4, -4)]), Color.WHITE)
	draw_set_transform(Vector2.ZERO)

	var last_point := Vector2.INF
	for team in _flags.size():
		if not _flags[team].is_finite():
			continue
		var offset := _relative(team)
		var outside := _offscreen(team)
		if outside and _carrier_teams[team] < 0:
			continue
		var location := _edge_point(offset) if outside else size * 0.5 + offset
		if outside and last_point.distance_to(location) < 19.0:
			location -= offset.normalized() * 20.0
		if outside:
			last_point = location
		_draw_marker(team, location, outside, offset.normalized())
	if _boss_point.is_finite():
		_draw_boss()
	if overview:
		draw_rect(Rect2(Vector2.ZERO, size).grow(-1), Color("#91b8c9"), false, 2.0)
		for i in 2:
			var start := Vector2(size.x * i, 0)
			draw_line(start, start + Vector2.DOWN * size.y, TEAM_COLORS[i], 10)


func _draw_marker(team: int, at: Vector2, outside: bool, bearing: Vector2) -> void:
	var ink: Color = TEAM_COLORS[team]
	var backing := Color("#081522")
	var carrier: int = _carrier_teams[team]
	if outside:
		# Only an enemy carrier sends a ping. The triangle stays between pulses.
		var elapsed: float = _pings[team]
		if carrier != _local_team and elapsed < SONAR_DURATION:
			for delay in [0.0, 0.19]:
				var u: float = (elapsed - delay) / (SONAR_DURATION - delay)
				if u >= 0.0 and u < 1.0:
					draw_circle(at, 9.0 + u * 35.0, Color(TEAM_COLORS[carrier], (1.0 - u) * 0.9), false, 1.75, true)
		var normal := bearing.orthogonal()
		draw_colored_polygon(PackedVector2Array([at + bearing * 13, at + bearing * 7 - normal * 4, at + bearing * 7 + normal * 4]), ink)
		draw_circle(at, 8.6, backing, true, -1, true)
		draw_circle(at, 8.1, TEAM_COLORS[carrier], false, 1.5, true)
	elif carrier >= 0 and not _carried_here[team]:
		draw_circle(at, 5.2, backing, true, -1, true)
		draw_circle(at, 3.5, TEAM_COLORS[carrier], true, -1, true)
	var sign_at := at
	if carrier >= 0 and not outside:
		sign_at.y += 12.0 if at.y < 20.0 else -17.0 if _carried_here[team] else -11.0
	sign_at = sign_at.clamp(Vector2(6, 7), size - Vector2(7, 7))
	var pole := sign_at + Vector2(-3.5, -5)
	draw_line(pole, pole + Vector2(0, 10), backing, 3.5, true)
	draw_line(pole, pole + Vector2(0, 10), ink, 1.6, true)
	var cloth := PackedVector2Array([pole, pole + Vector2(9, 1), pole + Vector2(7, 3.5), pole + Vector2(9, 6), pole + Vector2(0, 5), pole])
	draw_polyline(cloth, backing, 2.0, true)
	cloth.resize(5)
	draw_colored_polygon(cloth, ink)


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
