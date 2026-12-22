extends CharacterBody2D
## All gameplay runs on physics ticks. One attack alternates with one telegraph.
enum State { GUARD, TRACK, SWEEP, RETURNING, DOWN }
const BULLET := preload("res://game/weapons/projectiles/projectile.tscn")
const FLESH := preload("res://game/weapons/effects/blood_ooze.tscn")
const DEBRIS := preload("res://game/weapons/effects/surface_pixel_burst.tscn")
const IMPACT := preload("res://game/weapons/effects/surface_impact.tscn")

const Settings := preload("res://game/boss/gorilla_settings.gd")
@export var settings: Settings

@onready var rig: Node2D = $Rig
@onready var gun: Sprite2D = $Rig/Arms/Gun
@onready var barrel: Sprite2D = $Rig/Arms/Gun/Barrel
@onready var muzzle: Marker2D = $Rig/Arms/Gun/Barrel/Muzzle
@onready var flash_art: Polygon2D = $Rig/Arms/Gun/Barrel/Muzzle/Flash
@onready var _rest_position := barrel.position

var max_health: float:
	get: return settings.max_health
var leash: float:
	get: return settings.leash
var bullet: GunDefinition:
	get: return settings.bullet

var health := 0.0
var frost := preload("res://game/weapons/effects/frost_slow.gd").new()
var state := State.GUARD
var home: Vector2
var target: DemoPawn
var combat: DemoCombat
var _clock := 0.0
var _idle := 0.0
var _return_corners: Array[Vector2] = []
var _think_in := 0.0
var _threat: Array[Dictionary] = []
var _windup := 0.0
var _elapsed := 0.0
var _shot_in := 0.0
var _sweep_axis := 0.0
var _next_sweep := false
var _since_shot := INF
var _hit_flash := 0.0


func _ready() -> void:
	home = global_position
	health = max_health
	flash_art.color = bullet.muzzle_flash_color
	flash_art.scale = Vector2.ONE * bullet.muzzle_flash_scale


func get_team_id() -> int:
	return -1


func get_hit_surface() -> StringName:
	return &"flesh"


func take_damage(attack: Dictionary, amount: float, _point: Vector2) -> bool:
	if state == State.DOWN or attack.team < 0 or amount <= 0:
		return false
	health = maxf(0.0, health - amount)
	_hit_flash = 0.08
	var shooter := instance_from_id(attack.source) as DemoPawn if is_instance_id_valid(attack.source) else null
	if health <= 0:
		state = State.DOWN
		collision_layer = 0
		set_physics_process(false)
		get_parent().boss_defeated(self, shooter)
		queue_free()
	elif is_instance_valid(shooter) and state != State.RETURNING:
		_threat.append({"id": attack.source, "at": _clock, "damage": amount})
	return true


func _choose_target() -> DemoPawn:
	while not _threat.is_empty() and _clock - _threat.front().at > settings.threat_window:
		_threat.pop_front()
	var totals := {}
	for hit in _threat:
		totals[hit.id] = totals.get(hit.id, 0.0) + hit.damage
	var best: DemoPawn
	var highest := -INF
	for pawn in combat.pawns:
		if not pawn.alive or pawn.spawn_protection > 0.0:
			continue
		var distance := global_position.distance_to(pawn.global_position)
		var recent: float = totals.get(pawn.get_instance_id(), 0.0)
		if distance > (settings.retaliation_radius if recent > 0.0 else settings.aggro_radius):
			continue
		if not combat.can_see_boss_target(global_position, pawn):
			continue
		var score := recent - distance * 0.00001
		if score > highest:
			best = pawn
			highest = score
	return best


func _pursue(offset: Vector2) -> void:
	var distance_left := maxf(0.0, offset.length() - settings.stop_range)
	# Turn into the chase first, then ease to a stop at firing distance.
	var facing := maxf(0.0, rig.transform.y.normalized().dot(offset.normalized()))
	var speed := minf(settings.move_speed * frost.factor, distance_left * 4.0)
	velocity = offset.normalized() * speed * facing
	if velocity.is_zero_approx():
		return
	var before := global_position
	move_and_slide()
	# Keep only bends around cover. Test the full body, not a ray through its centre.
	var anchor := home if _return_corners.is_empty() else _return_corners[-1]
	if not _return_corners.is_empty() and not test_move(global_transform, home - global_position):
		_return_corners.clear()
	elif before.distance_to(anchor) > 2.0 and test_move(global_transform, anchor - global_position):
		_return_corners.append(before)


func _return_home(delta: float) -> void:
	state = State.RETURNING
	target = null
	_threat.clear()
	health = minf(max_health, health + settings.regen_per_second * delta)
	while not _return_corners.is_empty() and global_position.distance_to(_return_corners[-1]) < 2.0:
		_return_corners.pop_back()
	var destination := home if _return_corners.is_empty() else _return_corners[-1]
	var travel := destination - global_position
	if travel.length_squared() > 4.0:
		_face(travel.angle(), delta)
	velocity = travel.limit_length(settings.move_speed * frost.factor * settings.return_speed_multiplier * delta) / delta
	move_and_slide()
	if global_position.distance_to(home) < 2.0 and health >= max_health:
		state = State.GUARD
		_return_corners.clear()
		_idle = 0.0
		_think_in = 0.0
		_next_sweep = false


func _prepare() -> void:
	state = State.SWEEP if _next_sweep and health <= max_health * settings.mixed_at else State.TRACK
	_next_sweep = state == State.TRACK
	_windup = settings.warning_seconds
	_elapsed = 0.0
	_shot_in = 0.0
	_sweep_axis = global_position.direction_to(target.global_position).angle()


func _face(angle: float, delta: float) -> void:
	rig.rotation = rotate_toward(rig.rotation, angle - PI/2, deg_to_rad(settings.turn_speed) * delta)


func _animate_gun(delta: float) -> void:
	_since_shot += delta
	# Fade via modulation to keep both polygon buffers resident on WebGL.
	flash_art.modulate.a = 1.0 if bullet.muzzle_flash_enabled and _since_shot < bullet.muzzle_flash_duration else 0.0
	var t := minf(_since_shot / settings.recoil_seconds, 1.0)
	# Short kick, smooth return. Both hands stay on the fixed receiver.
	var kick := sin(PI * sqrt(t)) if t < 1.0 else 0.0
	barrel.position = _rest_position + Vector2.UP * settings.recoil_pixels * kick
	gun.modulate = Color(1.7, 0.83, 0.60) if health <= max_health * settings.enraged_at else Color.WHITE


func _physics_process(delta: float) -> void:
	if combat == null:
		return
	frost.tick(delta)
	_clock += delta
	_animate_gun(delta)
	_hit_flash = maxf(0, _hit_flash - delta)
	rig.modulate = Color.WHITE.lerp(Color(1.6,0.55,0.5), _hit_flash / 0.08)
	queue_redraw()
	if state == State.RETURNING or global_position.distance_to(home) > leash:
		_return_home(delta)
		return
	_think_in -= delta
	if _think_in <= 0.0 or (target != null and not target.alive):
		_think_in = settings.evaluate_every
		target = _choose_target()
	if target == null:
		velocity = Vector2.ZERO
		state = State.GUARD
		_idle += delta
		if _idle >= settings.reset_after and (health < max_health or global_position.distance_to(home) > 2.0):
			_return_home(delta)
		return
	_idle = 0.0
	if state == State.GUARD:
		_prepare()
	var offset := target.global_position - global_position
	var sweeping := state == State.SWEEP
	var angle := offset.angle()
	if sweeping:
		angle = _sweep_axis + deg_to_rad(settings.sweep_angle) * (clampf(_elapsed / settings.attack_seconds, 0, 1) - 0.5)
	_face(angle, delta)
	if sweeping:
		velocity = Vector2.ZERO
	else:
		_pursue(offset)
	if _windup > 0.0:
		_windup = maxf(0.0, _windup - delta)
		return
	_elapsed += delta
	_shot_in -= delta
	if _shot_in <= 0:
		_shot_in += settings.enraged_interval if health <= max_health * settings.enraged_at else bullet.shot_interval
		_fire()
	if _elapsed >= settings.attack_seconds:
		_prepare()


func _fire() -> void:
	var spread := deg_to_rad(settings.spread_degrees)
	var heading := muzzle.global_transform.y.normalized().rotated(randf_range(-spread, spread))
	var origin := muzzle.global_position
	var attack := HitDamage.origin(self, &"minigun", false, bullet)
	var query := Projectile.make_hit_query(global_position, origin, 3, get_rid())
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	_since_shot = 0.0
	flash_art.modulate.a = 1.0 if bullet.muzzle_flash_enabled else 0.0
	if not hit.is_empty():
		Projectile.resolve_hit(combat, IMPACT, bullet, hit, heading, FLESH, DEBRIS, attack)
		return
	var pellet := BULLET.instantiate() as Projectile
	combat.add_child(pellet)
	pellet.launch(origin, heading, bullet, get_rid(), 3, IMPACT, FLESH, DEBRIS, attack)


func _draw() -> void:
	if state == State.RETURNING:
		draw_arc(Vector2.ZERO, 132, 0, TAU, 36, Color("#75eeae"), 6)
		return
	if target == null:
		return
	var angle: float = rig.rotation + PI/2
	if _windup > 0:
		var tint := Color("#ffcb6e99")
		if state == State.SWEEP:
			var span := deg_to_rad(settings.sweep_angle) * 0.5
			draw_arc(Vector2.ZERO, 360, _sweep_axis - span, _sweep_axis + span, 32, tint, 5)
			for side in [-1.0, 1.0]:
				var ray := Vector2.from_angle(_sweep_axis + span * side)
				draw_dashed_line(ray*180, ray*720, tint, 5, 26)
		else:
			var ray := Vector2.from_angle(angle)
			draw_dashed_line(to_local(muzzle.global_position), ray*820, tint, 5, 26)
