extends Camera2D

@export var reference_view_size := Vector2(1536, 640)
## Above 1 zooms in. Below 1 shows more of the map.
@export_range(0.25, 4.0, 0.05) var zoom_multiplier := 1.0:
	set(value):
		zoom_multiplier = value
		if is_node_ready():
			_update_zoom()


func _ready() -> void:
	get_viewport().size_changed.connect(_update_zoom)
	_update_zoom()


func _update_zoom() -> void:
	var viewport_size := get_viewport_rect().size
	var fit := minf(viewport_size.x / reference_view_size.x, viewport_size.y / reference_view_size.y)
	zoom = Vector2.ONE * fit * zoom_multiplier
