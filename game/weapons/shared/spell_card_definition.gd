@tool
class_name SpellCardDefinition
extends ItemDefinition

enum Effect { EXPLOSION, SELF_HEAL, ICE_WALL }
enum Footprint { CIRCLE, RECTANGLE }
enum Aim { READY, TOO_FAR, BLOCKED, FULL_HEALTH, NO_SPACE }

@export var effect := Effect.EXPLOSION
@export var footprint := Footprint.CIRCLE
## Local dimensions, before hitbox scaling.
@export var rectangle_size := Vector2(360, 180)
@export_range(1, 1000) var healing := 40
## Short left-click instruction for a self cast. Leave blank to use the heal amount.
@export var action_hint := ""
## Optional five-column atlas. Only the gem changes with the drop rank.
@export var rank_strip: Texture2D:
	set(value):
		rank_strip = value
		_refresh_rank_icon()

@export_group("Ice Wall")
@export_range(1, 90, 1, "suffix:°") var rotation_step_degrees := 15
@export_range(0.1, 30.0, 0.1, "suffix:s") var wall_duration := 5.0
@export_range(0.0, 0.95, 0.01) var slow_fraction := 0.2
@export_range(0.0, 10.0, 0.1, "suffix:s") var slow_seconds := 2.0

@export_group("Casting")

@export_range(0, 1, 0.01) var cast_speed_scale := 0.85

@export_range(1, 5) var rarity_stars := 1
@export_range(1, 3000, 1, "suffix:px") var cast_range := 650.0
@export_range(0.05, 5, 0.05, "suffix:s") var cast_time := 0.35
@export_range(0.05, 10, 0.05, "suffix:s") var cooldown := 0.65
@export_range(1, 300) var damage := 30
@export_range(1, 1000, 1, "suffix:px") var radius := 180.0
@export_range(0.05, 10, 0.05) var hitbox_scale := 1.0
@export_range(0.05, 20, 0.05) var effect_scale := 6.0
@export var effect_frames: SpriteFrames
@export_range(1, 60) var effect_fps := 14.0


func _refresh_rank_icon() -> void:
	if not rank_strip:
		return
	var size := rank_strip.get_size() / Vector2(5, 1)
	var icon := AtlasTexture.new()
	icon.atlas = rank_strip
	icon.region = Rect2(Vector2(size.x * (drop_rank - 1), 0), size)
	icon.filter_clip = true
	inventory_icon = icon


func effective_radius() -> float:
	return radius * hitbox_scale


func targets_self() -> bool:
	return effect == Effect.SELF_HEAL


func hint() -> String:
	return action_hint.strip_edges() if not action_hint.strip_edges().is_empty() else "Hồi %d HP" % healing


func aim_status(pawn: DemoPawn, point: Vector2, combat: DemoCombat) -> Aim:
	if targets_self():
		return Aim.FULL_HEALTH if pawn.health >= pawn.max_health else Aim.READY
	if pawn.global_position.distance_squared_to(point) > cast_range * cast_range:
		return Aim.TOO_FAR
	if not combat.wall_hit(pawn.global_position, point).is_empty():
		return Aim.BLOCKED
	if effect == Effect.ICE_WALL and combat.ice_plan(self, point, pawn.ice_angle).is_empty():
		return Aim.NO_SPACE
	return Aim.READY


func is_rectangle() -> bool:
	return footprint == Footprint.RECTANGLE or effect == Effect.ICE_WALL


func half_extents() -> Vector2:
	if is_rectangle():
		return rectangle_size.abs().max(Vector2.ONE) * hitbox_scale * 0.5
	return Vector2.ONE * effective_radius()


func covers(offset: Vector2, margin: float) -> bool:
	if is_rectangle():
		return (offset.abs() - half_extents()).max(Vector2.ZERO).length_squared() <= margin * margin
	return offset.length() <= effective_radius() + margin
