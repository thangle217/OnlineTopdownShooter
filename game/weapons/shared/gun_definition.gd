@tool
class_name GunDefinition
extends ItemDefinition

enum GunType { PISTOL, RIFLE, SNIPER, SMG, SHOTGUN, GRENADE_LAUNCHER, FLAMETHROWER }

@export var gun_type: GunType = GunType.PISTOL:
	set(value):
		gun_type = value
		emit_changed()
@export_range(1, 4) var tier := 1

@export_group("Combat")
@export_range(1, 1000, 1, "or_greater") var damage := 25
@export_range(0.05, 10.0, 0.01, "or_greater", "suffix:s") var shot_interval := 0.25
@export var automatic := false
@export_range(1, 200, 1, "or_greater") var magazine_size := 8
@export_range(0, 1000, 1, "or_greater") var starting_reserve := 32
@export_range(0.05, 10.0, 0.01, "or_greater", "suffix:s") var reload_duration := 1.0
@export_range(10.0, 10000.0, 1.0, "or_greater", "suffix:px/s") var projectile_speed := 760.0
@export_range(1.0, 4000.0, 1.0, "or_greater", "suffix:px") var projectile_range := 580.0

@export_group("Spread")
## A shot widens the random angle for the next shot. The first shot starts at zero.
@export_range(0.0, 30.0, 0.1, "suffix:°") var spread_per_shot := 0.0
## Maximum deviation to either side of the aim direction.
@export_range(0.0, 45.0, 0.1, "suffix:°") var max_spread := 12.0
@export_range(0.1, 90.0, 0.1, "suffix:°/s") var spread_recovery := 12.0

@export_group("Art")
@export var held_texture: Texture2D:
	set(value):
		held_texture = value
		emit_changed()
## Scales only the held sprite, in local units per source pixel.
@export_range(0.05, 4.0, 0.01, "or_greater") var held_texture_scale := 1.0:
	set(value):
		held_texture_scale = value
		emit_changed()
## Grip and muzzle coordinates are in source texture pixels from the top-left.
@export var grip_in_texture := Vector2(2, 1):
	set(value):
		grip_in_texture = value
		emit_changed()
@export var muzzle_in_texture := Vector2(2, 11):
	set(value):
		muzzle_in_texture = value
		emit_changed()
@export var grip_offset := Vector2.ZERO:
	set(value):
		grip_offset = value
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


func preview_grip() -> Vector2:
	match gun_type:
		GunType.PISTOL: return Vector2(-1, 9)
		GunType.RIFLE: return Vector2(-3, 8)
		_: return Vector2(-3, 7)


func held_origin(grip: Vector2) -> Vector2:
	return grip + grip_offset - grip_in_texture * held_texture_scale


func muzzle_at(grip: Vector2) -> Vector2:
	return held_origin(grip) + muzzle_in_texture * held_texture_scale
