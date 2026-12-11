@tool
class_name GrenadeDefinition
extends ItemDefinition

enum Kind { FRAG, SMOKE }

@export var kind: Kind
@export var held_texture: Texture2D
@export_range(0.05, 4.0, 0.01) var held_scale := 0.35
@export var thrown_texture: Texture2D
@export var art_tint := Color.WHITE
@export_range(1, 2000, 1, "suffix:px") var throw_range := 700.0
@export_range(1, 3000, 1, "suffix:px/s") var throw_speed := 1050.0
@export_range(0.05, 10, 0.05, "suffix:s") var fuse := 0.9
@export_group("Frag")
@export_range(1, 36) var shard_count := 12
@export_range(1, 100) var shard_damage := 12
@export_range(1, 8) var max_hits_per_target := 2
@export_range(1, 3000, 1, "suffix:px") var shard_range := 320.0
@export_range(1, 5000, 1, "suffix:px/s") var shard_speed := 1300.0
@export_range(1, 300, 1, "suffix:px") var trail_length := 51.0
@export var trail_color := Color("#ffc769")
@export_group("Smoke")
@export_range(0.1, 30, 0.1, "suffix:s") var duration := 6.0
@export_range(1, 1000, 1, "suffix:px") var radius := 240.0
@export_range(1, 500, 1, "suffix:px") var inner_vision := 100.0
