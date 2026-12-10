class_name PlaytestDummy
extends StaticBody2D

signal health_changed(health: int, maximum: int)

const NORMAL_COLOR := Color("#934b35")
const DOWN_COLOR := Color("#514a45")
const HIT_COLOR := Color("#ffdc87")

@export_range(1, 1000, 1, "or_greater") var max_health := 100
@export_range(0.1, 10.0, 0.1, "or_greater") var reset_delay := 1.25
@export var hit_surface: StringName = &"flesh"

@onready var recovery: Timer = $Recovery
@onready var flash: Timer = $Flash
@onready var face: Polygon2D = $TargetArt/Face
@onready var center: Polygon2D = $TargetArt/Center
@onready var health_bar: ProgressBar = $HealthBar

var health := 0


func _ready() -> void:
	recovery.timeout.connect(_reset_health)
	flash.timeout.connect(_refresh_display)
	_reset_health()


func get_hit_surface() -> StringName:
	return hit_surface if health > 0 else &"wall"


func apply_hit(amount: int) -> void:
	if health <= 0 or amount <= 0:
		return
	health = maxi(0, health - amount)
	flash.start()
	if health == 0:
		recovery.start(reset_delay)
	_publish_health()


func _reset_health() -> void:
	health = max_health
	_publish_health()


func _publish_health() -> void:
	_refresh_display()
	health_changed.emit(health, max_health)


func _refresh_display() -> void:
	var color := NORMAL_COLOR if health > 0 else DOWN_COLOR
	if not flash.is_stopped():
		color = HIT_COLOR
	face.color = color
	center.color = color
	health_bar.max_value = max_health
	health_bar.value = health
