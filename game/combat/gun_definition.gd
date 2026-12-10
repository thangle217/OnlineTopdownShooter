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

@export_group("Spread")
## A shot widens the random angle for the next shot. The first shot starts at zero.
@export_range(0.0, 30.0, 0.1, "suffix:°") var spread_per_shot := 0.0
## Maximum deviation to either side of the aim direction.
@export_range(0.0, 45.0, 0.1, "suffix:°") var max_spread := 12.0
@export_range(0.1, 90.0, 0.1, "suffix:°/s") var spread_recovery := 12.0

@export_group("Art")
## Original inventory sprite shown in the loadout HUD.
@export var inventory_icon: Texture2D
@export var use_rifle_hold_pose := false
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

@export_group("Tracer Trail")
@export var trail_enabled := true
@export var trail_color := Color(1.0, 0.93, 0.68, 0.72)
@export_range(0.0, 500.0, 2.0, "or_greater", "suffix:px") var trail_length := 210.0
@export_range(1.0, 24.0, 0.5, "or_greater", "suffix:px") var trail_width := 8.0
@export_range(0.0, 0.3, 0.01, "suffix:s") var trail_linger_duration := 0.07

@export_group("Muzzle Flash")
@export var muzzle_flash_enabled := true
@export var muzzle_flash_color := Color(1.0, 0.90, 0.55, 0.92)
@export_range(0.25, 4.0, 0.05, "or_greater") var muzzle_flash_scale := 1.0
@export_range(0.01, 0.2, 0.005, "suffix:s") var muzzle_flash_duration := 0.045

@export_group("Impact Pixels")
@export_range(0, 24, 1) var impact_pixel_count := 6
@export_range(0.5, 3.0, 0.1, "or_greater") var impact_pixel_scale := 1.0
