@tool
class_name GunDefinition
extends Resource

@export var display_name := "Gun"
@export_range(1, 4) var tier := 1

@export_group("Combat")
@export_range(1, 1000, 1, "or_greater") var damage := 25
@export_range(0.05, 10.0, 0.01, "or_greater", "suffix:s") var shot_interval := 0.25
@export var automatic := false
@export_range(1, 200, 1, "or_greater") var magazine_size := 8
@export_range(0, 1000, 1, "or_greater") var starting_reserve := 32
@export_range(0.05, 10.0, 0.01, "or_greater", "suffix:s") var reload_duration := 1.0
@export_range(10.0, 4000.0, 1.0, "or_greater", "suffix:px/s") var projectile_speed := 760.0
@export_range(1.0, 4000.0, 1.0, "or_greater", "suffix:px") var projectile_range := 580.0

@export_group("Art")
@export var held_texture: Texture2D:
	set(value):
		held_texture = value
		emit_changed()
## Offsets are relative to the centered hold pose before the visual scale.
@export var held_top_left := Vector2(-3, 8):
	set(value):
		held_top_left = value
		emit_changed()
@export var muzzle_offset := Vector2(-1, 19):
	set(value):
		muzzle_offset = value
		emit_changed()
@export var projectile_texture: Texture2D
@export_range(0.25, 5.0, 0.05, "or_greater") var projectile_scale := 1.5
@export var impact_frames: SpriteFrames
@export_range(0.25, 5.0, 0.05, "or_greater") var impact_scale := 1.5
