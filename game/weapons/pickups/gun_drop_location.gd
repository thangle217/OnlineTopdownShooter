extends Marker2D

const GUN_SCENE := preload("res://game/weapons/shared/gun.tscn")
const REROLL_SECONDS := 60.0
const COOLDOWN_MIN := 10.0
const COOLDOWN_MAX := 25.0

@export var definition: GunDefinition
@export var show_impact := true

var _timer: Timer
var _drop: GunDrop


func _ready() -> void:
	if definition == null:
		return
	_timer = Timer.new()
	_timer.one_shot = true
	add_child(_timer)
	_timer.timeout.connect(_spawn)
	_spawn()


func _spawn() -> void:
	if is_instance_valid(_drop):
		_drop.queue_free()
	var gun := GUN_SCENE.instantiate() as Gun
	gun.definition = definition
	if not show_impact:
		gun.impact_scene = null
		gun.flesh_impact_scene = null
	_drop = GunDrop.place(self, global_position, gun)
	_drop.taken.connect(_start_cooldown, CONNECT_ONE_SHOT)
	_timer.start(REROLL_SECONDS)


func _start_cooldown() -> void:
	_drop = null
	_timer.start(randf_range(COOLDOWN_MIN, COOLDOWN_MAX))
