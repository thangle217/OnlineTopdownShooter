@tool
class_name OutpostMinimalVisuals
extends Node2D
## Vẽ bản đồ Outpost v4 theo phong cách tối giản 1 mặt từ trên xuống (kiểu survev.io + Blue-Black).
## Tự đọc collider thực tế từ các node anh em để hình ảnh luôn khớp 100% và sắc nét ở mọi mức zoom.

@export_group("Palette - Grass & Grid")
@export var map_size := Vector2(17370.0, 7335.0):
	set(value):
		map_size = value
		queue_redraw()
@export var grass_color := Color("#334322"):
	set(value):
		grass_color = value
		queue_redraw()
@export var clearing_color := Color("#455630"):
	set(value):
		clearing_color = value
		queue_redraw()
@export var clearing_rim_color := Color("#55693c"):
	set(value):
		clearing_rim_color = value
		queue_redraw()
@export_range(48.0, 512.0, 4.0) var grid_cell_size := 144.0:
	set(value):
		grid_cell_size = value
		queue_redraw()
@export_range(2, 12, 1) var major_grid_step := 5:
	set(value):
		major_grid_step = value
		queue_redraw()
@export var grid_minor_color := Color(0.08, 0.12, 0.05, 0.24):
	set(value):
		grid_minor_color = value
		queue_redraw()
@export var grid_major_color := Color(0.05, 0.08, 0.03, 0.44):
	set(value):
		grid_major_color = value
		queue_redraw()
@export var grid_tick_color := Color(0.60, 0.74, 0.46, 0.34):
	set(value):
		grid_tick_color = value
		queue_redraw()
@export var show_tactical_markings := true:
	set(value):
		show_tactical_markings = value
		queue_redraw()
@export var tactical_line_color := Color(0.70, 0.84, 0.56, 0.15):
	set(value):
		tactical_line_color = value
		queue_redraw()

@export_group("Palette - Water & Boss Arena")
@export var bank_outline_color := Color("#19221f"):
	set(value):
		bank_outline_color = value
		queue_redraw()
@export var bank_stone_color := Color("#6a624d"):
	set(value):
		bank_stone_color = value
		queue_redraw()
@export var water_shallow_color := Color("#19778f"):
	set(value):
		water_shallow_color = value
		queue_redraw()
@export var water_deep_color := Color("#0e5a6d"):
	set(value):
		water_deep_color = value
		queue_redraw()
@export var water_ripple_color := Color(0.38, 0.82, 0.90, 0.28):
	set(value):
		water_ripple_color = value
		queue_redraw()
@export var boss_step_color := Color("#dfb97c"):
	set(value):
		boss_step_color = value
		queue_redraw()
@export var boss_sand_color := Color("#c79a5b"):
	set(value):
		boss_sand_color = value
		queue_redraw()
@export var boss_core_color := Color("#d8a863"):
	set(value):
		boss_core_color = value
		queue_redraw()
@export var boss_sigil_color := Color("#7d582b"):
	set(value):
		boss_sigil_color = value
		queue_redraw()
@export var boss_outline_color := Color("#2a2115"):
	set(value):
		boss_outline_color = value
		queue_redraw()

@export_group("Palette - Bases & Bridges")
@export var base_floor_color := Color("#1f2630"):
	set(value):
		base_floor_color = value
		queue_redraw()
@export var base_grid_color := Color("#2b3545"):
	set(value):
		base_grid_color = value
		queue_redraw()
@export var bridge_deck_color := Color("#252f3d"):
	set(value):
		bridge_deck_color = value
		queue_redraw()
@export var bridge_joint_color := Color("#354356"):
	set(value):
		bridge_joint_color = value
		queue_redraw()
@export var blue_team_color := Color("#3fa7ff"):
	set(value):
		blue_team_color = value
		queue_redraw()
@export var red_team_color := Color("#f05650"):
	set(value):
		red_team_color = value
		queue_redraw()

@export_group("Palette - Walls & Covers (1-Face)")
@export var wall_fill_color := Color("#1d2733"):
	set(value):
		wall_fill_color = value
		queue_redraw()
@export var wall_trim_color := Color("#6784a1"):
	set(value):
		wall_trim_color = value
		queue_redraw()
@export var wall_gate_trim_color := Color("#88add0"):
	set(value):
		wall_gate_trim_color = value
		queue_redraw()
@export var wall_outline_color := Color("#0b1016"):
	set(value):
		wall_outline_color = value
		queue_redraw()
@export var crate_fill_color := Color("#4c5c3e"):
	set(value):
		crate_fill_color = value
		queue_redraw()
@export var crate_inner_color := Color("#5f714e"):
	set(value):
		crate_inner_color = value
		queue_redraw()
@export var crate_outline_color := Color("#141b10"):
	set(value):
		crate_outline_color = value
		queue_redraw()
@export var boss_cover_fill_color := Color("#8f7754"):
	set(value):
		boss_cover_fill_color = value
		queue_redraw()
@export var boss_cover_trim_color := Color("#c9b08a"):
	set(value):
		boss_cover_trim_color = value
		queue_redraw()
@export var contact_shadow_color := Color(0.0, 0.0, 0.0, 0.22):
	set(value):
		contact_shadow_color = value
		queue_redraw()
@export_group("Editor Preview")
## Shows geometry guides in the 2D editor without changing physics.
@export var show_collision_overlays := false:
	set(value):
		show_collision_overlays = value
		if Engine.is_editor_hint() and is_node_ready():
			_update_collision_overlays()

@export_tool_button("Refresh Layout Art") var refresh_layout_art := queue_redraw

const _BASE_GATE_WALL_NAMES := {
	&"Body05": true, &"Body06": true,
	&"Body07": true, &"Body08": true,
	&"Body11": true, &"Body12": true,
	&"Body13": true, &"Body14": true,
}

const _BOSS_COVER_NAMES := {
	&"Body13": true, &"Body14": true,
	&"Body15": true, &"Body16": true,
}

# 5 mảng cỏ nhạt phẳng mỗi bên (tọa độ chuẩn hóa theo layout-v4 360x152, đối xứng qua tâm map).
const _LEFT_CLEARINGS_NORM := [
	[Vector2(65, 22), Vector2(74, 16), Vector2(92, 17), Vector2(104, 23), Vector2(102, 31), Vector2(86, 32), Vector2(70, 30)],
	[Vector2(112, 42), Vector2(123, 39), Vector2(132, 47), Vector2(132, 57), Vector2(120, 60), Vector2(109, 53)],
	[Vector2(76, 68), Vector2(90, 62), Vector2(104, 66), Vector2(114, 76), Vector2(104, 86), Vector2(90, 90), Vector2(76, 84)],
	[Vector2(112, 92), Vector2(120, 92), Vector2(132, 95), Vector2(132, 105), Vector2(123, 113), Vector2(112, 110)],
	[Vector2(65, 122), Vector2(70, 122), Vector2(86, 120), Vector2(102, 121), Vector2(104, 129), Vector2(92, 135), Vector2(74, 136)],
]


func _ready() -> void:
	# Floor at -15, death markers at -14, solid cover at -13.
	if not Engine.is_editor_hint():
		var cover := Node2D.new()
		cover.name = "SolidCover"
		cover.z_index = 2
		cover.draw.connect(_draw_walls.bind(cover))
		cover.draw.connect(_draw_covers.bind(cover))
		add_child(cover)
	_update_collision_overlays()
	queue_redraw()


func _update_collision_overlays() -> void:
	var show_shapes := not Engine.is_editor_hint() or show_collision_overlays
	var arena := get_parent()
	for shape_type in ["CollisionShape2D", "CollisionPolygon2D"]:
		for shape in arena.find_children("*", shape_type, true, false):
			shape.visible = show_shapes


func get_body_hit_color(body: Node) -> Color:
	if body == null or body.get_parent() == null:
		return wall_trim_color
	var group_name := body.get_parent().name
	match group_name:
		&"Walls":
			if _BASE_GATE_WALL_NAMES.has(body.name):
				return wall_gate_trim_color
			return wall_fill_color.lerp(wall_trim_color, 0.48)
		&"CoverCrates":
			if _BOSS_COVER_NAMES.has(body.name):
				return boss_cover_fill_color
			return crate_inner_color
		&"Furniture":
			return Color("#526655")
		&"Bounds":
			return wall_trim_color
	return wall_trim_color


func _draw() -> void:
	_draw_grass_and_clearings()
	_draw_grass_grid()
	_draw_tactical_markings()
	_draw_bases()
	_draw_bridges()
	_draw_boss_island()
	_draw_river()
	_draw_objectives()
	if Engine.is_editor_hint():
		_draw_walls(self)
		_draw_covers(self)


func _draw_grass_and_clearings() -> void:
	draw_rect(Rect2(Vector2.ZERO, map_size), grass_color, true)
	var scale_x := map_size.x / 360.0
	var scale_y := map_size.y / 152.0
	for poly_norm in _LEFT_CLEARINGS_NORM:
		var left_pts := PackedVector2Array()
		var right_pts := PackedVector2Array()
		for pt in poly_norm:
			var world_pt := Vector2(pt.x * scale_x, pt.y * scale_y)
			left_pts.append(world_pt)
			right_pts.append(Vector2(map_size.x - world_pt.x, world_pt.y))
		_draw_closed_clearing(left_pts)
		_draw_closed_clearing(right_pts)


func _draw_closed_clearing(pts: PackedVector2Array) -> void:
	draw_colored_polygon(pts, clearing_color)
	var outline_pts := PackedVector2Array(pts)
	outline_pts.append(pts[0])
	draw_polyline(outline_pts, Color(clearing_rim_color.r, clearing_rim_color.g, clearing_rim_color.b, 0.35), 4.0, false)


func _draw_grass_grid() -> void:
	if grid_cell_size <= 8.0:
		return
	var cols := int(ceil(map_size.x / grid_cell_size))
	var rows := int(ceil(map_size.y / grid_cell_size))

	for i in range(1, cols):
		var x := i * grid_cell_size
		var is_major := (i % major_grid_step) == 0
		draw_line(
			Vector2(x, 0.0),
			Vector2(x, map_size.y),
			grid_major_color if is_major else grid_minor_color,
			3.0 if is_major else 1.5,
			false
		)

	for j in range(1, rows):
		var y := j * grid_cell_size
		var is_major := (j % major_grid_step) == 0
		draw_line(
			Vector2(0.0, y),
			Vector2(map_size.x, y),
			grid_major_color if is_major else grid_minor_color,
			3.0 if is_major else 1.5,
			false
		)

	# Dấu chữ thập '+' cách điệu nhẹ tại giao điểm major để nền bớt đơn điệu nhưng vẫn sạch.
	var tick_arm := 12.0
	for i in range(major_grid_step, cols, major_grid_step):
		var x := i * grid_cell_size
		for j in range(major_grid_step, rows, major_grid_step):
			var y := j * grid_cell_size
			draw_line(Vector2(x - tick_arm, y), Vector2(x + tick_arm, y), grid_tick_color, 3.0, false)
			draw_line(Vector2(x, y - tick_arm), Vector2(x, y + tick_arm), grid_tick_color, 3.0, false)


func _draw_tactical_markings() -> void:
	if not show_tactical_markings:
		return
	var mid_x := map_size.x * 0.5
	var mid_y := map_size.y * 0.5

	# Trục dẫn hướng trung lộ mờ nối hai bên FlagBase tới đảo Boss.
	_draw_dashed_line(Vector2(2800.0, mid_y), Vector2(6400.0, mid_y), tactical_line_color, 4.0, 36.0, 28.0)
	_draw_dashed_line(Vector2(map_size.x - 2800.0, mid_y), Vector2(map_size.x - 6400.0, mid_y), tactical_line_color, 4.0, 36.0, 28.0)

	# Đường dẫn hướng mảnh từ 2 cổng base ra hướng 2 cầu.
	for side_dir: float in [-1.0, 1.0]:
		var gate_x := 2300.0 if side_dir > 0.0 else map_size.x - 2300.0
		var bridge_entry_x := 7000.0 if side_dir > 0.0 else map_size.x - 7000.0
		_draw_dashed_line(Vector2(gate_x, 540.0), Vector2(bridge_entry_x, 1314.0), tactical_line_color, 3.5, 30.0, 34.0)
		_draw_dashed_line(Vector2(gate_x, 6768.0), Vector2(bridge_entry_x, 6048.0), tactical_line_color, 3.5, 30.0, 34.0)


func _draw_bases() -> void:
	_draw_single_team_base(&"Blue", true)
	_draw_single_team_base(&"Red", false)


func _draw_single_team_base(team_name: StringName, is_left: bool) -> void:
	var team_node := get_node_or_null("../Objectives/" + String(team_name))
	var team_color := blue_team_color if is_left else red_team_color
	var base_rect := Rect2(0.0, 0.0, 2016.0, map_size.y) if is_left else Rect2(map_size.x - 2016.0, 0.0, 2016.0, map_size.y)

	var team_area := team_node.get_node_or_null("TeamArea") as Area2D if team_node != null else null
	if team_area != null:
		var shape_node := team_area.get_node_or_null("Collider") as CollisionShape2D
		if shape_node != null and shape_node.shape is RectangleShape2D:
			var sz := (shape_node.shape as RectangleShape2D).size
			base_rect = Rect2(team_area.position - sz * 0.5, sz)

	# Nền sàn base xanh-đen phẳng + lưới gạch kiến trúc mảnh.
	draw_rect(base_rect, base_floor_color, true)
	var step := grid_cell_size
	var x := floorf(base_rect.position.x / step) * step
	while x <= base_rect.end.x:
		if x >= base_rect.position.x:
			draw_line(Vector2(x, base_rect.position.y), Vector2(x, base_rect.end.y), base_grid_color, 2.0, false)
		x += step
	var y := step
	while y < base_rect.end.y:
		draw_line(Vector2(base_rect.position.x, y), Vector2(base_rect.end.x, y), base_grid_color, 2.0, false)
		y += step

	# Vạch định giới TeamArea bên trong căn cứ.
	var border_x := base_rect.end.x - 10.0 if is_left else base_rect.position.x + 10.0
	draw_line(
		Vector2(border_x, 140.0),
		Vector2(border_x, map_size.y - 140.0),
		Color(team_color.r, team_color.g, team_color.b, 0.18),
		6.0,
		false
	)

	# Polish 2 cổng ra vào Bắc & Nam dựa theo GateMarkers.
	var gate_markers := team_node.get_node_or_null("GateMarkers") if team_node != null else null
	var gate_positions: Array[Vector2] = [
		Vector2(2106.0 if is_left else map_size.x - 2106.0, 540.0),
		Vector2(2106.0 if is_left else map_size.x - 2106.0, 6768.0),
	]
	if gate_markers != null:
		var north := gate_markers.get_node_or_null("North") as Marker2D
		var south := gate_markers.get_node_or_null("South") as Marker2D
		if north != null:
			gate_positions[0] = north.position
		if south != null:
			gate_positions[1] = south.position

	for gate_pos in gate_positions:
		var gate_rect := Rect2(gate_pos.x - 94.0, gate_pos.y - 216.0, 188.0, 432.0)
		draw_rect(gate_rect, Color(0.10, 0.13, 0.18, 0.94), true)
		draw_rect(gate_rect, Color(team_color.r, team_color.g, team_color.b, 0.55), false, 4.0)
		# Vạch ngưỡng sáng màu đội ngay giữa cửa cổng.
		draw_rect(
			Rect2(gate_pos.x - 16.0, gate_pos.y - 202.0, 32.0, 404.0),
			Color(team_color.r, team_color.g, team_color.b, 0.72),
			true
		)
		draw_rect(
			Rect2(gate_pos.x - 5.0, gate_pos.y - 194.0, 10.0, 388.0),
			Color(0.88, 0.96, 1.0, 0.78) if is_left else Color(1.0, 0.88, 0.88, 0.78),
			true
		)
		# Hai mũi tên chevron hướng ra chiến trường.
		var dir_x := 1.0 if is_left else -1.0
		for chevron_offset: float in [-64.0, 64.0]:
			var cy := gate_pos.y + chevron_offset
			var tip := Vector2(gate_pos.x + dir_x * 68.0, cy)
			var top_wing := Vector2(gate_pos.x + dir_x * 36.0, cy - 26.0)
			var bot_wing := Vector2(gate_pos.x + dir_x * 36.0, cy + 26.0)
			draw_polyline(
				PackedVector2Array([top_wing, tip, bot_wing]),
				Color(team_color.r, team_color.g, team_color.b, 0.65),
				6.0,
				false
			)


func _draw_bridges() -> void:
	for rect in bridge_decks():
		_draw_single_bridge(rect)


# Shared with both tactical maps. Follow the rail colliders when moved in the editor.
func bridge_decks() -> Array[Rect2]:
	return [
		_bridge_rect(&"Body87", &"Body88", Rect2(7398.0, 864.0, 2574.0, 945.0)),
		_bridge_rect(&"Body89", &"Body90", Rect2(7398.0, 5589.0, 2574.0, 918.0))
	]


func _bridge_rect(top_rail_name: StringName, bot_rail_name: StringName, deck_rect: Rect2) -> Rect2:
	var walls_node := get_node_or_null("../Walls")
	if walls_node != null:
		var top_rail := walls_node.get_node_or_null(String(top_rail_name)) as StaticBody2D
		var bot_rail := walls_node.get_node_or_null(String(bot_rail_name)) as StaticBody2D
		if top_rail != null and bot_rail != null:
			var top_col := top_rail.get_node_or_null("Collider") as CollisionShape2D
			if top_col != null and top_col.shape is RectangleShape2D:
				var w := (top_col.shape as RectangleShape2D).size.x
				var x0 := top_rail.position.x - w * 0.5
				var y0 := top_rail.position.y - 30.0
				var y1 := bot_rail.position.y + 30.0
				deck_rect = Rect2(x0, y0, w, y1 - y0)
	return deck_rect


func _draw_single_bridge(deck_rect: Rect2) -> void:

	# Bóng cầu đổ xuống mặt nước.
	draw_rect(Rect2(deck_rect.position + Vector2(0.0, 22.0), deck_rect.size), Color(0.02, 0.14, 0.18, 0.45), true)
	# Mặt sàn cầu blue-black phẳng sạch.
	draw_rect(deck_rect, bridge_deck_color, true)
	# Khe nối các tấm bản mặt cầu.
	var plank_step := 214.5
	var px := deck_rect.position.x + plank_step
	while px < deck_rect.end.x - 20.0:
		draw_line(Vector2(px, deck_rect.position.y), Vector2(px, deck_rect.end.y), bridge_joint_color, 3.0, false)
		px += plank_step
	# Vạch tim cầu mảnh ở giữa để dễ căn hướng chạy.
	var mid_y := deck_rect.get_center().y
	_draw_dashed_line(
		Vector2(deck_rect.position.x + 80.0, mid_y),
		Vector2(deck_rect.end.x - 80.0, mid_y),
		Color(0.55, 0.68, 0.80, 0.25),
		5.0,
		64.0,
		44.0
	)
	# Viền đầu cầu trái/phải.
	draw_rect(Rect2(deck_rect.position.x, deck_rect.position.y, 18.0, deck_rect.size.y), wall_trim_color, true)
	draw_rect(Rect2(deck_rect.end.x - 18.0, deck_rect.position.y, 18.0, deck_rect.size.y), wall_trim_color, true)


func boss_footprint() -> Array[Rect2]:
	var center := Vector2(8685.0, 3663.0)
	var boss_marker := get_node_or_null("../Objectives/BossSpawn") as Marker2D
	if boss_marker != null:
		center = boss_marker.position

	# Lối cầu cát tây/đông nối bờ với đảo Boss.
	var apron_rect := Rect2(center.x - 2160.0, center.y - 590.0, 4320.0, 1180.0)
	var outer_rect := Rect2(center.x - 1780.0, center.y - 1060.0, 3560.0, 2120.0)
	var core_rect := Rect2(center.x - 1480.0, center.y - 1255.0, 2960.0, 2510.0)
	return [apron_rect, outer_rect, core_rect]


func _draw_boss_island() -> void:
	var parts := boss_footprint()
	var apron_rect := parts[0]
	var outer_rect := parts[1]
	var core_rect := parts[2]
	var center := core_rect.get_center()

	# Viền bóng bờ cát dưới nước.
	for r: Rect2 in [apron_rect, outer_rect, core_rect]:
		draw_rect(Rect2(r.position - Vector2(18.0, 18.0), r.size + Vector2(36.0, 36.0)), boss_outline_color, true)
	draw_rect(apron_rect, boss_step_color, true)
	draw_rect(outer_rect, boss_step_color, true)
	draw_rect(core_rect, boss_sand_color, true)

	# Viền bậc trong tinh gọn.
	var inner_arena := Rect2(core_rect.position + Vector2(90.0, 90.0), core_rect.size - Vector2(180.0, 180.0))
	draw_rect(inner_arena, Color(boss_step_color.r, boss_step_color.g, boss_step_color.b, 0.40), false, 6.0)

	# Họa tiết tâm đấu trường Boss tối giản nhưng nổi bật.
	draw_circle(center, 560.0, Color(boss_step_color.r, boss_step_color.g, boss_step_color.b, 0.35))
	draw_arc(center, 560.0, 0.0, TAU, 64, boss_sigil_color, 8.0, false)
	draw_arc(center, 490.0, 0.0, TAU, 64, Color(boss_sigil_color.r, boss_sigil_color.g, boss_sigil_color.b, 0.45), 4.0, false)
	draw_circle(center, 290.0, boss_core_color)
	draw_arc(center, 290.0, 0.0, TAU, 48, boss_sigil_color, 7.0, false)
	draw_circle(center, 96.0, Color(0.92, 0.74, 0.44, 1.0))
	draw_arc(center, 96.0, 0.0, TAU, 32, boss_sigil_color, 6.0, false)

	# 8 vạch chia la bàn quanh vòng Boss.
	for i in range(8):
		var ang := i * (TAU / 8.0)
		var dir := Vector2.from_angle(ang)
		draw_line(center + dir * 320.0, center + dir * 560.0, Color(boss_sigil_color.r, boss_sigil_color.g, boss_sigil_color.b, 0.55), 6.0, false)


func _draw_river() -> void:
	var river_node := get_node_or_null("../River")
	if river_node == null:
		return

	var water_polys: Array[PackedVector2Array] = []
	for child in river_node.get_children():
		if child is CollisionPolygon2D:
			var poly := (child as CollisionPolygon2D).polygon
			if poly.size() >= 3:
				water_polys.append(poly)

	# Lớp 1: Viền ngoài tối & bờ đá gọn ôm quanh từng khúc sông.
	for poly in water_polys:
		var bank_poly := _expand_polygon_x(poly, 54.0)
		var outline_poly := _expand_polygon_x(poly, 68.0)
		draw_colored_polygon(outline_poly, bank_outline_color)
		draw_colored_polygon(bank_poly, bank_stone_color)

	# Lớp 2: Dải nước nông ven bờ.
	for poly in water_polys:
		draw_colored_polygon(poly, water_shallow_color)

	# Lớp 3: Nước sâu ở lòng sông + gợn dòng chảy tối giản.
	for poly in water_polys:
		var deep_poly := _expand_polygon_x(poly, -110.0)
		draw_colored_polygon(deep_poly, water_deep_color)
		_draw_minimal_water_ripples(deep_poly)


func _expand_polygon_x(poly: PackedVector2Array, delta_x: float) -> PackedVector2Array:
	var min_x := INF
	var max_x := -INF
	for p in poly:
		min_x = minf(min_x, p.x)
		max_x = maxf(max_x, p.x)
	var mid_x := (min_x + max_x) * 0.5
	var out := PackedVector2Array()
	for p in poly:
		var sign_x := -1.0 if p.x < mid_x else 1.0
		out.append(Vector2(p.x + sign_x * delta_x, p.y))
	return out


func _draw_minimal_water_ripples(deep_poly: PackedVector2Array) -> void:
	var min_y := INF
	var max_y := -INF
	var sum_x := 0.0
	for p in deep_poly:
		min_y = minf(min_y, p.y)
		max_y = maxf(max_y, p.y)
		sum_x += p.x
	var cx := sum_x / float(deep_poly.size())
	var y := min_y + 130.0
	var idx := 0
	while y < max_y - 120.0:
		var lane_offset := -260.0 if (idx % 3) == 0 else (260.0 if (idx % 3) == 1 else 0.0)
		var seg_len := 130.0 if (idx % 2) == 0 else 180.0
		var x := cx + lane_offset
		draw_line(Vector2(x, y), Vector2(x, y + seg_len), water_ripple_color, 7.0, false)
		y += 195.0
		idx += 1


func _draw_objectives() -> void:
	var objectives := get_node_or_null("../Objectives")
	if objectives == null:
		return
	_draw_team_objectives(objectives.get_node_or_null("Blue"), blue_team_color)
	_draw_team_objectives(objectives.get_node_or_null("Red"), red_team_color)


func _draw_team_objectives(team_node: Node, team_color: Color) -> void:
	if team_node == null:
		return

	# CaptureZone (vùng tròn nộp cờ trong căn cứ).
	var cap := team_node.get_node_or_null("CaptureZone") as Area2D
	if cap != null:
		var radius := 288.0
		var cap_col := cap.get_node_or_null("Collider") as CollisionShape2D
		if cap_col != null and cap_col.shape is CircleShape2D:
			radius = (cap_col.shape as CircleShape2D).radius
		draw_circle(cap.position, radius, Color(team_color.r, team_color.g, team_color.b, 0.14))
		draw_arc(cap.position, radius, 0.0, TAU, 64, team_color, 12.0, false)
		draw_arc(cap.position, radius * 0.72, 0.0, TAU, 48, Color(team_color.r, team_color.g, team_color.b, 0.45), 4.0, false)
		for i in range(4):
			var dir := Vector2.from_angle(i * PI * 0.5)
			draw_line(cap.position + dir * (radius - 26.0), cap.position + dir * (radius + 18.0), team_color, 8.0, false)

	# 5 điểm Spawn trong căn cứ.
	var spawns := team_node.get_node_or_null("Spawns")
	if spawns != null:
		for s in spawns.get_children():
			if s is Marker2D:
				var pos := (s as Marker2D).position
				draw_circle(pos, 28.0, Color(team_color.r, team_color.g, team_color.b, 0.25))
				draw_arc(pos, 28.0, 0.0, TAU, 24, team_color, 4.0, false)
				draw_circle(pos, 8.0, team_color)

	# FlagBase ngoài tường căn cứ (bệ đá tối giản + cờ 2D sạch).
	var flag := team_node.get_node_or_null("FlagBase") as Area2D
	if flag != null:
		var fp := flag.position
		var radius := 48.0
		var flag_col := flag.get_node_or_null("Collider") as CollisionShape2D
		if flag_col != null and flag_col.shape is CircleShape2D:
			radius = (flag_col.shape as CircleShape2D).radius
		# Vòng định vị chiến thuật mờ ngoài bia cờ.
		if show_tactical_markings:
			draw_arc(fp, 190.0, 0.0, TAU, 48, Color(team_color.r, team_color.g, team_color.b, 0.18), 4.0, false)
		# Đế bia cờ 1 mặt phẳng.
		draw_circle(fp + Vector2(6.0, 6.0), radius + 24.0, contact_shadow_color)
		draw_circle(fp, radius + 22.0, wall_outline_color)
		draw_circle(fp, radius + 14.0, wall_fill_color)
		draw_arc(fp, radius + 8.0, 0.0, TAU, 32, wall_trim_color, 4.0, false)
		draw_circle(fp, radius * 0.72, team_color)
		draw_circle(fp, radius * 0.30, Color(0.95, 0.98, 1.0, 0.90))


func _draw_walls(layer: Node2D) -> void:
	var walls_node := get_node_or_null("../Walls")
	if walls_node == null:
		return
	var bodies := _collect_rect_bodies(walls_node)

	# Lớp bóng tiếp xúc nhẹ trước để hai đoạn tường giao nhau không đè bóng lên mặt tường khác.
	for item in bodies:
		var r: Rect2 = item["rect"]
		layer.draw_rect(Rect2(r.position + Vector2(10.0, 10.0), r.size), contact_shadow_color, true)

	# Lớp thân tường 1 mặt phẳng nhìn từ trên xuống.
	for item in bodies:
		var r: Rect2 = item["rect"]
		var node_name: StringName = item["name"]
		var is_gate_pillar := _BASE_GATE_WALL_NAMES.has(node_name)
		layer.draw_rect(r, wall_outline_color, true)
		var inner := _inset_rect(r, 7.0)
		layer.draw_rect(inner, wall_fill_color, true)
		var trim := wall_gate_trim_color if is_gate_pillar else wall_trim_color
		layer.draw_rect(_inset_rect(r, 15.0), trim, false, 8.0)

		if is_gate_pillar:
			var is_blue := r.get_center().x < map_size.x * 0.5
			var accent := blue_team_color if is_blue else red_team_color
			var core := _inset_rect(r, 38.0)
			if core.size.x > 16.0 and core.size.y > 16.0:
				layer.draw_rect(core, Color(accent.r, accent.g, accent.b, 0.28), true)
				layer.draw_rect(core, accent, false, 4.0)


func _draw_covers(layer: Node2D) -> void:
	var covers_node := get_node_or_null("../CoverCrates")
	if covers_node == null:
		return
	var bodies := _collect_rect_bodies(covers_node)

	for item in bodies:
		var r: Rect2 = item["rect"]
		layer.draw_rect(Rect2(r.position + Vector2(8.0, 8.0), r.size), contact_shadow_color, true)

	for item in bodies:
		var r: Rect2 = item["rect"]
		var node_name: StringName = item["name"]
		if _BOSS_COVER_NAMES.has(node_name):
			layer.draw_rect(r, boss_outline_color, true)
			layer.draw_rect(_inset_rect(r, 7.0), boss_cover_fill_color, true)
			layer.draw_rect(_inset_rect(r, 15.0), boss_cover_trim_color, false, 7.0)
		else:
			layer.draw_rect(r, crate_outline_color, true)
			layer.draw_rect(_inset_rect(r, 6.0), crate_fill_color, true)
			var lid := _inset_rect(r, 18.0)
			if lid.size.x > 8.0 and lid.size.y > 8.0:
				layer.draw_rect(lid, crate_inner_color, true)
				layer.draw_rect(lid, Color(0.70, 0.78, 0.56, 0.45), false, 4.0)
				layer.draw_line(lid.position, lid.end, Color(0.18, 0.24, 0.14, 0.65), 4.0, false)
				layer.draw_line(Vector2(lid.end.x, lid.position.y), Vector2(lid.position.x, lid.end.y), Color(0.18, 0.24, 0.14, 0.65), 4.0, false)


func _collect_rect_bodies(parent_node: Node) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for child in parent_node.get_children():
		if child is StaticBody2D:
			var body := child as StaticBody2D
			var col := body.get_node_or_null("Collider") as CollisionShape2D
			if col != null and col.shape is RectangleShape2D:
				var sz := (col.shape as RectangleShape2D).size
				var top_left := body.position + col.position - sz * 0.5
				result.append({
					"name": body.name,
					"rect": Rect2(top_left, sz),
				})
	return result


func _inset_rect(r: Rect2, margin: float) -> Rect2:
	var m := minf(margin, minf(r.size.x, r.size.y) * 0.35)
	return Rect2(r.position + Vector2(m, m), r.size - Vector2(m * 2.0, m * 2.0))


func _draw_dashed_line(from_pos: Vector2, to_pos: Vector2, color: Color, width: float, dash_len: float, gap_len: float) -> void:
	var total_vec := to_pos - from_pos
	var total_len := total_vec.length()
	if total_len <= 1.0:
		return
	var dir := total_vec / total_len
	var dist := 0.0
	while dist < total_len:
		var seg_end := minf(dist + dash_len, total_len)
		draw_line(from_pos + dir * dist, from_pos + dir * seg_end, color, width, false)
		dist += dash_len + gap_len
