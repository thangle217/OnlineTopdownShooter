@tool
class_name GunDefinition
extends ItemDefinition

enum GunType { PISTOL, RIFLE, SNIPER, SMG, SHOTGUN, GRENADE_LAUNCHER, FLAMETHROWER }
enum ProjectilePattern { STRAIGHT, DOUBLE_HELIX }

@export var gun_type: GunType = GunType.PISTOL:
	set(value):
		gun_type = value
		emit_changed()
@export_range(1, 5) var tier := 1

@export_group("Combat")
@export_range(1, 1000, 1, "or_greater") var damage := 25
## Cooldown after the last round of a burst.
@export_range(0.05, 10.0, 0.01, "or_greater", "suffix:s") var shot_interval := 0.25
@export_range(1, 12) var burst_count := 1
@export_range(0.05, 1.0, 0.01, "suffix:s") var burst_spacing := 0.08
@export var automatic := false
@export_range(1, 200, 1, "or_greater") var magazine_size := 8
@export_range(0, 1000, 1, "or_greater") var starting_reserve := 32
@export_range(0.05, 10.0, 0.01, "or_greater", "suffix:s") var reload_duration := 1.0
@export_range(10.0, 10000.0, 1.0, "or_greater", "suffix:px/s") var projectile_speed := 3000.0
@export_range(1.0, 4000.0, 1.0, "or_greater", "suffix:px") var projectile_range := 2500.0
@export var charge_shot: ChargeShotDefinition
## BeamDefinition produces a pulse. SustainedBeamDefinition charges and fires while held.
@export var beam: BeamDefinition

@export_group("Movement")
## Percent of normal movement speed while charging.
@export_range(10, 100, 1, "suffix:%") var charge_move_speed_percent := 80
## Percent of normal movement speed while actively firing an automatic gun.
@export_range(10, 100, 1, "suffix:%") var held_fire_move_speed_percent := 85

@export_group("Projectile Pattern")
@export var projectile_pattern: ProjectilePattern = ProjectilePattern.STRAIGHT
## Maximum distance of either helix strand from the aim axis.
@export_range(0.0, 160.0, 1.0, "suffix:px") var helix_amplitude := 34.0
## Forward distance of one full wave. The strands cross every half wavelength.
@export_range(64.0, 1600.0, 1.0, "suffix:px") var helix_wavelength := 320.0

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
## Tint the held sprite independently of the pickup icon and the player.
@export var held_tint := Color.WHITE:
	set(value):
		held_tint = value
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
## Optional second barrel in the same texture. Zero keeps the usual single muzzle.
@export var alternate_muzzle_in_texture := Vector2.ZERO
@export var grip_offset := Vector2.ZERO:
	set(value):
		grip_offset = value
		emit_changed()
@export var projectile_texture: Texture2D
## Flight frames form one horizontal strip. The collider still follows the shot axis.
@export_range(1, 32, 1) var projectile_frame_count := 1
@export_range(1.0, 60.0, 1.0) var projectile_fps := 16.0
@export_range(0.25, 10.0, 0.05, "or_greater") var projectile_scale := 8.0
@export var impact_frames: SpriteFrames
@export_range(0.25, 10.0, 0.05, "or_greater") var impact_scale := 6.0
@export var impact_on_actors := false

@export_group("Tracer Trail")
@export var trail_enabled := true
@export var trail_color := Color(1.0, 0.93, 0.68, 0.72)
## Transparent disables the two outer ribbons. Applied to straight shots only.
@export var trail_accent := Color.TRANSPARENT
@export_range(0.0, 3.0, 0.1) var trail_turns := 0.0
@export_range(0.0, 1000.0, 2.0, "or_greater", "suffix:px") var trail_length := 280.0
@export_range(1.0, 24.0, 0.5, "or_greater", "suffix:px") var trail_width := 14.0
@export_range(0.0, 0.3, 0.01, "suffix:s") var trail_linger_duration := 0.15

@export_group("Muzzle Flash")
@export var muzzle_flash_enabled := true
## Optional square frames in a horizontal strip, facing right.
@export var muzzle_flash_strip: Texture2D
@export var muzzle_flash_color := Color(1.0, 0.90, 0.55, 0.92)
@export_range(0.25, 4.0, 0.05, "or_greater") var muzzle_flash_scale := 1.0
@export_range(0.01, 0.2, 0.005, "suffix:s") var muzzle_flash_duration := 0.045

@export_group("Impact Pixels")
@export_range(0, 500, 1, "suffix:px") var impact_pixel_distance := 70.0
@export_range(0, 4, 0.05, "suffix:s") var impact_pixel_slide_seconds := 1.0
@export_range(0, 50, 1) var impact_pixel_count := 6
@export_range(0.5, 3.0, 0.1, "or_greater") var impact_pixel_scale := 1.0


@export_group("Semi Automatic")
@export_range(0, 1, 0.01) var after_shot_speed_scale := 0.90
@export_range(0, 3, 0.01, "suffix:s") var after_shot_seconds := 0.30


func preview_grip() -> Vector2:
	match gun_type:
		GunType.PISTOL: return Vector2(-1, 9)
		GunType.RIFLE: return Vector2(-3, 8)
		_: return Vector2(-3, 7)


func held_origin(grip: Vector2) -> Vector2:
	return grip + grip_offset - grip_in_texture * held_texture_scale


func muzzle_at(grip: Vector2) -> Vector2:
	return held_origin(grip) + muzzle_in_texture * held_texture_scale
