extends Resource
## Gorilla combat settings. Distances use world pixels unless noted otherwise.

@export_group("Health and pursuit")
@export_range(1, 20000, 1, "or_greater") var max_health := 1500.0
@export_range(1, 5000, 10, "or_greater", "suffix:px") var aggro_radius := 1550.0
## Extended detection distance for a player who recently damaged the boss.
@export_range(1, 8000, 10, "or_greater", "suffix:px") var retaliation_radius := 3400.0
@export_range(0.05, 5, 0.05, "suffix:s") var evaluate_every := 0.6
@export_range(0.1, 20, 0.1, "suffix:s") var threat_window := 4.0
@export_range(1, 1500, 1, "or_greater", "suffix:px/s") var move_speed := 220.0
@export_range(1, 5000, 10, "suffix:px") var stop_range := 660.0
@export_range(1, 720, 1, "or_greater", "suffix:deg/s") var turn_speed := 118.0

@export_group("Return to spawn")
## Maximum distance from the spawn point. Crossing it always starts recovery.
@export_range(100, 6000, 10, "or_greater", "suffix:px") var leash := 1800.0
## Delay after losing the last target, independent of the leash.
@export_range(0.1, 30, 0.1, "or_greater", "suffix:s") var reset_after := 5.0
@export_range(0.1, 5, 0.1) var return_speed_multiplier := 2.0
@export_range(1, 5000, 1, "or_greater", "suffix:HP/s") var regen_per_second := 400.0

@export_group("Minigun")
## Normal fire interval, projectile, trail, flash and impact settings.
@export var bullet: GunDefinition
@export_range(0.05, 10, 0.01, "or_greater", "suffix:s") var attack_seconds := 1.65
@export_range(0, 5, 0.01, "or_greater", "suffix:s") var warning_seconds := 0.65
@export_range(0, 45, 0.05, "suffix:deg") var spread_degrees := 1.45
@export_range(0, 360, 1, "suffix:deg") var sweep_angle := 84.0
## Below this HP fraction alternate tracking and sweeping bursts.
@export_range(0, 1, 0.01) var mixed_at := 0.60
@export_range(0, 1, 0.01) var enraged_at := 0.30
@export_range(0.017, 2, 0.001, "suffix:s") var enraged_interval := 0.073
## Local sprite pixels. Only the barrel slides, not the shoulders.
@export_range(0, 4, 0.25, "suffix:px") var recoil_pixels := 1.75
@export_range(0.02, 0.3, 0.005, "suffix:s") var recoil_seconds := 0.07
