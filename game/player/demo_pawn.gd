class_name DemoPawn
extends PlayerPawn

signal inventory_changed

const GUN_SCENE := preload("res://game/weapons/shared/gun.tscn")
const DEFAULT_POSES := [
	preload("res://game/player/poses/hero.tres"),
	preload("res://game/player/poses/terrorist.tres"),
]

@export_enum("Blue", "Red") var team_id := 0
@export var max_health := 100.0

var health := 0.0
var alive := false
var spawn_protection := 0.0
var respawn_remaining := 0.0
var flag_cooldown := 0.0
var carrying_own_flag := false
var base_team := -1
var kills := 0
var deaths := 0
var captures := 0
var life_serial := 0
var guns: Array[Gun] = [null, null]
var melee: MeleeDefinition
var cards := ConsumableBox.new(5)
var grenades := ConsumableBox.new(4)

var _melee_cooldown := 0.0
var _grenade_cooldown := 0.0
var _spell_cooldown := 0.0
var _stab_delay := -1.0
var _stab_direction: Vector2
var _spell_delay := -1.0
var _spell: SpellCardDefinition
var _spell_target: Vector2
var _telegraph: DemoBlast

@onready var held_item: Sprite2D = $Visual/Hand/Item
@onready var hand_skin: Sprite2D = $Visual/Hand/Skin
@onready var stab_animation: AnimationPlayer = $MeleeAnimation


func _ready() -> void:
	if poses == null:
		poses = DEFAULT_POSES[team_id]
	equipped_slot = 0
	set_physics_process(false)
	add_to_group(&"demo_pawns")
	_refresh_equipment()



func _process(_delta: float) -> void:
	if $Visual/MeleeArm.visible:
		$Visual/MeleeArm.queue_redraw()


func get_team_id() -> int:
	return team_id


func get_gun_in_slot(slot: int) -> Gun:
	if slot >= 0 and slot < guns.size():
		return guns[slot]
	return null


func equip(slot: int) -> void:
	if slot == equipped_slot or slot < 0 or slot > 4:
		return
	if is_instance_valid(equipped_gun):
		equipped_gun.holster()
	cancel_cast()
	_stab_delay = -1.0
	stab_animation.stop()
	$Visual/Hand.position = Vector2.ZERO
	equipped_slot = slot
	_refresh_equipment()


func move_and_aim(direction: Vector2, aim: Vector2, delta: float) -> void:
	var previous := global_position
	var slow := 0.85 if base_team >= 0 and base_team != team_id and spawn_protection <= 0.0 else 1.0
	var speed := get_effective_move_speed() * slow * (1.15 if carrying_own_flag else 1.0)
	velocity = direction.limit_length() * speed
	move_and_slide()
	_update_water_ripples(delta, global_position.distance_to(previous))
	if not stab_animation.is_playing():
		aim_at(aim)


func tick(delta: float, combat: DemoCombat) -> void:
	flag_cooldown = maxf(0.0, flag_cooldown - delta)
	spawn_protection = maxf(0.0, spawn_protection - delta)
	_melee_cooldown = maxf(0.0, _melee_cooldown - delta)
	_grenade_cooldown = maxf(0.0, _grenade_cooldown - delta)
	_spell_cooldown = maxf(0.0, _spell_cooldown - delta)
	if _stab_delay >= 0.0:
		_stab_delay -= delta
		if _stab_delay <= 0.0:
			_stab_delay = -1.0
			combat.stab(self, melee, _stab_direction)
	if _spell_delay >= 0.0:
		_spell_delay -= delta
		if _spell_delay <= 0.0:
			combat.cast_explosion(self, _spell, _spell_target)
			_spell_cooldown = _spell.cooldown
			cards.remove(cards.selected, 1)
			cancel_cast()
			_refresh_equipment()


func attack(aim: Vector2, pressed: bool, held: bool, combat: DemoCombat) -> void:
	if not alive or not _controls_enabled:
		return
	if is_instance_valid(equipped_gun):
		if pressed or (held and equipped_gun.definition.automatic):
			equipped_gun.try_fire(self, _end_protection)
		return
	if not pressed:
		return
	match equipped_slot:
		2:
			if melee != null and _melee_cooldown <= 0.0:
				_end_protection()
				_melee_cooldown = melee.cooldown
				_stab_delay = melee.hit_time
				_stab_direction = visual.global_transform.y.normalized()
				stab_animation.play(&"stab", -1.0, 0.12 / melee.hit_time)
		3:
			_begin_cast(aim, combat)
		4:
			var grenade := grenades.selected_item() as GrenadeDefinition
			if grenade != null and _grenade_cooldown <= 0.0:
				_end_protection()
				combat.throw_grenade(self, grenade, aim)
				_grenade_cooldown = 0.45
				grenades.remove(grenades.selected, 1)
				_refresh_equipment()


func _begin_cast(aim: Vector2, combat: DemoCombat) -> void:
	if _spell_delay >= 0.0 or _spell_cooldown > 0.0:
		return
	var spell := cards.selected_item() as SpellCardDefinition
	if spell == null or aim.distance_to(global_position) > spell.cast_range:
		return
	if not combat.wall_hit(global_position, aim).is_empty():
		return
	_end_protection()
	_spell_target = aim
	_spell = spell
	_spell_delay = spell.cast_time
	_telegraph = combat.show_blast(aim, spell.effective_radius(), spell.cast_time, true)


func cancel_cast() -> void:
	_spell_delay = -1.0
	_spell = null
	if is_instance_valid(_telegraph):
		_telegraph.queue_free()
	_telegraph = null


func set_controls_enabled(enabled: bool) -> void:
	super.set_controls_enabled(enabled)
	if not enabled:
		cancel_cast()


func take_damage(attack_data: Dictionary, amount: float, _where: Vector2) -> bool:
	if not alive or spawn_protection > 0.0:
		return false
	var is_self: bool = attack_data["source"] == get_instance_id()
	if attack_data["team"] == team_id and (not is_self or not attack_data["allow_self"]):
		return false
	health = maxf(0.0, health - amount * (0.8 if base_team == team_id else 1.0))
	if health <= 0.0:
		alive = false
		get_parent().on_pawn_killed(self, attack_data["source"])
	return true


func spawn_at(point: Vector2, starting_gun: GunDefinition, protection: float) -> void:
	life_serial += 1
	global_position = point
	velocity = Vector2.ZERO
	health = max_health
	alive = true
	flag_cooldown = 0.0
	respawn_remaining = 0.0
	_melee_cooldown = 0.0
	_grenade_cooldown = 0.0
	_spell_cooldown = 0.0
	_water_zones.clear()
	spawn_protection = protection
	collision_layer = 2
	body.modulate = Color.WHITE
	visual.show()
	$FootShadow.show()
	guns[0] = _make_gun(starting_gun)
	equipped_slot = 0
	_refresh_equipment()


func release_loadout(world: Node2D) -> void:
	cancel_cast()
	_stab_delay = -1.0
	stab_animation.stop()
	collision_layer = 0
	visual.hide()
	$FootShadow.hide()
	for index in guns.size():
		if is_instance_valid(guns[index]):
			_drop(world, guns[index].definition, 1, guns[index])
			guns[index] = null
	if melee != null:
		_drop(world, melee)
		melee = null
	for box: ConsumableBox in [cards, grenades]:
		for index in box.slots.size():
			var item := box.item_at(index)
			for count in box.count_at(index):
				_drop(world, item)
		box.clear()
	_refresh_equipment()


func drop_stack(index: int, one: bool, world: Node2D) -> void:
	var box := equipped_box()
	if box == null or box.item_at(index) == null:
		return
	cancel_cast()
	var item := box.item_at(index)
	var count := box.remove(index, 1 if one else box.count_at(index))
	_drop(world, item, count)
	_refresh_equipment()


func equipped_box() -> ConsumableBox:
	match equipped_slot:
		3: return cards
		4: return grenades
		_: return null


func select_stack(index: int) -> void:
	var box := equipped_box()
	if box != null and box.item_at(index) != null:
		cancel_cast()
		box.selected = index
		_refresh_equipment()


func can_take(item: ItemDefinition) -> bool:
	return pickup_slot(item) >= 0


## Empty gun slots take priority. A full gun loadout requires selecting its replacement slot.
func pickup_slot(item: ItemDefinition) -> int:
	if item is GunDefinition:
		for slot in guns.size():
			if get_gun_in_slot(slot) == null:
				return slot
		return equipped_slot if equipped_slot < GUN_SLOT_COUNT else -1
	if item is MeleeDefinition:
		return 2
	if item is SpellCardDefinition and cards.can_add(item):
		return 3
	if item is GrenadeDefinition and grenades.can_add(item):
		return 4
	return -1


func pick_up(drop: ItemDrop, world: Node2D) -> void:
	if not alive or not is_instance_valid(drop) or drop.is_queued_for_deletion():
		return
	var item := drop.definition
	var slot := pickup_slot(item)
	if slot < 0 or drop.quantity <= 0:
		return
	if item is GunDefinition:
		var previous := get_gun_in_slot(slot)
		var gun := drop.gun
		if gun == null:
			gun = _make_gun(item)
			var location := drop.get_parent() as ItemDropLocation
			if location != null and not location.show_impact:
				gun.impact_scene = null
				gun.flesh_impact_scene = null
		else:
			drop.gun = null
			gun.reparent(gun_slots, false)
		if previous != null:
			_drop(world, previous.definition, 1, previous)
		guns[slot] = gun
		drop.consume(1)
	elif item is MeleeDefinition:
		_stab_delay = -1.0
		stab_animation.stop()
		$Visual/Hand.position = Vector2.ZERO
		if melee != null:
			_drop(world, melee)
		melee = item
		drop.consume(1)
	else:
		var box := cards if item is SpellCardDefinition else grenades
		drop.consume(box.add(item, drop.quantity))
	_refresh_equipment()


func active_item() -> ItemDefinition:
	if equipped_gun != null:
		return equipped_gun.definition
	if equipped_slot == 2:
		return melee
	var box := equipped_box()
	return box.selected_item() if box != null else null


func _make_gun(definition: GunDefinition) -> Gun:
	var gun := GUN_SCENE.instantiate() as Gun
	gun.definition = definition
	gun.hide()
	gun_slots.add_child(gun)
	return gun


func _drop(world: Node2D, item: ItemDefinition, count := 1, gun: Gun = null) -> void:
	world.place_player_drop(global_position, item, count, gun)


func _end_protection() -> void:
	spawn_protection = 0.0


func _refresh_equipment() -> void:
	equipped_gun = get_gun_in_slot(equipped_slot)
	var pose: HoldPose = poses.empty
	if equipped_gun != null:
		pose = poses.for_gun(equipped_gun.definition.gun_type)
		equipped_gun.set_grip(pose.grip)
		equipped_gun.show()
	elif equipped_slot == 2 and melee != null:
		pose = poses.knife
	apply_hold_pose(pose)
	held_item.texture = null
	held_item.rotation = 0.0
	held_item.self_modulate = Color.WHITE
	hand_skin.visible = equipped_slot == 2 and melee != null
	hand_skin.texture = pose.front_hand if hand_skin.visible else null
	$Visual/MeleeArm.visible = hand_skin.visible
	$Visual/FrontHand.visible = not hand_skin.visible
	if equipped_slot == 2 and melee != null:
		held_item.rotation = PI * 0.75
		held_item.texture = melee.held_texture
		held_item.scale = Vector2.ONE * melee.held_scale
	elif equipped_slot == 4:
		var grenade := grenades.selected_item() as GrenadeDefinition
		if grenade != null:
			held_item.texture = grenade.held_texture
			held_item.scale = Vector2.ONE * grenade.held_scale
			held_item.self_modulate = grenade.art_tint
	equipped_gun_changed.emit(equipped_gun)
	inventory_changed.emit()
