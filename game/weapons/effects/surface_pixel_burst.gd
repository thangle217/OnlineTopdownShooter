class_name SurfacePixelBurst
extends Node2D
## Hiệu ứng các hạt pixel ứa nhẹ ra theo màu chính của object hoặc địa hình bị đạn trúng.

@export_group("Surface Pixels")
@export_range(1, 24, 1) var default_pixel_count := 6
@export_range(5.0, 350.0, 1.0, "suffix:px/s") var min_speed := 95.0
@export_range(10.0, 450.0, 1.0, "suffix:px/s") var max_speed := 215.0
@export_range(1.0, 30.0, 0.5) var drag := 7.5
@export_range(0.0, 180.0, 1.0, "suffix:°") var spread_degrees := 75.0
@export_range(0.05, 1.0, 0.01, "suffix:s") var duration := 0.28
@export_range(1.0, 20.0, 0.5, "suffix:px") var pixel_step := 9.0

static var _texture_color_cache: Dictionary = {}

var _positions := PackedVector2Array()
var _velocities := PackedVector2Array()
var _sizes := PackedFloat32Array()
var _use_highlight := PackedInt32Array()
var _primary_color := Color("#7d8e9e")
var _highlight_color := Color("#9fb1c2")
var _outline_color := Color("#2a323b")
var _size_scale := 1.0
var _elapsed := 0.0
var _active := false


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta
	if _elapsed >= duration:
		queue_free()
		return

	var damping := exp(-drag * delta)
	for i in range(_positions.size()):
		_positions[i] += _velocities[i] * delta
		_velocities[i] *= damping
	queue_redraw()


func trigger(
	origin: Vector2,
	impact_direction: Vector2,
	surface_normal: Vector2,
	base_color: Color,
	pixel_count: int = -1,
	size_scale: float = 1.0,
) -> void:
	var count := pixel_count if pixel_count >= 0 else default_pixel_count
	if count <= 0:
		queue_free()
		return

	global_position = origin
	_primary_color = base_color
	_highlight_color = base_color.lightened(0.24)
	_outline_color = base_color.darkened(0.60)
	_size_scale = clampf(size_scale, 0.5, 3.0)

	var base_dir := surface_normal.normalized()
	if base_dir == Vector2.ZERO:
		var neg := -impact_direction.normalized()
		base_dir = neg if neg != Vector2.ZERO else Vector2.UP

	_positions.resize(count)
	_velocities.resize(count)
	_sizes.resize(count)
	_use_highlight.resize(count)

	var half_spread := deg_to_rad(spread_degrees)
	for i in range(count):
		var angle := randf_range(-half_spread, half_spread)
		var spd := randf_range(min_speed, maxf(min_speed, max_speed))
		_positions[i] = base_dir * randf_range(0.0, 4.0)
		_velocities[i] = base_dir.rotated(angle) * spd
		_sizes[i] = 2.0 if (i % 2) == 0 else 1.5
		_use_highlight[i] = 1 if (i % 3) == 0 else 0

	_elapsed = 0.0
	_active = true
	set_process(true)
	queue_redraw()


func _draw() -> void:
	if not _active:
		return
	var progress := clampf(_elapsed / maxf(duration, 0.01), 0.0, 1.0)
	var shrink := 1.0 if progress < 0.50 else (0.65 if progress < 0.82 else 0.45)
	var step := maxf(pixel_step * _size_scale, 1.0)

	for i in range(_positions.size()):
		var raw_pos := _positions[i]
		var snapped := Vector2(roundf(raw_pos.x / step) * step, roundf(raw_pos.y / step) * step)
		var cell := maxf(roundf(_sizes[i] * shrink) * step, step)
		var half := cell * 0.5
		var body_rect := Rect2(snapped - Vector2(half, half), Vector2(cell, cell))
		var rim_rect := Rect2(body_rect.position - Vector2(1.5, 1.5), body_rect.size + Vector2(3.0, 3.0))
		draw_rect(rim_rect, _outline_color, true)
		draw_rect(body_rect, _highlight_color if _use_highlight[i] == 1 else _primary_color, true)


static func resolve_target_color(target: Object, fallback := Color("#7d8e9e")) -> Color:
	if target == null:
		return fallback

	if target.has_method(&"get_hit_color"):
		var custom_color: Variant = target.call(&"get_hit_color")
		if custom_color is Color:
			return custom_color as Color

	if target is Node:
		var node := target as Node
		var sprite := _find_first_sprite(node)
		if sprite != null and sprite.texture != null:
			var tex_color := _sample_texture_primary_color(sprite.texture, fallback)
			return tex_color * sprite.modulate * sprite.self_modulate

		var poly := _find_first_polygon(node)
		if poly != null:
			return poly.color * poly.modulate * poly.self_modulate

		var group_parent := node.get_parent()
		if group_parent != null:
			var map_root := group_parent.get_parent()
			if map_root != null:
				var visuals := map_root.get_node_or_null("MinimalVisuals")
				if visuals != null and visuals.has_method(&"get_body_hit_color"):
					var map_color: Variant = visuals.call(&"get_body_hit_color", node)
					if map_color is Color:
						return map_color as Color

	return fallback


static func _find_first_sprite(node: Node) -> Sprite2D:
	for child in node.get_children():
		if child is Sprite2D:
			return child as Sprite2D
	return null


static func _find_first_polygon(node: Node) -> Polygon2D:
	for child in node.get_children():
		if child is Polygon2D:
			return child as Polygon2D
		if child.name == &"TargetArt":
			for sub in child.get_children():
				if sub is Polygon2D:
					return sub as Polygon2D
	return null


static func _sample_texture_primary_color(tex: Texture2D, fallback: Color) -> Color:
	var rid := tex.get_rid()
	if _texture_color_cache.has(rid):
		return _texture_color_cache[rid] as Color

	var img := tex.get_image()
	if img == null or img.is_empty():
		return fallback
	if img.is_compressed():
		if img.decompress() != OK:
			return fallback

	var w := img.get_width()
	var h := img.get_height()
	var step_x := maxi(1, w / 24)
	var step_y := maxi(1, h / 24)

	var counts: Dictionary = {}
	var sum_colors: Dictionary = {}
	var best_key := -1
	var best_count := 0

	# Lọc bỏ pixel trong suốt và viền đen (#12171e) để giữ đúng màu vật liệu chính của sprite.
	var y := 0
	while y < h:
		var x := 0
		while x < w:
			var c := img.get_pixel(x, y)
			if c.a >= 0.5 and c.v >= 0.16 and (c.r + c.g + c.b) >= 0.36:
				var kr := int(roundf(c.r * 12.0))
				var kg := int(roundf(c.g * 12.0))
				var kb := int(roundf(c.b * 12.0))
				var key := (kr << 10) | (kg << 5) | kb
				var next_count: int = counts.get(key, 0) + 1
				counts[key] = next_count
				sum_colors[key] = (sum_colors.get(key, Color(0.0, 0.0, 0.0, 0.0)) as Color) + c
				if next_count > best_count:
					best_count = next_count
					best_key = key
			x += step_x
		y += step_y

	var resolved := fallback
	if best_key != -1 and best_count > 0:
		var total := sum_colors[best_key] as Color
		resolved = Color(total.r / best_count, total.g / best_count, total.b / best_count, 1.0)

	_texture_color_cache[rid] = resolved
	return resolved
