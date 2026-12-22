class_name PlaytestDummy
extends StaticBody2D

signal health_changed(health: int, maximum: int)

const BOLD := preload("res://assets/Chosen assets from raw assets and gen assets/UI/BeVietnamPro/BeVietnamPro-Bold.ttf")
const NORMAL_COLOR := Color("#b74c35")
const DOWN_COLOR := Color("#514a45")
const HIT_COLOR := Color("#ffdc87")
const DPS_WINDOW := 1.0

@export_range(1, 1000, 1, "or_greater") var max_health := 200
@export_range(0.1, 10.0, 0.1, "or_greater") var reset_delay := 2.0
@export var hit_surface: StringName = &"flesh"

@onready var flash: Timer = $Flash
@onready var face: Polygon2D = $TargetArt/Face
@onready var center: Polygon2D = $TargetArt/Center

var health := 0.0
var dps := 0.0
var total_damage := 0.0
var last_total := 0.0

# Only the last second of hits is needed for the rolling DPS.
var _hits: Array[Vector2] = [] # (time in this run, damage)
var _elapsed := 0.0
var _last_hit := 0.0
var _screen_scale := 1.0
var _panel := StyleBoxFlat.new()


func _ready() -> void:
	_panel.bg_color = Color("#091725d4")
	_panel.border_color = Color("#a7d9ec54")
	_panel.set_border_width_all(1)
	_panel.set_corner_radius_all(7)
	flash.timeout.connect(_refresh_target)
	_reset_health()


func get_hit_surface() -> StringName:
	return hit_surface


func take_damage(_attack: Dictionary, amount: float, _point: Vector2) -> bool:
	return apply_hit(amount)


func apply_hit(amount: float) -> bool:
	if not is_finite(amount) or amount <= 0.0:
		return false
	# Keep measuring sustained fire even when the 200 HP bar is empty.
	health = maxf(0.0, health - amount)
	_last_hit = _elapsed
	_hits.append(Vector2(_elapsed, amount))
	total_damage += amount
	dps += amount
	set_physics_process(true)
	flash.start()
	_publish_health()
	return true


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed - _last_hit >= reset_delay - 0.00001:
		_reset_health()
		return
	while not _hits.is_empty() and _elapsed - _hits.front().x >= DPS_WINDOW - 0.00001:
		dps -= _hits.pop_front().y
		if _hits.is_empty():
			dps = 0.0
		queue_redraw()


func _reset_health() -> void:
	set_physics_process(false)
	health = max_health
	last_total = total_damage
	total_damage = 0.0
	dps = 0.0
	_hits.clear()
	_elapsed = 0.0
	flash.stop()
	_publish_health()


func _publish_health() -> void:
	_refresh_target()
	queue_redraw()
	health_changed.emit(ceili(health), max_health)


func _refresh_target() -> void:
	var color := NORMAL_COLOR if health > 0 else DOWN_COLOR
	if not flash.is_stopped():
		color = HIT_COLOR
	# Modulate the existing polygons so WebGL can keep their geometry intact.
	face.self_modulate = color
	center.self_modulate = color


func _process(_delta: float) -> void:
	# Keep the readout legible when the camera zoom changes.
	var current_scale := maxf(0.001, get_global_transform_with_canvas().get_scale().x)
	if not is_equal_approx(_screen_scale, current_scale):
		_screen_scale = current_scale
		queue_redraw()


func _draw() -> void:
	var radius := ($Collider.shape as CircleShape2D).radius
	draw_set_transform(Vector2(0, -radius - 8.0 / _screen_scale), 0, Vector2.ONE / _screen_scale)
	draw_style_box(_panel, Rect2(-77, -63, 154, 63))
	draw_line(Vector2(-8, -55), Vector2(-8, -28), Color("#accbd343"))
	var previous := total_damage == 0.0 and last_total > 0.0
	_stat(-43, "DPS", dps, Color("#79e2ff"))
	_stat(34, "LƯỢT TRƯỚC" if previous else "TỔNG DMG", last_total if previous else total_damage, Color("#ffd081"))
	var ratio := health / max_health
	var color := Color("#76efb4") if ratio > 0.5 else Color("#ffb961") if ratio > 0.2 else Color("#ff7270")
	draw_rect(Rect2(-65, -14, 68, 5), Color("#526577"))
	draw_rect(Rect2(-65, -14, 68 * ratio, 5), color)
	draw_string(BOLD, Vector2(5, -8), "%d / %d" % [ceili(health), max_health], HORIZONTAL_ALIGNMENT_RIGHT, 62, 11, Color("#ebf6ff"))


func _stat(x: int, label: String, amount: float, color: Color) -> void:
	var number := String.num(amount, 1).trim_suffix(".0")
	draw_string(BOLD, Vector2(x - 40, -47), label, HORIZONTAL_ALIGNMENT_CENTER, 80, 10, color)
	draw_string(BOLD, Vector2(x - 36, -27), number, HORIZONTAL_ALIGNMENT_CENTER, 72, 17 if number.length() <= 6 else 13)
