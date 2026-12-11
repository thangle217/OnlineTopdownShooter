class_name PlayerPawn
extends CharacterBody2D

signal equipped_gun_changed(gun: Gun)
signal pickup_target_changed(drop: GunDrop)

const GUN_SLOT_COUNT := 2
const PICKUP_BLOCKERS := 1 | 4

@export_range(0.0, 1000.0, 1.0, "or_greater") var move_speed := 360.0

@export var poses: CharacterPoses

@export_group("Shallow Water")
@export var water_ripple_scene: PackedScene
@export_range(16.0, 300.0, 2.0, "suffix:px") var water_ripple_step_distance := 92.0
@export_range(0.05, 1.0, 0.02, "suffix:s") var water_ripple_min_interval := 0.16

@onready var visual: Node2D = $Visual
@onready var body: Sprite2D = $Visual/Body
@onready var gun_slots: Node2D = $Visual/GunSlots

var equipped_gun: Gun
var equipped_slot := -1
var _controls_enabled := true
var _fire_blocked_until_release := false
var _pickup_target: GunDrop
var _water_zones: Dictionary = {}
var _water_ripple_distance := 0.0
var _water_ripple_cooldown := 0.0


func _ready() -> void:
	for child in gun_slots.get_children():
		if child is Gun:
			child.hide()
	equip(0)


func _physics_process(delta: float) -> void:
	if not _controls_enabled:
		velocity = Vector2.ZERO
		return
	var move_direction := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var previous_position := global_position
	velocity = move_direction * get_effective_move_speed()
	move_and_slide()
	_update_water_ripples(delta, global_position.distance_to(previous_position))
	aim_at(get_global_mouse_position())

	if Input.is_action_just_pressed(&"equip_primary"):
		equip(0)
	if Input.is_action_just_pressed(&"equip_secondary"):
		equip(1)
	_update_pickup_target()
	if Input.is_action_just_pressed(&"interact") and _pickup_target != null:
		try_pick_up_gun(_pickup_target)
	if equipped_gun == null:
		return
	if Input.is_action_just_pressed(&"reload"):
		equipped_gun.start_reload()
	var trigger_pressed := Input.is_action_just_pressed(&"fire")
	var trigger_held := Input.is_action_pressed(&"fire")
	if not trigger_held:
		_fire_blocked_until_release = false
	if not _fire_blocked_until_release and (trigger_pressed or (trigger_held and equipped_gun.definition.automatic)):
		equipped_gun.try_fire(self)


func set_controls_enabled(enabled: bool) -> void:
	_controls_enabled = enabled
	if not enabled:
		_set_pickup_target(null)
	if enabled:
		_fire_blocked_until_release = Input.is_action_pressed(&"fire")


func get_hit_surface() -> StringName:
	return &"flesh"


func enter_shallow_water(zone: Object, speed_multiplier: float) -> void:
	if zone == null:
		return
	var was_dry := _water_zones.is_empty()
	_water_zones[zone.get_instance_id()] = clampf(speed_multiplier, 0.1, 1.0)
	if was_dry:
		_water_ripple_distance = 0.0
		_water_ripple_cooldown = water_ripple_min_interval
		_spawn_water_ripple()


func exit_shallow_water(zone: Object) -> void:
	if zone == null:
		return
	_water_zones.erase(zone.get_instance_id())
	if _water_zones.is_empty():
		_water_ripple_distance = 0.0
		_water_ripple_cooldown = 0.0


func is_in_shallow_water() -> bool:
	return not _water_zones.is_empty()


func get_effective_move_speed() -> float:
	if _water_zones.is_empty():
		return move_speed
	var min_mult := 1.0
	for mult_value: float in _water_zones.values():
		min_mult = minf(min_mult, mult_value)
	return move_speed * min_mult


func aim_at(world_position: Vector2) -> void:
	var direction := world_position - global_position
	if direction.length_squared() > 1.0:
		# The hold pose and mounted gun face down in the source artwork.
		visual.rotation = direction.angle() - PI / 2.0


func equip(slot: int) -> void:
	if slot == equipped_slot or slot < 0 or slot >= GUN_SLOT_COUNT:
		return
	var next_gun := get_gun_in_slot(slot)
	if next_gun == null or next_gun.definition == null:
		return
	if equipped_gun != null:
		equipped_gun.holster()
	equipped_slot = slot
	equipped_gun = next_gun
	_present_equipped_gun()


func get_gun_in_slot(slot: int) -> Gun:
	if slot < 0 or slot >= mini(gun_slots.get_child_count(), GUN_SLOT_COUNT):
		return null
	return gun_slots.get_child(slot) as Gun


func try_pick_up_gun(drop: GunDrop) -> bool:
	if not _controls_enabled or equipped_gun == null or not _can_reach_drop(drop):
		return false
	if drop.gun.definition == null:
		return false

	var previous := equipped_gun
	var picked_up := drop.take_into(gun_slots)
	if picked_up == null:
		return false
	GunDrop.place(get_parent() as Node2D, global_position, previous, GunDrop.PLAYER_DROP_LIFETIME)
	gun_slots.move_child(picked_up, equipped_slot)
	equipped_gun = picked_up
	_present_equipped_gun()
	_set_pickup_target(null)
	return true


func _present_equipped_gun() -> void:
	if poses != null:
		var pose := poses.for_gun(equipped_gun.definition.gun_type)
		apply_hold_pose(pose)
		equipped_gun.set_grip(pose.grip)
	equipped_gun.show()
	equipped_gun_changed.emit(equipped_gun)


func apply_hold_pose(pose: HoldPose) -> void:
	body.texture = pose.body
	var front_hand := visual.get_node_or_null("FrontHand") as Sprite2D
	if front_hand != null:
		front_hand.texture = pose.front_hand


func _can_reach_drop(drop: GunDrop) -> bool:
	if not is_instance_valid(drop) or drop.is_queued_for_deletion() or drop.gun == null:
		return false
	if not get_parent().is_ancestor_of(drop) or global_position.distance_squared_to(drop.global_position) > GunDrop.PICKUP_DISTANCE ** 2:
		return false
	var ray := PhysicsRayQueryParameters2D.create(global_position, drop.global_position, PICKUP_BLOCKERS)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func _update_pickup_target() -> void:
	var nearest: GunDrop
	var nearest_distance := GunDrop.PICKUP_DISTANCE ** 2
	if equipped_gun != null:
		for node in get_tree().get_nodes_in_group(GunDrop.GROUP):
			var drop := node as GunDrop
			var distance := global_position.distance_squared_to(drop.global_position)
			if distance <= nearest_distance and _can_reach_drop(drop):
				nearest = drop
				nearest_distance = distance
	_set_pickup_target(nearest)


func _set_pickup_target(drop: GunDrop) -> void:
	if _pickup_target == drop:
		return
	if is_instance_valid(_pickup_target) and not _pickup_target.is_queued_for_deletion():
		_pickup_target.set_highlighted(false)
	_pickup_target = drop
	if drop != null:
		drop.set_highlighted(true)
	pickup_target_changed.emit(drop)


func _update_water_ripples(delta: float, moved_distance: float) -> void:
	if _water_zones.is_empty():
		return
	_water_ripple_cooldown = maxf(0.0, _water_ripple_cooldown - delta)
	if moved_distance <= 0.5:
		return
	_water_ripple_distance += moved_distance
	if _water_ripple_distance >= water_ripple_step_distance and _water_ripple_cooldown <= 0.0:
		_water_ripple_distance = 0.0
		_water_ripple_cooldown = water_ripple_min_interval
		_spawn_water_ripple()


func _spawn_water_ripple() -> void:
	if water_ripple_scene == null or get_parent() == null:
		return
	var ripple := water_ripple_scene.instantiate() as Node2D
	if ripple == null:
		return
	get_parent().add_child(ripple)
	ripple.global_position = global_position
