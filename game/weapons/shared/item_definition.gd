@tool
class_name ItemDefinition
extends Resource

@export_range(1, 1000) var loot_weight := 1
@export var display_name := "Item"
@export var inventory_icon: Texture2D:
	set(value):
		inventory_icon = value
		emit_changed()
@export_range(1, 5) var drop_rank := 1:
	set(value):
		drop_rank = value
		_refresh_rank_icon()
		emit_changed()
@export_range(1, 20) var max_stack := 3


func _refresh_rank_icon() -> void:
	pass
