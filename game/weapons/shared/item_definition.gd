@tool
class_name ItemDefinition
extends Resource

@export var display_name := "Item"
@export var inventory_icon: Texture2D:
	set(value):
		inventory_icon = value
		emit_changed()
@export_range(1, 5) var drop_rank := 1:
	set(value):
		drop_rank = value
		emit_changed()
@export_range(1, 20) var max_stack := 3
