extends Node2D
## Two decorative strands follow the existing tracer and inherit its fade.
## Their paths never take part in hit detection.
const SEGMENTS := 16
var _line: Line2D
var _color: Color
var _turns: float
var _length: float
var _start: Vector2
var _left := PackedVector2Array()
var _right := PackedVector2Array()
var _colors := PackedColorArray()


func setup(line: Line2D, definition: GunDefinition) -> void:
	_line = line
	_color = definition.trail_accent
	_turns = definition.trail_turns
	_length = definition.trail_length
	_start = line.get_point_position(0)
	_left.resize(SEGMENTS + 1)
	_right.resize(SEGMENTS + 1)
	for i in SEGMENTS + 1:
		var t := float(i) / SEGMENTS
		_colors.append(Color(_color, _color.a * smoothstep(0.0, 0.7, t)))


func _physics_process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _line.get_point_count() < 2:
		return
	var tail := _line.get_point_position(0)
	var head := _line.get_point_position(1)
	var axis := head - tail
	if axis.length_squared() < 1.0:
		return
	var normal := axis.normalized().orthogonal()
	var growth := minf(axis.length() / _length, 1.0)
	var phase := _start.distance_to(head) / _length
	for i in SEGMENTS + 1:
		var t := float(i) / SEGMENTS
		var wave := cos(TAU * _turns * (t - phase * 0.28))
		var shift := normal * _line.width * 1.65 * growth * sin(PI * t) * wave
		var point := tail + axis * t
		_left[i] = point + shift
		_right[i] = point - shift
	draw_polyline_colors(_left, _colors, _line.width * 0.32)
	draw_polyline_colors(_right, _colors, _line.width * 0.32)
