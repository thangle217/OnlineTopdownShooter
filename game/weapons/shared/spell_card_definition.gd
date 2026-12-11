@tool
class_name SpellCardDefinition
extends ItemDefinition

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


func effective_radius() -> float:
	return radius * hitbox_scale
