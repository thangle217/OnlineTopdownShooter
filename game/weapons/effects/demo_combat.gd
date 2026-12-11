class_name DemoCombat
extends Node2D

var pawns: Array[DemoPawn]
var smokes: Array[SmokeCloud] = []


func wall_hit(from: Vector2, to: Vector2, mask := 1) -> Dictionary:
	if from.is_equal_approx(to):
		return {}
	var query := PhysicsRayQueryParameters2D.create(from, to, mask)
	query.hit_from_inside = true
	return get_world_2d().direct_space_state.intersect_ray(query)


func can_see(viewer: DemoPawn, target: DemoPawn) -> bool:
	if not target.alive:
		return false
	if not wall_hit(viewer.global_position, target.global_position).is_empty():
		return false
	return smoke_visible(viewer.global_position, target.global_position)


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


func throw_grenade(pawn: DemoPawn, definition: GrenadeDefinition, aim: Vector2) -> void:
	var grenade := ThrownGrenade.new()
	grenade.definition = definition
	grenade.combat = self
	grenade.attack = HitDamage.origin(pawn, &"frag", true)
	grenade.position = to_local(pawn.global_position)
	grenade.destination = pawn.global_position + (aim - pawn.global_position).limit_length(definition.throw_range)
	add_child(grenade)


func detonate(grenade: ThrownGrenade) -> void:
	var point := grenade.global_position
	var definition := grenade.definition
	if definition.kind == GrenadeDefinition.Kind.SMOKE:
		var cloud := SmokeCloud.new()
		cloud.position = to_local(point)
		cloud.definition = definition
		add_child(cloud)
		smokes.append(cloud)
		cloud.tree_exiting.connect(smokes.erase.bind(cloud))
		return
	show_blast(point, 54, 0.24)
	var target_hits := {}
	for index in definition.shard_count:
		var shard := FragShard.new()
		shard.setup(Vector2.from_angle(TAU * index / definition.shard_count), definition, grenade.attack, target_hits)
		shard.position = to_local(point)
		add_child(shard)


func show_blast(point: Vector2, radius: float, lifetime: float, warning := false) -> DemoBlast:
	var burst := DemoBlast.new()
	burst.position = to_local(point)
	burst.radius = radius
	burst.lifespan = lifetime
	burst.warning = warning
	add_child(burst)
	return burst


func cast_explosion(pawn: DemoPawn, definition: SpellCardDefinition, point: Vector2) -> void:
	var damage := HitDamage.origin(pawn, &"spell")
	for target in pawns:
		if target.global_position.distance_to(point) <= definition.effective_radius():
			if wall_hit(point, target.global_position).is_empty():
				HitDamage.apply(target, damage, definition.damage, point)
	if definition.effect_frames == null:
		show_blast(point, definition.effective_radius(), 0.24)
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


func stab(pawn: DemoPawn, definition: MeleeDefinition, direction: Vector2) -> void:
	var damage := HitDamage.origin(pawn, &"melee")
	for target in pawns:
		var offset := target.global_position - pawn.global_position
		var along := offset.dot(direction)
		if along > 0.0 and along <= definition.reach and absf(offset.cross(direction)) <= definition.width * 0.5:
			if wall_hit(pawn.global_position, target.global_position).is_empty():
				HitDamage.apply(target, damage, definition.damage, target.global_position)
