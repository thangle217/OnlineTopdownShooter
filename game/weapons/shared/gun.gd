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
		if is_node_ready() and not Engine.is_editor_hint():
			cancel_trigger()
		_use_second_barrel = false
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
@onready var charge_timer: Timer = $ChargeTimer

var magazine_ammo := 0
var reserve_ammo := 0
var _spread := 0.0
var _grip := Vector2.INF
var _burst_remaining := 0
var _burst_shooter: CharacterBody2D
var _charge_visual: AnimatedSprite2D
var _charge_sparks: ChargeSparks
var _sustained_beam: SustainedBeam
var _beam_ammo_fraction := 0.0
var _automatic_firing := false
var _use_second_barrel := false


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
	shot_timer.timeout.connect(_continue_burst)
	reload_timer.timeout.connect(_finish_reload)
	charge_timer.timeout.connect(_show_ready_charge)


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
	held_art.self_modulate = definition.held_tint
	var grip := _grip if _grip.is_finite() else definition.preview_grip()
	held_art.position = definition.held_origin(grip)
	held_art.scale = Vector2.ONE * definition.held_texture_scale
	muzzle.position = definition.muzzle_at(grip)


func set_grip(point: Vector2) -> void:
	_grip = point
	_refresh_art()


func handle_trigger(shooter: CharacterBody2D, pressed: bool, held: bool, before_fire: Callable = Callable()) -> void:
	if definition == null:
		return
	var sustained_style := definition.beam as SustainedBeamDefinition
	if sustained_style != null:
		if not held:
			cancel_trigger()
		elif pressed and not is_instance_valid(_sustained_beam) and _can_shoot():
			_sustained_beam = SustainedBeam.new()
			add_child(_sustained_beam)
			_sustained_beam.begin(self, shooter, sustained_style, before_fire)
		return

	if definition.charge_shot == null:
		if not held:
			_automatic_firing = false
		if pressed or (held and definition.automatic):
			if try_fire(shooter, before_fire) and held and definition.automatic:
				_automatic_firing = true
		return

	if is_charging():
		if not held:
			if is_charge_ready():
				_release_charge(shooter, before_fire)
			else:
				cancel_charge()
	elif pressed and held and _can_shoot():
		var charge := definition.charge_shot
		_charge_visual = ChargeOrb.add_visual(muzzle, charge, charge.preview_diameter)
		if charge.spark_count > 0:
			_charge_sparks = ChargeSparks.new()
			_charge_sparks.name = "ChargeSparks"
			_charge_sparks.spark_count = charge.spark_count
			_charge_sparks.z_index = -1
			_charge_visual.add_child(_charge_sparks)
		_position_charge(charge.preview_diameter)
		charge_timer.start(charge.charge_duration)


func is_charging() -> bool:
	return is_instance_valid(_charge_visual)


func is_charge_ready() -> bool:
	return is_charging() and charge_timer.is_stopped()


func movement_multiplier() -> float:
	if definition == null:
		return 1.0
	var sustaining := is_instance_valid(_sustained_beam)
	if is_charging() or (sustaining and not _sustained_beam.is_firing):
		return definition.charge_move_speed_percent / 100.0
	if definition.automatic and magazine_ammo > 0 and not is_reloading() and (sustaining or _automatic_firing):
		return definition.held_fire_move_speed_percent / 100.0
	return 1.0


func aim_rotation(target: Vector2, shooter_position: Vector2, current: float, delta: float) -> float:
	if is_instance_valid(_sustained_beam) and _sustained_beam.is_firing:
		return _sustained_beam.track_aim(target, shooter_position, current, delta)
	var direction := target - shooter_position
	return direction.angle() - PI / 2.0 if direction.length_squared() > 1.0 else current


func spend_beam_ammo(delta: float, rate: float) -> float:
	var time := minf(delta, (magazine_ammo - _beam_ammo_fraction) / rate)
	_beam_ammo_fraction += time * rate
	var rounds := mini(magazine_ammo, floori(_beam_ammo_fraction + 0.000001))
	if rounds > 0:
		magazine_ammo -= rounds
		_beam_ammo_fraction = maxf(0.0, _beam_ammo_fraction - rounds)
		ammo_changed.emit()
	return time


func cancel_trigger() -> void:
	_automatic_firing = false
	cancel_charge()
	if is_instance_valid(_sustained_beam):
		_sustained_beam.set_physics_process(false)
		_sustained_beam.hide()
		_sustained_beam.queue_free()
		_sustained_beam = null


func cancel_charge() -> void:
	if is_charging():
		_charge_visual.hide()
		_charge_visual.queue_free()
		_charge_visual = null
		_charge_sparks = null
		charge_timer.stop()


func _position_charge(diameter: float) -> void:
	_charge_visual.position = Vector2(0.0, (diameter * 0.5 + 4.0) / muzzle.global_scale.y)


func _show_ready_charge() -> void:
	if is_charging():
		if is_instance_valid(_charge_sparks):
			_charge_sparks.hide()
			_charge_sparks.queue_free()
			_charge_sparks = null
		var diameter := definition.charge_shot.orb_diameter
		ChargeOrb.size_visual(_charge_visual, diameter)
		_position_charge(diameter)


func _release_charge(shooter: CharacterBody2D, before_fire: Callable) -> void:
	var origin := _charge_visual.global_position
	cancel_charge()
	if not _can_shoot():
		return
	if before_fire.is_valid():
		before_fire.call()
	magazine_ammo -= 1
	if shooter.has_method(&"on_round_fired"):
		shooter.on_round_fired(definition)
	shot_timer.start(definition.shot_interval)
	ammo_changed.emit()
	var orb := ChargeOrb.new()
	shooter.get_parent().add_child(orb)
	orb.launch(self, shooter, global_transform.y.normalized(), origin)


func _can_shoot() -> bool:
	return (
		definition != null and magazine_ammo > 0
		and (projectile_scene != null or (definition.charge_shot == null and definition.beam != null))
		and not is_reloading() and _burst_remaining == 0 and shot_timer.is_stopped()
	)


func try_fire(shooter: CharacterBody2D, before_fire: Callable = Callable()) -> bool:
	if not _can_shoot() or definition.charge_shot != null or definition.beam is SustainedBeamDefinition:
		return false

	if before_fire.is_valid():
		before_fire.call()
	_burst_remaining = mini(definition.burst_count, magazine_ammo) - 1
	_burst_shooter = shooter if _burst_remaining > 0 else null
	_fire_round(shooter)
	return true


func _continue_burst() -> void:
	if _burst_remaining <= 0:
		return
	if not is_instance_valid(_burst_shooter) or definition == null or magazine_ammo <= 0:
		_cancel_burst()
		return
	var shooter := _burst_shooter
	_burst_remaining -= 1
	if _burst_remaining == 0:
		_burst_shooter = null
	_fire_round(shooter)


func _fire_round(shooter: CharacterBody2D) -> void:
	var world := shooter.get_parent()
	var aim_direction := global_transform.y.normalized()
	var half_angle := minf(_spread, definition.max_spread)
	var direction := aim_direction.rotated(deg_to_rad(randf_range(-half_angle, half_angle)))
	var origin := muzzle.global_position
	if not definition.alternate_muzzle_in_texture.is_zero_approx() and definition.beam == null:
		if _use_second_barrel:
			origin = held_art.to_global(definition.alternate_muzzle_in_texture)
		_use_second_barrel = not _use_second_barrel
	var query := Projectile.make_hit_query(
		shooter.global_position, origin, shot_collision_mask, shooter.get_rid()
	)
	var near_hit := get_world_2d().direct_space_state.intersect_ray(query)

	var attack := HitDamage.origin(shooter, &"gun", false, definition)
	if shooter.has_method(&"reveal_use"):
		shooter.reveal_use()
	magazine_ammo -= 1
	if shooter.has_method(&"on_round_fired"):
		shooter.on_round_fired(definition)
	shot_timer.start(definition.burst_spacing if _burst_remaining > 0 else definition.shot_interval)
	_spread = minf(half_angle + definition.spread_per_shot, definition.max_spread)
	set_physics_process(_spread > 0.0)
	ammo_changed.emit()

	if muzzle_flash != null and definition.muzzle_flash_enabled:
		muzzle_flash.position = muzzle.to_local(origin)
		muzzle_flash.trigger(
			definition.muzzle_flash_color,
			definition.muzzle_flash_scale,
			definition.muzzle_flash_duration,
			definition.muzzle_flash_strip
		)

	if definition.beam != null:
		_fire_beam(world, shooter, direction, near_hit, attack)
		return

	var sides := [-1.0, 1.0] if definition.projectile_pattern == GunDefinition.ProjectilePattern.DOUBLE_HELIX else [0.0]
	for side: float in sides:
		# The muzzle art can overlap cover before the player's collider touches it.
		if not near_hit.is_empty():
			Projectile.resolve_hit(world, impact_scene, definition, near_hit, direction, flesh_impact_scene, surface_pixel_scene, attack)
			continue
		var projectile := projectile_scene.instantiate() as Projectile
		world.add_child(projectile)
		projectile.launch(
			origin,
			direction,
			definition,
			shooter.get_rid(),
			shot_collision_mask,
			impact_scene,
			flesh_impact_scene,
			surface_pixel_scene,
			attack,
			side
		)


func _fire_beam(world: Node, shooter: CharacterBody2D, direction: Vector2, near_hit: Dictionary, attack: Dictionary) -> void:
	var start := muzzle.global_position
	var endpoint := start + direction * definition.projectile_range
	var hit := near_hit
	if hit.is_empty():
		var query := Projectile.make_hit_query(start, endpoint, shot_collision_mask, shooter.get_rid())
		hit = get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		endpoint = hit["position"]
		Projectile.resolve_hit(world, impact_scene, definition, hit, direction, flesh_impact_scene, surface_pixel_scene, attack)

	# If the muzzle intersects cover, the impact is on the near face only.
	if near_hit.is_empty() and not start.is_equal_approx(endpoint):
		var flash := BeamFlash.new()
		world.add_child(flash)
		flash.show_between(start, endpoint, definition.beam)


func start_reload() -> void:
	if definition == null or _burst_remaining > 0 or is_reloading() or reserve_ammo <= 0 or magazine_ammo >= definition.magazine_size:
		return
	cancel_trigger()
	reload_timer.start(definition.reload_duration)
	ammo_changed.emit()


func is_reloading() -> bool:
	return not reload_timer.is_stopped()


func holster() -> void:
	_use_second_barrel = false
	cancel_trigger()
	_cancel_burst()
	if is_reloading():
		reload_timer.stop()
		ammo_changed.emit()
	if muzzle_flash != null:
		muzzle_flash.stop_flash()
	hide()


func _cancel_burst() -> void:
	if _burst_remaining <= 0:
		return
	_burst_remaining = 0
	_burst_shooter = null
	if definition != null:
		shot_timer.start(definition.shot_interval)


func _finish_reload() -> void:
	var loaded := mini(definition.magazine_size - magazine_ammo, reserve_ammo)
	magazine_ammo += loaded
	reserve_ammo -= loaded
	ammo_changed.emit()
