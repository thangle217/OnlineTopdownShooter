class_name DemoFlag
extends Node2D

enum State { AT_BASE, CARRIED, DROPPED }
const COLORS := [Color("#45bfff"), Color("#ff635d")]

var state := State.AT_BASE
var team: int
var base_point: Vector2
var carrier: DemoPawn


func set_base() -> void:
	_clear_carrier()
	state = State.AT_BASE
	global_position = base_point


func set_dropped(point: Vector2) -> void:
	_clear_carrier()
	state = State.DROPPED
	global_position = point


func give_to(pawn: DemoPawn) -> void:
	state = State.CARRIED
	carrier = pawn
	pawn.carrying_own_flag = pawn.team_id == team
	sync_position()


func sync_position() -> void:
	if state == State.CARRIED:
		global_position = carrier.global_position


func _ready() -> void:
	z_index = 10


func _clear_carrier() -> void:
	if is_instance_valid(carrier):
		carrier.carrying_own_flag = false
	carrier = null


func _draw() -> void:
	draw_line(Vector2(1, 20), Vector2(1, -85), Color("#0f1820"), 17.0)
	draw_line(Vector2(1, 20), Vector2(1, -85), Color("#d4e5e6"), 7.0)
	var outline := PackedVector2Array([Vector2(-6, -87), Vector2(84, -87), Vector2(67, -57), Vector2(83, -34), Vector2(-6, -34)])
	draw_colored_polygon(outline, Color("#15212b"))
	draw_colored_polygon(PackedVector2Array([Vector2(1, -79), Vector2(72, -79), Vector2(58, -57), Vector2(72, -42), Vector2(1, -42)]), COLORS[team])
	draw_rect(Rect2(13, -71, 12, 21), COLORS[team].lightened(0.6))
