@tool
class_name ItemDropLocation
extends Marker2D

@export var item_definition: ItemDefinition:
	set(value):
		if item_definition != null and item_definition.changed.is_connected(queue_redraw):
			item_definition.changed.disconnect(queue_redraw)
		item_definition = value
		if Engine.is_editor_hint() and item_definition != null:
			item_definition.changed.connect(queue_redraw)
		queue_redraw()
@export_range(0.1, 120, 0.1, "suffix:s") var cooldown_min := 10.0
@export_range(0.1, 120, 0.1, "suffix:s") var cooldown_max := 25.0
@export var show_preview := true:
	set(value):
		show_preview = value
		queue_redraw()
@export var show_impact := true

var current_drop: ItemDrop
var running := false


func start() -> void:
	if running or item_definition == null:
		return
	running = true
	_spawn()


func _spawn() -> void:
	if not running or item_definition == null:
		return
	current_drop = ItemDrop.spawn(self, global_position, item_definition)
	current_drop.taken.connect(_on_taken, CONNECT_ONE_SHOT)


func _on_taken() -> void:
	current_drop = null
	var seconds := randf_range(minf(cooldown_min, cooldown_max), maxf(cooldown_min, cooldown_max))
	get_tree().create_timer(seconds, false).timeout.connect(_spawn)


func _draw() -> void:
	if Engine.is_editor_hint() and show_preview:
		ItemDrop.draw_icon(self, item_definition)
