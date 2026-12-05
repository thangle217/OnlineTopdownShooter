class_name PlayerPawn
extends CharacterBody2D

signal equipped_gun_changed(gun: Gun)

@export_range(0.0, 1000.0, 1.0, "or_greater") var move_speed := 180.0

@onready var visual: Node2D = $Visual
@onready var gun_slots: Node2D = $Visual/GunSlots

var equipped_gun: Gun
var equipped_slot := -1


func _ready() -> void:
	for child in gun_slots.get_children():
		if child is Gun:
			child.hide()
	equip(0)


func _physics_process(_delta: float) -> void:
	var move_direction := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	velocity = move_direction * move_speed
	move_and_slide()
	aim_at(get_global_mouse_position())

	if Input.is_action_just_pressed(&"equip_primary"):
		equip(0)
	if Input.is_action_just_pressed(&"equip_secondary"):
		equip(1)
	if equipped_gun == null:
		return
	if Input.is_action_just_pressed(&"reload"):
		equipped_gun.start_reload()
	var trigger_pressed := Input.is_action_just_pressed(&"fire")
	var trigger_held := Input.is_action_pressed(&"fire")
	if trigger_pressed or (trigger_held and equipped_gun.definition.automatic):
		equipped_gun.try_fire(self)


func aim_at(world_position: Vector2) -> void:
	var direction := world_position - global_position
	if direction.length_squared() > 1.0:
		# The hold pose and mounted gun face down in the source artwork.
		visual.rotation = direction.angle() - PI / 2.0


func equip(slot: int) -> void:
	if slot == equipped_slot or slot < 0 or slot >= gun_slots.get_child_count():
		return
	var next_gun := gun_slots.get_child(slot) as Gun
	if next_gun == null or next_gun.definition == null:
		return
	if equipped_gun != null:
		equipped_gun.holster()
	equipped_slot = slot
	equipped_gun = next_gun
	equipped_gun.show()
	equipped_gun_changed.emit(equipped_gun)
