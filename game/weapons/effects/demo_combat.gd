class_name DemoCombat
extends Node2D

var pawns: Array[DemoPawn]
var boss: CharacterBody2D
var smokes: Array[SmokeCloud] = []


func damage_targets() -> Array[PhysicsBody2D]:
	var targets: Array[PhysicsBody2D] = []
	targets.append_array(pawns)
	if is_instance_valid(boss) and not boss.is_queued_for_deletion():
		targets.append(boss)
	for child in get_children():
		if child is PlaytestDummy:
			targets.append(child)
	return targets


# Large targets can be hit at the rim even when their centre is out of reach.
func _extra_radius(target: PhysicsBody2D) -> float:
	if target != boss and not target is PlaytestDummy:
		return 0.0
	var collider: CollisionShape2D = target.get_node("Collider")
	return (collider.shape as CircleShape2D).radius * collider.global_scale.x


func wall_hit(from: Vector2, to: Vector2, mask := 1) -> Dictionary:
	if from.is_equal_approx(to):
		return {}
	var query := PhysicsRayQueryParameters2D.create(from, to, mask)
	query.hit_from_inside = true
	return get_world_2d().direct_space_state.intersect_ray(query)


func can_see_boss_target(origin: Vector2, pawn: DemoPawn) -> bool:
	return wall_hit(origin, pawn.global_position).is_empty() and pawn_visible(origin, pawn)


func can_see(viewer: DemoPawn, target: DemoPawn) -> bool:
	if not target.alive:
		return false
	if not wall_hit(viewer.global_position, target.global_position).is_empty():
		return false
	return pawn_visible(viewer.global_position, target)


func pawn_visible(from: Vector2, target: DemoPawn) -> bool:
	if smokes.is_empty():
		return true
	# Test exposed edges, then let the smoke sprite cover only the pixels inside.
	var radius := (target.get_node("Collider").shape as CircleShape2D).radius * target.global_scale.x
	for offset in [Vector2.ZERO, Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var point: Vector2 = target.global_position + offset * radius
		if smoke_visible(from, point):
			return true
	return false


func smoke_depth(point: Vector2) -> float:
	var depth := 0.0
	for cloud in smokes:
		var distance := cloud.global_position.distance_to(point)
		depth = maxf(depth, smoothstep(0.0, 40.0, cloud.current_radius() - distance))
	return depth


func smoke_visible(from: Vector2, to: Vector2) -> bool:
	for cloud in smokes:
		if cloud.blocks(from, to):
			return false
	return true


func vision_radius_at(point: Vector2) -> float:
	var radius := INF
	for cloud in smokes:
		if cloud.contains(point):
			radius = minf(radius, cloud.definition.inner_vision)
	return radius if is_finite(radius) else 0.0


func throw_grenade(pawn: DemoPawn, definition: GrenadeDefinition, aim: Vector2, power := 1.0, remaining := -1.0) -> void:
	var attack := HitDamage.origin(pawn, &"frag", true, definition)
	if remaining == 0.0:
		detonate(pawn.global_position, definition, attack)
		return
	var grenade := ThrownGrenade.new()
	grenade.definition = definition
	grenade.combat = self
	grenade.attack = attack
	grenade.position = to_local(pawn.global_position)
	var direction := pawn.global_position.direction_to(aim)
	if direction.is_zero_approx():
		direction = pawn.visual.global_transform.y.normalized()
	grenade.launch(direction, power, remaining if remaining > 0.0 else definition.fuse)
	add_child(grenade)


func detonate(point: Vector2, definition: GrenadeDefinition, attack: Dictionary) -> void:
	if definition.kind == GrenadeDefinition.Kind.SMOKE:
		var cloud := SmokeCloud.new()
		cloud.position = to_local(point)
		cloud.definition = definition
		add_child(cloud)
		smokes.append(cloud)
		cloud.tree_exiting.connect(smokes.erase.bind(cloud))
		return
	var flash := preload("res://game/weapons/effects/frag_flash.gd").new()
	flash.position = to_local(point)
	flash.scale = Vector2.ONE * definition.burst_scale
	add_child(flash)
	var target_hits := {}
	for index in definition.shard_count:
		var shard := FragShard.new()
		shard.setup(Vector2.from_angle(TAU * index / definition.shard_count), definition, attack, target_hits)
		shard.position = to_local(point)
		add_child(shard)


func show_blast(point: Vector2, spell: SpellCardDefinition, lifetime: float, warning := false) -> DemoBlast:
	var burst := DemoBlast.new()
	burst.position = to_local(point)
	burst.extents = spell.half_extents()
	burst.rectangular = spell.is_rectangle()
	burst.ice = spell.effect == SpellCardDefinition.Effect.ICE_WALL
	burst.lifespan = lifetime
	burst.warning = warning
	add_child(burst)
	return burst


func ice_plan(spell: SpellCardDefinition, point: Vector2, angle := 0.0) -> Dictionary:
	return preload("res://game/weapons/effects/ice_placement.gd").plan(self, spell, point, angle)


func cast_ice_wall(pawn: DemoPawn, spell: SpellCardDefinition, point: Vector2, angle := 0.0) -> bool:
	# Actors can enter the warning area during the cast. Revalidate before spending a card.
	var plan := ice_plan(spell, point, angle)
	if plan.is_empty():
		return false
	var attack := HitDamage.origin(pawn, &"spell", false, spell)
	for move in plan.moves:
		var actor: CharacterBody2D = move.body
		var start := actor.global_position
		var direction := start.direction_to(move.destination)
		# Move the collider at once. The sprite catches up during the formation animation.
		actor.global_position = move.destination
		var art: Node2D = actor.get_node("Visual" if actor is DemoPawn else "Rig")
		var offset := actor.to_local(start)
		art.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(
				art, "position", Vector2.ZERO, 0.13).from(offset)
		if HitDamage.apply(actor, attack, spell.damage, start, direction) and actor.health > 0.0:
			actor.frost.apply(spell.slow_fraction, spell.slow_seconds)
	for target in damage_targets():
		if target is PlaytestDummy and spell.covers((target.global_position - point).rotated(-angle), _extra_radius(target)):
			HitDamage.apply(target, attack, spell.damage, point)
	var wall := preload("res://game/weapons/effects/ice_wall.gd").new()
	wall.position = to_local(point)
	wall.rotation = angle
	wall.setup(spell)
	add_child(wall)
	return true


func cast_explosion(pawn: DemoPawn, definition: SpellCardDefinition, point: Vector2) -> void:
	var damage := HitDamage.origin(pawn, &"spell", false, definition)
	for target in damage_targets():
		if definition.covers(target.global_position - point, _extra_radius(target)):
			if wall_hit(point, target.global_position).is_empty():
				HitDamage.apply(target, damage, definition.damage, point, point.direction_to(target.global_position))
	if definition.effect_frames == null:
		show_blast(point, definition, 0.24)
		return
	var art := AnimatedSprite2D.new()
	art.sprite_frames = definition.effect_frames
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.position = to_local(point)
	art.scale = Vector2.ONE * definition.effect_scale
	art.z_index = 8
	add_child(art)
	art.animation_finished.connect(art.queue_free)
	art.play(&"explode", definition.effect_fps / definition.effect_frames.get_animation_speed(&"explode"))


func stab(pawn: DemoPawn, definition: MeleeDefinition, direction: Vector2) -> bool:
	var landed := false
	var damage := HitDamage.origin(pawn, &"melee", false, definition)
	for target in damage_targets():
		var offset := target.global_position - pawn.global_position
		var along := offset.dot(direction)
		var outside_reach := maxf(0.0, along - definition.reach)
		var outside_width := maxf(0.0, absf(offset.cross(direction)) - definition.width * 0.5)
		var radius := _extra_radius(target)
		if along > 0.0 and Vector2(outside_reach, outside_width).length_squared() <= radius * radius:
			if wall_hit(pawn.global_position, target.global_position).is_empty():
				if HitDamage.apply(target, damage, definition.damage, target.global_position, direction):
					landed = true
	return landed
