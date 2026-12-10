class_name BloodOoze
extends Node2D
## Hiệu ứng giọt máu pixel art ứa nhẹ từ mục tiêu sống, tự biến mất và không đọng lại trên mặt đất.

@export_group("Blood Ooze")
@export_range(1, 16, 1) var droplet_count := 6
@export_range(5.0, 200.0, 1.0, "suffix:px/s") var min_speed := 36.0
@export_range(5.0, 250.0, 1.0, "suffix:px/s") var max_speed := 82.0
@export_range(1.0, 30.0, 0.5) var drag := 8.5
@export_range(0.0, 180.0, 1.0, "suffix:°") var spread_degrees := 75.0
@export_range(0.05, 1.0, 0.01, "suffix:s") var duration := 0.26
@export_range(1.0, 8.0, 0.5, "suffix:px") var pixel_step := 5.0
@export var primary_color := Color("#b01e27")
@export var highlight_color := Color("#de3b40")
@export var outline_color := Color("#45090e")

var _positions := PackedVector2Array()
var _velocities := PackedVector2Array()
var _sizes := PackedFloat32Array()
var _use_highlight := PackedInt32Array()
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
	count_override: int = -1,
	size_scale: float = 1.0,
) -> void:
	var count := count_override if count_override >= 0 else droplet_count
	if count <= 0:
		queue_free()
		return

	global_position = origin
	_size_scale = clampf(size_scale, 0.5, 3.0)
	var base_dir := impact_direction.normalized()
	if base_dir == Vector2.ZERO:
		base_dir = surface_normal.normalized() if surface_normal != Vector2.ZERO else Vector2.RIGHT
	elif surface_normal != Vector2.ZERO:
		# Pha hướng đạn và pháp tuyến bề mặt để máu ứa nhẹ quanh rìa người, không chui hết vào tâm sprite.
		base_dir = (base_dir * 0.45 + surface_normal.normalized() * 0.55).normalized()

	_positions.resize(count)
	_velocities.resize(count)
	_sizes.resize(count)
	_use_highlight.resize(count)

	var half_spread := deg_to_rad(spread_degrees)
	for i in range(count):
		var angle := randf_range(-half_spread, half_spread)
		var spd := randf_range(min_speed, maxf(min_speed, max_speed))
		_positions[i] = base_dir * randf_range(0.0, 3.0)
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
	var shrink := 1.0 if progress < 0.55 else (0.65 if progress < 0.85 else 0.45)
	var step := maxf(pixel_step * _size_scale, 1.0)

	for i in range(_positions.size()):
		var raw_pos := _positions[i]
		var snapped := Vector2(roundf(raw_pos.x / step) * step, roundf(raw_pos.y / step) * step)
		var cell := maxf(roundf(_sizes[i] * shrink) * step, step)
		var half := cell * 0.5
		var body_rect := Rect2(snapped - Vector2(half, half), Vector2(cell, cell))
		var rim_rect := Rect2(body_rect.position - Vector2(1.0, 1.0), body_rect.size + Vector2(2.0, 2.0))
		draw_rect(rim_rect, outline_color, true)
		draw_rect(body_rect, highlight_color if _use_highlight[i] == 1 else primary_color, true)
