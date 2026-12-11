@tool
class_name Gun
extends Node2D

signal ammo_changed

@export var definition: GunDefinition:
	set(value):
		if definition == value:
			return
		if Engine.is_editor_hint() and definition != null and definition.changed.is_connected(_refresh_art):
			definition.changed.disconnect(_refresh_art)
		definition = value
		if is_node_ready():
			_refresh_art()
			if Engine.is_editor_hint():
				_watch_definition()
@export var projectile_scene: PackedScene
@export var impact_scene: PackedScene
@export var flesh_impact_scene: PackedScene
@export var surface_pixel_scene: PackedScene
@export_flags_2d_physics var shot_collision_mask := 3

@onready var held_art: Sprite2D = $HeldArt
@onready var muzzle: Marker2D = $Muzzle
@onready var muzzle_flash: MuzzleFlash = $Muzzle/MuzzleFlash
@onready var shot_timer: Timer = $ShotTimer
@onready var reload_timer: Timer = $ReloadTimer

var magazine_ammo := 0
var reserve_ammo := 0
var _spread := 0.0
var _grip := Vector2.INF


func _ready() -> void:
	set_physics_process(false)
	_refresh_art()
	if Engine.is_editor_hint():
		_watch_definition()
		return
	if definition == null:
		return
	magazine_ammo = definition.magazine_size
	reserve_ammo = definition.starting_reserve
	reload_timer.timeout.connect(_finish_reload)


func _physics_process(delta: float) -> void:
	if definition == null:
		_spread = 0.0
	else:
		_spread = move_toward(_spread, 0.0, definition.spread_recovery * delta)
	if _spread == 0.0:
		set_physics_process(false)


func _watch_definition() -> void:
	if definition != null and not definition.changed.is_connected(_refresh_art):
		definition.changed.connect(_refresh_art)


func _refresh_art() -> void:
	if definition == null:
		held_art.texture = null
		held_art.position = Vector2.ZERO
		held_art.scale = Vector2.ONE
		muzzle.position = Vector2.ZERO
		return
	held_art.texture = definition.held_texture
	var grip := _grip if _grip.is_finite() else definition.preview_grip()
	held_art.position = definition.held_origin(grip)
	held_art.scale = Vector2.ONE * definition.held_texture_scale
	muzzle.position = definition.muzzle_at(grip)


func set_grip(point: Vector2) -> void:
	_grip = point
	_refresh_art()


func try_fire(shooter: CharacterBody2D, before_fire: Callable = Callable()) -> bool:
	if definition == null or projectile_scene == null or magazine_ammo <= 0:
		return false
	if is_reloading() or not shot_timer.is_stopped():
		return false

	var world := shooter.get_parent()
	var aim_direction := global_transform.y.normalized()
	var half_angle := minf(_spread, definition.max_spread)
	var direction := aim_direction.rotated(deg_to_rad(randf_range(-half_angle, half_angle)))
	var query := Projectile.make_hit_query(
		shooter.global_position, muzzle.global_position, shot_collision_mask, shooter.get_rid()
	)
	var near_hit := get_world_2d().direct_space_state.intersect_ray(query)

	if before_fire.is_valid():
		before_fire.call()
	var attack := HitDamage.origin(shooter, &"gun")
	magazine_ammo -= 1
	shot_timer.start(definition.shot_interval)
	_spread = minf(half_angle + definition.spread_per_shot, definition.max_spread)
	set_physics_process(_spread > 0.0)
	ammo_changed.emit()

	if muzzle_flash != null and definition.muzzle_flash_enabled:
		muzzle_flash.trigger(
			definition.muzzle_flash_color,
			definition.muzzle_flash_scale,
			definition.muzzle_flash_duration
		)

	# The muzzle art can overlap cover before the player's collider touches it.
	if not near_hit.is_empty():
		Projectile.resolve_hit(world, impact_scene, definition, near_hit, direction, flesh_impact_scene, surface_pixel_scene, attack)
		return true

	var projectile := projectile_scene.instantiate() as Projectile
	world.add_child(projectile)
	projectile.launch(
		muzzle.global_position,
		direction,
		definition,
		shooter.get_rid(),
		shot_collision_mask,
		impact_scene,
		flesh_impact_scene,
		surface_pixel_scene,
		attack
	)
	return true


func start_reload() -> void:
	if definition == null or is_reloading() or reserve_ammo <= 0 or magazine_ammo >= definition.magazine_size:
		return
	reload_timer.start(definition.reload_duration)
	ammo_changed.emit()


func is_reloading() -> bool:
	return not reload_timer.is_stopped()


func holster() -> void:
	if is_reloading():
		reload_timer.stop()
		ammo_changed.emit()
	if muzzle_flash != null:
		muzzle_flash.stop_flash()
	hide()


func _finish_reload() -> void:
	var loaded := mini(definition.magazine_size - magazine_ammo, reserve_ammo)
	magazine_ammo += loaded
	reserve_ammo -= loaded
	ammo_changed.emit()
