@tool
class_name MeleeDefinition
extends ItemDefinition

@export var held_texture: Texture2D
@export var held_scale := 0.6
@export_range(1, 300) var damage := 30
@export_range(1.0, 1000.0, 1, "suffix:px") var reach := 150.0
@export_range(1.0, 300.0, 1, "suffix:px") var width := 90.0
@export_range(0.01, 2.0, 0.01, "suffix:s") var hit_time := 0.12
@export_range(0.05, 5.0, 0.01, "suffix:s") var cooldown := 0.55
